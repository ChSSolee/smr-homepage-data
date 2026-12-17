import json
from datetime import datetime, time, timedelta, timezone

import requests
from google.cloud import bigquery

from CONFIG.EnvConfig import WIX_API_KEY, WIX_FORM_NAMESPACE, WIX_SITES
from CONFIG.GcpConfig import DATASET_ID, client_bq, get_secret, project_id
from Jobs.Common import KST

# Wix Forms 제출 조회 (사이트 단위 호출: Authorization=API 키, wix-site-id 헤더)
QUERY_URL = "https://www.wixapis.com/form-submission-service/v4/submissions/namespace/query"
PAGE_SIZE = 100

MERGE_SQL = """
MERGE `{table}` T
USING UNNEST(@rows) S
ON T.submission_id = S.submission_id
WHEN MATCHED THEN UPDATE SET
  status = S.status,
  updated_ts = S.updated_ts,
  seen = S.seen,
  last_name = S.last_name,
  first_name = S.first_name,
  email = S.email,
  company = S.company,
  message = S.message,
  consent = S.consent,
  contact_id = S.contact_id,
  submission_data = SAFE.PARSE_JSON(S.submission_data),
  raw = SAFE.PARSE_JSON(S.raw),
  loaded_at = CURRENT_TIMESTAMP()
WHEN NOT MATCHED THEN INSERT
  (submission_id, site, site_id, form_id, namespace, status, created_ts, created_date, updated_ts, seen,
   last_name, first_name, email, company, message, consent, contact_id, submission_data, raw, loaded_at)
VALUES
  (S.submission_id, S.site, S.site_id, S.form_id, S.namespace, S.status, S.created_ts,
   DATE(S.created_ts, 'Asia/Seoul'), S.updated_ts, S.seen,
   S.last_name, S.first_name, S.email, S.company, S.message, S.consent, S.contact_id,
   SAFE.PARSE_JSON(S.submission_data), SAFE.PARSE_JSON(S.raw), CURRENT_TIMESTAMP())
"""


def _iso_utc(dt: datetime) -> str:
    return dt.astimezone(timezone.utc).strftime("%Y-%m-%dT%H:%M:%S.%f")[:-3] + "Z"


def _parse_ts(value: str | None) -> datetime | None:
    return datetime.fromisoformat(value.replace("Z", "+00:00")) if value else None


# 입력값 → 항목별 컬럼. 필드 키는 폼마다 접미사가 붙어(예: first_name_ab12) 키 이름 일부로 찾음, 문의 내용은 못 찾으면 가장 긴 텍스트
def _fields(data: dict) -> dict:
    def find(*words):
        return next((k for k in data if any(w in k.lower() for w in words)), None)
    keys = {"last_name": find("last_name", "lastname"), "first_name": find("first_name", "firstname"),
            "email": find("email"), "company": find("company")}
    used = {k for k in keys.values() if k}
    texts = [k for k, v in data.items() if isinstance(v, str) and k not in used]
    msg_key = find("long_answer", "message", "msg", "inquiry") or max(texts, key=lambda k: len(data[k]), default=None)
    consent_key = next((k for k, v in data.items() if isinstance(v, bool)), None)
    out = {col: (str(data[k]) if k and data.get(k) is not None else None) for col, k in keys.items()}
    out["message"] = data.get(msg_key) if msg_key else None
    out["consent"] = data.get(consent_key) if consent_key else None
    return out


# createdDate 오름차순으로 100건씩 조회. 커서 대신 마지막 createdDate부터 다시 조회(같은 시각 중복은 id로 제거)
def _fetch(api_key: str, site_id: str, form_id: str, since: datetime, until: datetime) -> list[dict]:
    headers = {"Content-Type": "application/json", "Authorization": api_key, "wix-site-id": site_id}
    found, cursor_from = {}, _iso_utc(since)
    while True:
        body = {"query": {
            "filter": {
                "namespace": WIX_FORM_NAMESPACE,
                "formId": form_id,
                "createdDate": {"$gte": cursor_from, "$lt": _iso_utc(until)},
            },
            "sort": [{"fieldName": "createdDate", "order": "ASC"}],
            "cursorPaging": {"limit": PAGE_SIZE},
        }}
        res = requests.post(QUERY_URL, json=body, headers=headers, timeout=30)
        res.raise_for_status()
        page = res.json().get("submissions", [])
        new = [s for s in page if s["id"] not in found]
        found.update({s["id"]: s for s in new})
        if len(page) < PAGE_SIZE or not new:
            return list(found.values())
        cursor_from = page[-1]["createdDate"]


# 사이트별 문의 제출 → TB_RAW_WIX_FORM_SUBMISSIONS MERGE. 입력값(이름·이메일·회사·내용) 포함
def WixFormSubmissions(start_date, end_date):
    # 값이 없으면 실패 대신 건너뜀(뒤 GA4 단계가 멈추지 않도록). TB_LOG_JOB_RUN에는 SKIPPED로 기록
    if not WIX_API_KEY:
        print("WIX_API_KEY 비어 있음, 건너뜀 (secret.env 또는 Cloud Run 환경변수)")
        return {"status": "SKIPPED"}
    # 보통은 시크릿 이름. Wix 토큰(IST.로 시작)이 바로 들어오면(Cloud Run 시크릿 주입) 그대로 사용
    api_key = WIX_API_KEY if WIX_API_KEY.startswith("IST.") else get_secret(WIX_API_KEY)
    since = datetime.combine(start_date, time.min, KST)
    until = datetime.combine(end_date + timedelta(days=1), time.min, KST)

    rows = []
    for site, ids in WIX_SITES.items():
        if not ids["site_id"] or not ids["form_id"]:
            print(f"{site}: site_id·form_id 없음, 건너뜀")
            continue
        subs = _fetch(api_key, ids["site_id"], ids["form_id"], since, until)
        print(f"{site}: {len(subs)}건")
        rows += [{
            "submission_id": s["id"],
            "site": site,
            "site_id": ids["site_id"],
            "form_id": s.get("formId"),
            "namespace": s.get("namespace"),
            "status": s.get("status"),
            "created_ts": _parse_ts(s.get("createdDate")),
            "updated_ts": _parse_ts(s.get("updatedDate")),
            "seen": s.get("seen"),
            **_fields(s.get("submissions") or {}),
            "contact_id": s.get("contactId"),
            "submission_data": json.dumps(s.get("submissions") or {}, ensure_ascii=False),
            "raw": json.dumps(s, ensure_ascii=False),
        } for s in subs]

    if not rows:
        print("적재할 제출 없음")
        return {"rows_affected": 0}

    struct_type = [
        ("submission_id", "STRING"), ("site", "STRING"), ("site_id", "STRING"),
        ("form_id", "STRING"), ("namespace", "STRING"), ("status", "STRING"),
        ("created_ts", "TIMESTAMP"), ("updated_ts", "TIMESTAMP"), ("seen", "BOOL"),
        ("last_name", "STRING"), ("first_name", "STRING"), ("email", "STRING"), ("company", "STRING"),
        ("message", "STRING"), ("consent", "BOOL"), ("contact_id", "STRING"),
        ("submission_data", "STRING"), ("raw", "STRING"),
    ]
    param = bigquery.ArrayQueryParameter("rows", "STRUCT", [
        bigquery.StructQueryParameter(None, *[
            bigquery.ScalarQueryParameter(name, typ, row[name]) for name, typ in struct_type
        ]) for row in rows
    ])
    table = f"{project_id}.{DATASET_ID}.TB_RAW_WIX_FORM_SUBMISSIONS"
    job = client_bq.query(MERGE_SQL.format(table=table),
                          job_config=bigquery.QueryJobConfig(query_parameters=[param]))
    job.result()
    print(f"TB_RAW_WIX_FORM_SUBMISSIONS MERGE 완료: {len(rows)}건 (변경 {job.num_dml_affected_rows}건)")
    return {"rows_affected": job.num_dml_affected_rows, "bytes_processed": job.total_bytes_processed}

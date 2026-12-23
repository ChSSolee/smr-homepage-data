from datetime import timedelta

from google.api_core.exceptions import NotFound

from CONFIG.GcpConfig import GA4_DATASET_ID, client_bq, project_id


# 기간 안 날짜별 GA4 원본 확인: 일일 테이블(events_) 우선, 없으면 intraday(스트리밍 잠정치). L1 적재와 같은 기준
# 종료일이 둘 다 없을 때만 실패 → Workflows가 잠시 재시도 후 있는 날짜만 적재
def Ga4ExportCheck(start_date, end_date):
    if not GA4_DATASET_ID:
        raise ValueError("BQ_GA4_DATASET 비어 있음 (variable.env)")
    missing = []
    for offset in range((end_date - start_date).days + 1):
        day = start_date + timedelta(days=offset)
        for prefix, label in (("events_", "일일"), ("events_intraday_", "intraday 잠정치")):
            table_id = f"{project_id}.{GA4_DATASET_ID}.{prefix}{day:%Y%m%d}"
            try:
                table = client_bq.get_table(table_id)
                print(f"GA4 {label}: {table_id} ({table.num_rows} rows)")
                break
            except NotFound:
                continue
        else:
            missing.append(day)
            print(f"GA4 원본 없음: {day:%Y-%m-%d} (일일·intraday 모두 없음)")
    if end_date in missing:
        raise RuntimeError(f"GA4 원본 없음: {', '.join(f'{d:%Y-%m-%d}' for d in missing)}")

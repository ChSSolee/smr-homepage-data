from pathlib import Path

import google.auth
from google.cloud import bigquery
from google.oauth2 import service_account

from CONFIG.EnvConfig import config

file = Path(__file__).parent / "config.json"
SCOPES = ["https://www.googleapis.com/auth/cloud-platform"]

# 필수 환경변수(기본값 없음, 없으면 import 시 오류)
project_id = config("GCP_PROJECT_ID")
location_id = config("GCP_LOCATION", default="asia-northeast3")

# BigQuery 데이터셋: GA4 내보내기 원본(읽기 전용), 가공 결과
GA4_DATASET_ID = config("BQ_GA4_DATASET")
DATASET_ID = config("BQ_DATASET")


# 인증: 로컬은 CONFIG/config.json(서비스 계정 키), 없으면(배포) 실행 서비스 계정의 기본 인증(ADC). 키 파일 배포 금지
def _load_credential():
    if file.exists():
        return service_account.Credentials.from_service_account_file(str(file), scopes=SCOPES)
    credential, _ = google.auth.default(scopes=SCOPES)
    return credential


credential = _load_credential()
client_bq = bigquery.Client(credentials=credential,
                            project=project_id, location=location_id)

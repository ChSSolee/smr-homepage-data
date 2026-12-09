import json
from pathlib import Path

from google.cloud import bigquery, secretmanager, storage
from google.oauth2 import service_account

from CONFIG.EnvConfig import config

file = Path(__file__).parent / "config.json"

# 필수 환경변수(기본값 없음, 없으면 import 시 오류)
project_id = config("GCP_PROJECT_ID")
location_id = config("GCP_LOCATION", default="asia-northeast3")
bucket_name = config("GCS_BUCKET_NAME", default="")

# Secret Manager에 올려둔 서비스 계정 키 이름
SECRET_ID = config("GCP_SA_SECRET_ID", default="")

# BigQuery 데이터셋: GA4 내보내기 원본(읽기 전용), 가공 결과
GA4_DATASET_ID = config("BQ_GA4_DATASET")
DATASET_ID = config("BQ_DATASET")


# 서비스 계정 키: 로컬은 CONFIG/config.json, 없으면(배포) Secret Manager
def _load_credential_info() -> dict:
    if file.exists():
        return json.loads(file.read_text(encoding="utf-8"))
    client = secretmanager.SecretManagerServiceClient()
    name = f"projects/{project_id}/secrets/{SECRET_ID}/versions/latest"
    payload = client.access_secret_version(name=name).payload.data.decode("utf-8")
    return json.loads(payload)


credential = service_account.Credentials.from_service_account_info(
    _load_credential_info(),
    scopes=["https://www.googleapis.com/auth/cloud-platform"],
)
client_bq = bigquery.Client(credentials=credential, project=project_id, location=location_id)
client_gcs = storage.Client(credentials=credential, project=project_id)

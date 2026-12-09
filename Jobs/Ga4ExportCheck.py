from google.api_core.exceptions import NotFound

from CONFIG.GcpConfig import GA4_DATASET_ID, client_bq, project_id


# GA4 일일 테이블(events_종료일) 도착 확인. 없으면 실패시켜 Workflows가 재시도(도착 시각이 날마다 다름)
def Ga4ExportCheck(start_date, end_date):
    if not GA4_DATASET_ID:
        raise ValueError("BQ_GA4_DATASET 비어 있음 (variable.env)")
    table_id = f"{project_id}.{GA4_DATASET_ID}.events_{end_date:%Y%m%d}"
    try:
        table = client_bq.get_table(table_id)
    except NotFound:
        raise RuntimeError(f"GA4 내보내기 미도착: {table_id}")
    print(f"GA4 내보내기 도착: {table_id} ({table.num_rows} rows)")

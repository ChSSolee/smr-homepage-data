from datetime import timedelta

from google.api_core.exceptions import NotFound

from CONFIG.GcpConfig import GA4_DATASET_ID, client_bq, project_id


# 기간 안 GA4 일일 테이블(events_YYYYMMDD) 도착 확인. 종료일 미도착 시 실패 → Workflows가 재시도 후 있는 날짜만 적재
# 도착 시각이 날마다 다르고 하루 넘게 늦기도 함. 미도착 날짜는 다음 실행의 최근 N일 범위에서 다시 채움
def Ga4ExportCheck(start_date, end_date):
    if not GA4_DATASET_ID:
        raise ValueError("BQ_GA4_DATASET 비어 있음 (variable.env)")
    missing = []
    for offset in range((end_date - start_date).days + 1):
        day = start_date + timedelta(days=offset)
        table_id = f"{project_id}.{GA4_DATASET_ID}.events_{day:%Y%m%d}"
        try:
            table = client_bq.get_table(table_id)
            print(f"GA4 내보내기 도착: {table_id} ({table.num_rows} rows)")
        except NotFound:
            missing.append(day)
            print(f"GA4 내보내기 미도착: {table_id}")
    if end_date in missing:
        raise RuntimeError(f"GA4 내보내기 미도착: {', '.join(f'{d:%Y-%m-%d}' for d in missing)}")

from pathlib import Path

from google.cloud import bigquery

from CONFIG.GcpConfig import GA4_DATASET_ID, client_bq

LOAD_DIR = Path(__file__).resolve().parents[1] / "Data" / "SQL" / "LOAD"


# Data/SQL/LOAD/LOAD_<테이블>.sql 실행: @start_date·@end_date 매개변수, ${BQ_GA4_DATASET}은 env 값으로 치환
class SqlJob:
    def __init__(self, table: str):
        self.table = table
        self.path = LOAD_DIR / f"LOAD_{table}.sql"

    def __call__(self, start_date, end_date):
        sql = self.path.read_text(encoding="utf-8")
        if "${BQ_GA4_DATASET}" in sql:
            if not GA4_DATASET_ID:
                raise ValueError("BQ_GA4_DATASET 비어 있음 (variable.env)")
            sql = sql.replace("${BQ_GA4_DATASET}", str(GA4_DATASET_ID))

        job_config = bigquery.QueryJobConfig(query_parameters=[
            bigquery.ScalarQueryParameter("start_date", "DATE", start_date),
            bigquery.ScalarQueryParameter("end_date", "DATE", end_date),
        ])
        job = client_bq.query(sql, job_config=job_config)
        job.result()
        # 여러 문장(DELETE + INSERT) 스크립트라 영향 행 수는 하위 작업 합계
        rows_affected = sum(child.num_dml_affected_rows or 0
                            for child in client_bq.list_jobs(parent_job=job.job_id))
        print(f"{self.table} 적재 완료: {start_date} ~ {end_date}, "
              f"행 {rows_affected}, 처리 {(job.total_bytes_processed or 0) / 1024 ** 2:.1f} MB")
        return {"rows_affected": rows_affected, "bytes_processed": job.total_bytes_processed}

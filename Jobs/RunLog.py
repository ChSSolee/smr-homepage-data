import os
import traceback
import uuid
from datetime import datetime, timezone

from google.cloud import bigquery

from CONFIG.GcpConfig import DATASET_ID, client_bq, project_id

INSERT_SQL = """
INSERT INTO `{table}`
  (run_id, job_name, start_date, end_date, status, started_at, finished_at, duration_sec,
   rows_affected, bytes_processed, error_message, execution_id)
VALUES
  (@run_id, @job_name, @start_date, @end_date, @status, @started_at, @finished_at, @duration_sec,
   @rows_affected, @bytes_processed, @error_message, @execution_id)
"""


# job 실행을 감싸 TB_LOG_JOB_RUN에 1행 기록. job은 {"rows_affected", "bytes_processed", "status"} 반환(선택)
# 로그 기록 실패는 출력만 하고 job 결과(성공·실패)는 바꾸지 않음
def run_with_log(job_name: str, job, start_date, end_date):
    started_at = datetime.now(timezone.utc)
    status, error, stats = "SUCCESS", None, {}
    try:
        stats = job(start_date, end_date) or {}
        status = stats.get("status", status)
    except Exception:
        status, error = "FAILED", traceback.format_exc()[-1000:]
        raise
    finally:
        finished_at = datetime.now(timezone.utc)
        try:
            _insert(job_name, start_date, end_date, status, started_at, finished_at,
                    stats.get("rows_affected"), stats.get("bytes_processed"), error)
        except Exception as e:
            print(f"TB_LOG_JOB_RUN 기록 실패: {e}")


def _insert(job_name, start_date, end_date, status, started_at, finished_at,
            rows_affected, bytes_processed, error_message):
    params = [
        bigquery.ScalarQueryParameter("run_id", "STRING", str(uuid.uuid4())),
        bigquery.ScalarQueryParameter("job_name", "STRING", job_name),
        bigquery.ScalarQueryParameter("start_date", "DATE", start_date),
        bigquery.ScalarQueryParameter("end_date", "DATE", end_date),
        bigquery.ScalarQueryParameter("status", "STRING", status),
        bigquery.ScalarQueryParameter("started_at", "TIMESTAMP", started_at),
        bigquery.ScalarQueryParameter("finished_at", "TIMESTAMP", finished_at),
        bigquery.ScalarQueryParameter("duration_sec", "FLOAT64", (finished_at - started_at).total_seconds()),
        bigquery.ScalarQueryParameter("rows_affected", "INT64", rows_affected),
        bigquery.ScalarQueryParameter("bytes_processed", "INT64", bytes_processed),
        bigquery.ScalarQueryParameter("error_message", "STRING", error_message),
        bigquery.ScalarQueryParameter("execution_id", "STRING", os.environ.get("CLOUD_RUN_EXECUTION")),
    ]
    table = f"{project_id}.{DATASET_ID}.TB_LOG_JOB_RUN"
    client_bq.query(INSERT_SQL.format(table=table),
                    job_config=bigquery.QueryJobConfig(query_parameters=params)).result()

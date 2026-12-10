-- TB_LOG_JOB_RUN: job 실행 1번 = 1행 (성공·실패 모두), main.py가 기록
-- 파티션 DATE(started_at), 클러스터 job_name·status. 대시보드 '데이터 기준일'·실패 이력·처리량 확인용
CREATE TABLE IF NOT EXISTS `smr-homepage.SMR_HOMEPAGE.TB_LOG_JOB_RUN` (
  run_id STRING NOT NULL OPTIONS(description='실행 ID (UUID)'),
  job_name STRING NOT NULL OPTIONS(description='main.py JOBS 키 (l1_ga4_events 등)'),
  start_date DATE OPTIONS(description='처리한 데이터 시작일'),
  end_date DATE OPTIONS(description='처리한 데이터 종료일'),
  status STRING NOT NULL OPTIONS(description='SUCCESS / FAILED / SKIPPED (실행 조건 미충족, 예: Wix API 키 없음)'),
  started_at TIMESTAMP NOT NULL OPTIONS(description='실행 시작 시각'),
  finished_at TIMESTAMP OPTIONS(description='실행 종료 시각'),
  duration_sec FLOAT64 OPTIONS(description='소요 시간 (초)'),
  rows_affected INT64 OPTIONS(description='넣거나 바꾼 행 수 (DML 합계, 해당 없으면 NULL)'),
  bytes_processed INT64 OPTIONS(description='BigQuery 처리 용량 (바이트, 비용 확인용)'),
  error_message STRING OPTIONS(description='실패 사유 (앞 1000자)'),
  execution_id STRING OPTIONS(description='Cloud Run 실행 ID (CLOUD_RUN_EXECUTION), 로컬 실행은 NULL')
)
PARTITION BY DATE(started_at)
CLUSTER BY job_name, status
OPTIONS (
  description = 'job 실행 기록'
);

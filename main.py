import sys

from Jobs.Common import resolve_dates
from Jobs.Ga4ExportCheck import Ga4ExportCheck
from Jobs.RunLog import run_with_log
from Jobs.SqlJob import SqlJob
from Jobs.WixFormSubmissions import WixFormSubmissions

# job_name -> 실행 함수(start_date, end_date). 새 단계는 여기 한 줄만 추가
# 모든 job이 같은 이미지(Cloud Run Job)를 인자만 바꿔 실행. 순서는 Data/Workflows/daily_pipeline.yaml
JOBS = {
    "wix_form_submissions": WixFormSubmissions,
    "ga4_export_check": Ga4ExportCheck,
    # SQL 적재: Jobs/Queries/LOAD_<테이블>.sql
    "l1_ga4_events": SqlJob("TB_L1_GA4_EVENTS"),
    "l2_ga4_sessions": SqlJob("TB_L2_GA4_SESSIONS"),
    "l2_ga4_page_views": SqlJob("TB_L2_GA4_PAGE_VIEWS"),
    # 세션 유입을 붙이므로 l2_ga4_sessions 뒤에 실행
    "l2_ga4_key_events": SqlJob("TB_L2_GA4_KEY_EVENTS"),
    "mart_daily_site": SqlJob("TB_MART_DAILY_SITE"),
    "mart_daily_page": SqlJob("TB_MART_DAILY_PAGE"),
    "mart_daily_acquisition": SqlJob("TB_MART_DAILY_ACQUISITION"),
}

if __name__ == "__main__":
    if len(sys.argv) < 2:
        raise ValueError(
            f"Usage: main.py <job_name> [start_date] [end_date]  (사용 가능: {', '.join(JOBS)})")

    job_name = sys.argv[1]
    if job_name not in JOBS:
        raise ValueError(f"UnknownJob: {job_name} (사용 가능: {', '.join(JOBS)})")

    start_date, end_date = resolve_dates(sys.argv[2:])
    print(f"job_name : {job_name} {start_date} ~ {end_date}")
    run_with_log(job_name, JOBS[job_name], start_date, end_date)

from datetime import date, datetime, timedelta
from zoneinfo import ZoneInfo

KST = ZoneInfo("Asia/Seoul")

# 기본 처리 기간: 어제 포함 최근 5일 (GA4 일일 테이블 하루 이상 도착 지연·최대 72시간 재갱신 대응)
LOOKBACK_DAYS = 5


# 인자 없음 → 최근 5일, [시작일] → 시작일~어제, [시작일, 종료일] → 지정 기간 (YYYY-MM-DD, 한국 시간 기준)
def resolve_dates(args: list[str]) -> tuple[date, date]:
    yesterday = datetime.now(KST).date() - timedelta(days=1)
    if not args:
        return yesterday - timedelta(days=LOOKBACK_DAYS - 1), yesterday
    start_date = date.fromisoformat(args[0])
    end_date = date.fromisoformat(args[1]) if len(args) > 1 else yesterday
    if start_date > end_date:
        raise ValueError(f"start_date({start_date})가 end_date({end_date})보다 늦음")
    return start_date, end_date

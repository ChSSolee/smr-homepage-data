-- l2.TB_L2_GA4_PAGE_VIEWS: page_view 1건 = 1행, 세션 안 이전·다음 페이지 포함 (이동 경로 분석용)
-- 파티션 event_date, 클러스터 hostname·page_path
CREATE TABLE IF NOT EXISTS `smr-homepage.SMR_HOMEPAGE.TB_L2_GA4_PAGE_VIEWS` (
  event_date DATE NOT NULL OPTIONS(description = '조회 날짜'),
  event_ts TIMESTAMP NOT NULL OPTIONS(description = '조회 시각'),
  session_key STRING NOT NULL OPTIONS(description = '세션 고유 키'),
  user_pseudo_id STRING OPTIONS(description = 'GA 클라이언트 ID'),
  hostname STRING OPTIONS(description = '호스트'),
  page_path STRING OPTIONS(description = '페이지 경로'),
  page_title STRING OPTIONS(description = '페이지 제목'),
  page_seq INT64 OPTIONS(description = '세션 안 조회 순서 (1부터)'),
  is_landing BOOL OPTIONS(description = '세션 첫 페이지 여부'),
  is_exit BOOL OPTIONS(description = '세션 마지막 페이지 여부'),
  prev_hostname STRING OPTIONS(description = '이전 페이지 호스트 (교차 도메인 이동 확인용)'),
  prev_page_path STRING OPTIONS(description = '이전 페이지 경로'),
  next_hostname STRING OPTIONS(description = '다음 페이지 호스트'),
  next_page_path STRING OPTIONS(description = '다음 페이지 경로'),
  sec_to_next_page FLOAT64 OPTIONS(description = '다음 페이지까지 걸린 시간 (초, 마지막 페이지는 NULL)'),
  engagement_time_sec FLOAT64 OPTIONS(description = '이 페이지의 참여 시간 (초)'),
  is_test_traffic BOOL OPTIONS(description = '테스트 트래픽 여부'),
  loaded_at TIMESTAMP OPTIONS(description = '적재 시각')
) PARTITION BY event_date CLUSTER BY hostname,
page_path OPTIONS (
  description = 'GA4 페이지 조회 단위 가공 (이전·다음 페이지 포함)'
);
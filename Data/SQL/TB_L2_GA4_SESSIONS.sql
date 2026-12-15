-- l2.TB_L2_GA4_SESSIONS: 세션 1개 = 1행, l1.TB_L1_GA4_EVENTS 기준
-- 파티션 session_date, 클러스터 hostname·channel_group. 유입 경로는 세션 첫 이벤트의 소스 기준
CREATE TABLE IF NOT EXISTS `smr-homepage.SMR_HOMEPAGE.TB_L2_GA4_SESSIONS` (
  session_date DATE NOT NULL OPTIONS(description = '세션 시작 날짜'),
  session_key STRING NOT NULL OPTIONS(
    description = '세션 고유 키: user_pseudo_id.ga_session_id'
  ),
  user_pseudo_id STRING OPTIONS(description = 'GA 클라이언트 ID'),
  ga_session_id INT64 OPTIONS(description = 'GA 세션 ID'),
  is_new_user BOOL OPTIONS(description = '첫 세션 여부 (ga_session_number = 1)'),
  hostname STRING OPTIONS(
    description = '랜딩 페이지 호스트 (smartmediarep.com / seriesk.tv)'
  ),
  session_start_ts TIMESTAMP OPTIONS(description = '세션 첫 이벤트 시각'),
  session_end_ts TIMESTAMP OPTIONS(description = '세션 마지막 이벤트 시각'),
  landing_page_path STRING OPTIONS(description = '세션 첫 page_view 경로'),
  exit_page_path STRING OPTIONS(description = '세션 마지막 page_view 경로'),
  source STRING OPTIONS(description = '세션 소스 (GA4 collected_traffic_source 그대로, 없으면 (direct))'),
  medium STRING OPTIONS(description = '세션 매체 (GA4 collected_traffic_source 그대로, 없으면 (none))'),
  campaign STRING OPTIONS(description = '세션 캠페인'),
  channel_group STRING OPTIONS(
    description = '맞춤 채널: Naver 검색 / Google 검색 / 기타 검색 / 직접 유입 / SMR↔Series K / 캠페인(UTM) / 추천 / 소셜 / 기타'
  ),
  device_category STRING OPTIONS(description = '기기 유형'),
  country STRING OPTIONS(description = '국가'),
  page_views INT64 OPTIONS(description = 'page_view 수'),
  unique_pages INT64 OPTIONS(description = '조회한 서로 다른 페이지 수'),
  engagement_time_sec FLOAT64 OPTIONS(description = '참여 시간 합계 (초)'),
  is_engaged BOOL OPTIONS(description = '참여 세션 여부'),
  contact_submits INT64 OPTIONS(description = '문의 접수 이벤트 수'),
  pdf_downloads INT64 OPTIONS(description = 'PDF 다운로드 이벤트 수'),
  cta_clicks INT64 OPTIONS(description = '버튼 클릭 이벤트 수 (cta_click)'),
  toc_clicks INT64 OPTIONS(description = '목차 클릭 이벤트 수'),
  crossed_site BOOL OPTIONS(description = '세션 안에서 SMR과 Series K를 모두 방문했는지'),
  is_test_traffic BOOL OPTIONS(description = '테스트 트래픽 포함 세션 여부'),
  loaded_at TIMESTAMP OPTIONS(description = '적재 시각')
) PARTITION BY session_date CLUSTER BY hostname,
channel_group OPTIONS (description = 'GA4 세션 단위 가공 (세션 1개 = 1행)');
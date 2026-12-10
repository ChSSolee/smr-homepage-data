-- l1.TB_L1_GA4_EVENTS: GA4 내보내기 events_* 평탄화, 이벤트 1건 = 1행
-- 파티션 event_date, 클러스터 hostname·event_name. 최근 3일을 날짜 단위로 교체 적재(내보내기 지연·재갱신 대응)
CREATE TABLE IF NOT EXISTS `smr-homepage.SMR_HOMEPAGE.TB_L1_GA4_EVENTS` (
  event_date DATE NOT NULL OPTIONS(
    description = '이벤트 날짜 (GA4 속성 시간대 기준, events_YYYYMMDD 접미사)'
  ),
  event_ts TIMESTAMP NOT NULL OPTIONS(description = '이벤트 발생 시각 (UTC)'),
  event_name STRING NOT NULL OPTIONS(description = '이벤트 이름'),
  user_pseudo_id STRING OPTIONS(description = 'GA 클라이언트 ID (_ga 쿠키 기준 익명 사용자)'),
  ga_session_id INT64 OPTIONS(description = 'event_params.ga_session_id'),
  session_key STRING OPTIONS(
    description = '세션 고유 키: user_pseudo_id.ga_session_id'
  ),
  ga_session_number INT64 OPTIONS(description = '사용자의 몇 번째 세션인지 (1 = 첫 방문)'),
  hostname STRING OPTIONS(
    description = 'device.web_info.hostname (www. 제거)'
  ),
  page_location STRING OPTIONS(description = '전체 URL (쿼리 포함)'),
  page_path STRING OPTIONS(
    description = 'page_location의 경로 부분 (쿼리·해시 제외, 끝 슬래시 정리)'
  ),
  page_title STRING OPTIONS(description = '페이지 제목'),
  page_referrer STRING OPTIONS(description = '이전 페이지 URL'),
  engagement_time_msec INT64 OPTIONS(description = '참여 시간 (밀리초)'),
  session_engaged BOOL OPTIONS(description = '참여 세션 여부 (session_engaged = 1)'),
  link_url STRING OPTIONS(
    description = '클릭·다운로드 링크 URL (GTM file_download·cta_click 매개변수)'
  ),
  link_text STRING OPTIONS(description = 'PDF 링크 문구 (GTM file_download 매개변수)'),
  file_name STRING OPTIONS(
    description = '다운로드 파일 이름: file_name 매개변수, 없으면 link_url의 dn 값 또는 마지막 경로 (GA4 100자 제한으로 잘릴 수 있음)'
  ),
  form_id STRING OPTIONS(
    description = '문의 폼 Wix 폼 ID (GTM contact_submit 매개변수)'
  ),
  click_text STRING OPTIONS(description = '클릭한 버튼 문구 (GTM cta_click 매개변수)'),
  section_title STRING OPTIONS(
    description = '클릭한 목차 항목 (GTM click_toc 매개변수, 옛 이름 sectieon_title 포함)'
  ),
  percent INT64 OPTIONS(description = '스크롤 깊이 25 / 50 / 75 / 100 (GTM scroll_depth 매개변수)'),
  source STRING OPTIONS(
    description = 'collected_traffic_source.manual_source (이 이벤트에 수집된 UTM·참조 소스)'
  ),
  medium STRING OPTIONS(
    description = 'collected_traffic_source.manual_medium'
  ),
  campaign STRING OPTIONS(
    description = 'collected_traffic_source.manual_campaign_name'
  ),
  gclid STRING OPTIONS(description = 'collected_traffic_source.gclid'),
  device_category STRING OPTIONS(description = 'desktop / mobile / tablet'),
  operating_system STRING OPTIONS(description = '운영체제'),
  browser STRING OPTIONS(description = '브라우저'),
  language STRING OPTIONS(description = '브라우저 언어'),
  country STRING OPTIONS(description = '국가'),
  region STRING OPTIONS(description = '지역'),
  city STRING OPTIONS(description = '도시'),
  is_test_traffic BOOL OPTIONS(
    description = '테스트 트래픽 여부: 운영 도메인 외 호스트(wix-site-host.com 등) 또는 tagassistant 유입'
  ),
  loaded_at TIMESTAMP OPTIONS(description = '적재 시각')
) PARTITION BY event_date CLUSTER BY hostname,
event_name OPTIONS (
  description = 'GA4 이벤트 평탄화 (이벤트 1건 = 1행)',
  require_partition_filter = TRUE
);
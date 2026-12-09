-- l2.TB_L2_GA4_KEY_EVENTS: 주요 이벤트(문의 접수·PDF 다운로드·목차 클릭) 1건 = 1행, 세션 유입 정보 포함
-- 파티션 event_date, 클러스터 event_type·hostname. GA4 이벤트 이름 → event_type 매핑은 적재 SQL에서 관리
CREATE TABLE IF NOT EXISTS `smr-homepage.SMR_HOMEPAGE.TB_L2_GA4_KEY_EVENTS` (
  event_date DATE NOT NULL OPTIONS(description = '이벤트 날짜'),
  event_ts TIMESTAMP NOT NULL OPTIONS(description = '이벤트 시각'),
  event_type STRING NOT NULL OPTIONS(
    description = '이벤트 구분: contact_submit / pdf_download / toc_click'
  ),
  event_name STRING OPTIONS(description = 'GA4 원래 이벤트 이름'),
  session_key STRING OPTIONS(description = '세션 고유 키'),
  user_pseudo_id STRING OPTIONS(description = 'GA 클라이언트 ID'),
  hostname STRING OPTIONS(description = '호스트'),
  page_path STRING OPTIONS(description = '이벤트가 발생한 페이지 경로'),
  link_url STRING OPTIONS(description = '다운로드·클릭 링크 URL'),
  link_text STRING OPTIONS(description = '클릭 텍스트 (목차 항목 등)'),
  file_name STRING OPTIONS(description = '다운로드 파일 이름'),
  form_id STRING OPTIONS(description = '문의 폼 ID'),
  landing_page_path STRING OPTIONS(description = '세션 랜딩 페이지'),
  source STRING OPTIONS(description = '세션 소스'),
  medium STRING OPTIONS(description = '세션 매체'),
  campaign STRING OPTIONS(description = '세션 캠페인'),
  channel_group STRING OPTIONS(description = '세션 맞춤 채널'),
  is_test_traffic BOOL OPTIONS(description = '테스트 트래픽 여부'),
  loaded_at TIMESTAMP OPTIONS(description = '적재 시각')
) PARTITION BY event_date CLUSTER BY event_type,
hostname OPTIONS (description = 'GA4 주요 이벤트 + 세션 유입 정보');
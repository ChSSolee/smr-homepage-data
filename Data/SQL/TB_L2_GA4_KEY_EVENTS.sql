-- TB_L2_GA4_KEY_EVENTS: 주요 이벤트(문의 접수·PDF 다운로드·버튼 클릭·목차 클릭) 1건 = 1행, 세션 유입 정보 포함
-- 파티션 event_date, 클러스터 event_type·hostname. GA4 이벤트 이름 → event_type 매핑은 적재 SQL에서 관리
CREATE TABLE IF NOT EXISTS `smr-homepage.SMR_HOMEPAGE.TB_L2_GA4_KEY_EVENTS` (
  event_date DATE NOT NULL OPTIONS(description = '이벤트 날짜'),
  event_ts TIMESTAMP NOT NULL OPTIONS(description = '이벤트 시각'),
  event_type STRING NOT NULL OPTIONS(
    description = '이벤트 구분: contact_submit / pdf_download / cta_click / toc_click'
  ),
  event_name STRING OPTIONS(description = 'GA4 원래 이벤트 이름'),
  session_key STRING OPTIONS(description = '세션 고유 키'),
  user_pseudo_id STRING OPTIONS(description = 'GA 클라이언트 ID'),
  hostname STRING OPTIONS(description = '호스트'),
  page_path STRING OPTIONS(description = '이벤트가 발생한 페이지 경로'),
  link_url STRING OPTIONS(description = '다운로드·클릭 링크 URL'),
  link_text STRING OPTIONS(description = 'PDF 링크 문구'),
  file_name STRING OPTIONS(description = '다운로드 파일 이름'),
  form_id STRING OPTIONS(description = '문의 폼 ID'),
  click_text STRING OPTIONS(description = '클릭한 버튼 문구 (cta_click)'),
  cta_type STRING OPTIONS(
    description = '버튼 구분 (cta_click): 문의하기 / 시스템 바로가기 / SMR↔Series K 이동 / 광고상품 / 목록으로 / 기타'
  ),
  section_title STRING OPTIONS(description = '클릭한 목차 항목 (toc_click)'),
  landing_page_path STRING OPTIONS(description = '세션 랜딩 페이지'),
  source STRING OPTIONS(description = '세션 소스'),
  medium STRING OPTIONS(description = '세션 매체'),
  campaign STRING OPTIONS(description = '세션 캠페인'),
  channel_group STRING OPTIONS(description = '세션 맞춤 채널'),
  is_test_traffic BOOL OPTIONS(description = '테스트 트래픽 여부'),
  loaded_at TIMESTAMP OPTIONS(description = '적재 시각')
) PARTITION BY event_date CLUSTER BY event_type,
hostname OPTIONS (description = 'GA4 주요 이벤트 + 세션 유입 정보');
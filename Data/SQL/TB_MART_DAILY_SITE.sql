-- mart.TB_MART_DAILY_SITE: 날짜 × 사이트 1행, 대시보드 상단 스코어카드·추이용
-- 파티션 date. 테스트 트래픽 제외. 문의 수는 GA 이벤트와 Wix 실제 접수를 둘 다 둠. 이벤트 수는 이벤트가 일어난 사이트 기준
CREATE TABLE IF NOT EXISTS `smr-homepage.SMR_HOMEPAGE.TB_MART_DAILY_SITE` (
  date DATE NOT NULL OPTIONS(description = '날짜'),
  hostname STRING NOT NULL OPTIONS(
    description = '사이트 (smartmediarep.com / seriesk.tv)'
  ),
  sessions INT64 OPTIONS(description = '세션 수'),
  users INT64 OPTIONS(description = '사용자 수 (user_pseudo_id 고유 수)'),
  new_users INT64 OPTIONS(description = '신규 사용자 수'),
  page_views INT64 OPTIONS(description = '페이지 조회 수'),
  engaged_sessions INT64 OPTIONS(description = '참여 세션 수'),
  engagement_rate FLOAT64 OPTIONS(description = '참여율 (참여 세션 ÷ 세션)'),
  avg_engagement_sec FLOAT64 OPTIONS(description = '세션당 평균 참여 시간 (초)'),
  engagement_sec_total FLOAT64 OPTIONS(description = '참여 시간 합계 (초). 기간 평균은 SUM(engagement_sec_total) ÷ SUM(sessions)'),
  contact_submits_ga INT64 OPTIONS(description = '문의 접수 (GA contact_submit 이벤트 기준)'),
  contact_submissions_wix INT64 OPTIONS(description = '문의 접수 (Wix 실제 제출 기준, 정확한 건수)'),
  pdf_downloads INT64 OPTIONS(description = 'PDF 다운로드 수'),
  cta_clicks INT64 OPTIONS(description = '버튼 클릭 수 (cta_click)'),
  toc_clicks INT64 OPTIONS(description = '목차 클릭 수'),
  contact_rate FLOAT64 OPTIONS(description = '문의 전환율 (Wix 접수 ÷ 세션)'),
  loaded_at TIMESTAMP OPTIONS(description = '적재 시각')
) PARTITION BY date OPTIONS (description = '일 단위 사이트 요약 (테스트 트래픽 제외)');
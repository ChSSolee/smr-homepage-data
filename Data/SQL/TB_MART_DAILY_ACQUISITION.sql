-- mart.TB_MART_DAILY_ACQUISITION: 날짜 × 사이트 × 유입(채널·소스·매체·캠페인) 1행, 유입·UTM 성과용
-- 파티션 date, 클러스터 hostname·channel_group. 테스트 트래픽 제외
CREATE TABLE IF NOT EXISTS `smr-homepage.SMR_HOMEPAGE.TB_MART_DAILY_ACQUISITION` (
  date DATE NOT NULL OPTIONS(description = '날짜'),
  hostname STRING NOT NULL OPTIONS(description = '사이트 (랜딩 기준)'),
  channel_group STRING OPTIONS(description = '맞춤 채널'),
  source STRING OPTIONS(description = '세션 소스'),
  medium STRING OPTIONS(description = '세션 매체'),
  campaign STRING OPTIONS(description = '세션 캠페인'),
  sessions INT64 OPTIONS(description = '세션 수'),
  users INT64 OPTIONS(description = '사용자 수'),
  new_users INT64 OPTIONS(description = '신규 사용자 수'),
  engaged_sessions INT64 OPTIONS(description = '참여 세션 수'),
  avg_engagement_sec FLOAT64 OPTIONS(description = '세션당 평균 참여 시간 (초)'),
  engagement_sec_total FLOAT64 OPTIONS(description = '참여 시간 합계 (초). 기간 평균은 SUM(engagement_sec_total) ÷ SUM(sessions)'),
  page_views INT64 OPTIONS(description = '페이지 조회 수'),
  contact_submits INT64 OPTIONS(description = '문의 접수 (GA 기준)'),
  pdf_downloads INT64 OPTIONS(description = 'PDF 다운로드 수'),
  cta_clicks INT64 OPTIONS(description = '버튼 클릭 수 (cta_click)'),
  loaded_at TIMESTAMP OPTIONS(description = '적재 시각')
) PARTITION BY date CLUSTER BY hostname,
channel_group OPTIONS (description = '일 단위 유입 경로 요약 (테스트 트래픽 제외)');
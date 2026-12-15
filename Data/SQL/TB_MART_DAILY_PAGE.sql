-- mart.TB_MART_DAILY_PAGE: 날짜 × 사이트 × 페이지 1행, 페이지 순위·랜딩 페이지·CMS 상세 조회용
-- 파티션 date, 클러스터 hostname·page_path. 테스트 트래픽 제외
CREATE TABLE IF NOT EXISTS `smr-homepage.SMR_HOMEPAGE.TB_MART_DAILY_PAGE` (
  date DATE NOT NULL OPTIONS(description = '날짜'),
  hostname STRING NOT NULL OPTIONS(description = '사이트'),
  page_path STRING NOT NULL OPTIONS(description = '페이지 경로'),
  page_title STRING OPTIONS(description = '페이지 제목 (그날 가장 많이 쓰인 값)'),
  page_group STRING OPTIONS(
    description = '페이지 묶음: 홈 / 세일즈센터 / 광고상품 / 특판 상세 / 시스템 가이드 / 기타'
  ),
  page_views INT64 OPTIONS(description = '페이지 조회 수'),
  users INT64 OPTIONS(description = '사용자 수'),
  entrances INT64 OPTIONS(description = '이 페이지로 시작한 세션 수 (랜딩)'),
  exits INT64 OPTIONS(description = '이 페이지에서 끝난 세션 수'),
  avg_engagement_sec FLOAT64 OPTIONS(description = '조회당 평균 참여 시간 (초)'),
  engagement_sec_total FLOAT64 OPTIONS(description = '참여 시간 합계 (초). 기간 평균은 SUM(engagement_sec_total) ÷ SUM(page_views)'),
  pdf_downloads INT64 OPTIONS(description = '이 페이지에서 발생한 PDF 다운로드'),
  contact_submits INT64 OPTIONS(description = '이 페이지에서 발생한 문의 접수 (GA 기준)'),
  cta_clicks INT64 OPTIONS(description = '이 페이지에서 발생한 버튼 클릭'),
  toc_clicks INT64 OPTIONS(description = '이 페이지에서 발생한 목차 클릭'),
  loaded_at TIMESTAMP OPTIONS(description = '적재 시각')
) PARTITION BY date CLUSTER BY hostname,
page_path OPTIONS (description = '일 단위 페이지 요약 (테스트 트래픽 제외)');
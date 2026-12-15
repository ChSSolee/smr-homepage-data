-- TB_MART_DAILY_PAGE 적재: 페이지 조회 + 주요 이벤트 → 날짜 × 사이트 × 페이지, @start_date~@end_date 교체. 테스트 트래픽 제외
-- page_group 경로 기준: SMR src/config/cms.ts의 메뉴·상세 주소
-- DELETE·INSERT를 한 트랜잭션으로 묶음(INSERT 실패 시 DELETE도 되돌림)
BEGIN TRANSACTION;
DELETE FROM `smr-homepage.SMR_HOMEPAGE.TB_MART_DAILY_PAGE`
WHERE date BETWEEN @start_date AND @end_date;
INSERT INTO `smr-homepage.SMR_HOMEPAGE.TB_MART_DAILY_PAGE` (
    date,
    hostname,
    page_path,
    page_title,
    page_group,
    page_views,
    users,
    entrances,
    exits,
    avg_engagement_sec,
    engagement_sec_total,
    pdf_downloads,
    contact_submits,
    cta_clicks,
    toc_clicks,
    loaded_at
  ) WITH pv AS (
    SELECT event_date AS date,
      hostname,
      page_path,
      APPROX_TOP_COUNT(page_title, 1) [SAFE_OFFSET(0)].value AS page_title,
      CASE
        WHEN page_path IN ('/', '/en') THEN '홈'
        WHEN page_path = '/sales-center' THEN '세일즈센터'
        WHEN STARTS_WITH(page_path, '/sales-center/special-sales/') THEN '특판 상세'
        WHEN STARTS_WITH(page_path, '/sales-center/') THEN '광고상품'
        WHEN page_path = '/system-guide'
        OR STARTS_WITH(page_path, '/system-guide/') THEN '시스템 가이드'
        ELSE '기타'
      END AS page_group,
      COUNT(*) AS page_views,
      COUNT(DISTINCT user_pseudo_id) AS users,
      COUNTIF(is_landing) AS entrances,
      COUNTIF(is_exit) AS exits,
      AVG(engagement_time_sec) AS avg_engagement_sec,
      COALESCE(SUM(engagement_time_sec), 0) AS engagement_sec_total
    FROM `smr-homepage.SMR_HOMEPAGE.TB_L2_GA4_PAGE_VIEWS`
    WHERE event_date BETWEEN @start_date AND @end_date
      AND NOT is_test_traffic
    GROUP BY date,
      hostname,
      page_path
  ),
  k AS (
    SELECT event_date AS date,
      hostname,
      page_path,
      COUNTIF(event_type = 'pdf_download') AS pdf_downloads,
      COUNTIF(event_type = 'contact_submit') AS contact_submits,
      COUNTIF(event_type = 'cta_click') AS cta_clicks,
      COUNTIF(event_type = 'toc_click') AS toc_clicks
    FROM `smr-homepage.SMR_HOMEPAGE.TB_L2_GA4_KEY_EVENTS`
    WHERE event_date BETWEEN @start_date AND @end_date
      AND NOT is_test_traffic
    GROUP BY date,
      hostname,
      page_path
  )
-- 페이지 조회가 있는 페이지 기준(조회 없이 이벤트만 있는 경우는 드물어 제외)
SELECT pv.*,
  COALESCE(k.pdf_downloads, 0) AS pdf_downloads,
  COALESCE(k.contact_submits, 0) AS contact_submits,
  COALESCE(k.cta_clicks, 0) AS cta_clicks,
  COALESCE(k.toc_clicks, 0) AS toc_clicks,
  CURRENT_TIMESTAMP() AS loaded_at
FROM pv
  LEFT JOIN k USING (date, hostname, page_path);
COMMIT TRANSACTION;

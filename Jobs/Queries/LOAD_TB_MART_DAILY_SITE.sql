-- TB_MART_DAILY_SITE 적재: 세션·페이지 조회·주요 이벤트·Wix 문의 → 날짜 × 사이트, @start_date~@end_date 교체. 테스트 트래픽 제외
-- DELETE·INSERT를 한 트랜잭션으로 묶음(INSERT 실패 시 DELETE도 되돌림)
BEGIN TRANSACTION;
DELETE FROM `smr-homepage.SMR_HOMEPAGE.TB_MART_DAILY_SITE`
WHERE date BETWEEN @start_date AND @end_date;
INSERT INTO `smr-homepage.SMR_HOMEPAGE.TB_MART_DAILY_SITE` (
    date,
    hostname,
    sessions,
    users,
    new_users,
    page_views,
    engaged_sessions,
    engagement_rate,
    avg_engagement_sec,
    engagement_sec_total,
    contact_submits_ga,
    contact_submissions_wix,
    pdf_downloads,
    cta_clicks,
    toc_clicks,
    contact_rate,
    loaded_at
  ) WITH s AS (
    SELECT session_date AS date,
      hostname,
      COUNT(*) AS sessions,
      COUNT(DISTINCT user_pseudo_id) AS users,
      COUNT(DISTINCT IF(is_new_user, user_pseudo_id, NULL)) AS new_users,
      COUNTIF(is_engaged) AS engaged_sessions,
      SUM(engagement_time_sec) AS engagement_time_sec
    FROM `smr-homepage.SMR_HOMEPAGE.TB_L2_GA4_SESSIONS`
    WHERE session_date BETWEEN @start_date AND @end_date
      AND NOT is_test_traffic
    GROUP BY date,
      hostname
  ),
  -- 페이지 조회는 세션 랜딩 사이트가 아니라 실제 조회한 사이트 기준
  p AS (
    SELECT event_date AS date,
      hostname,
      COUNT(*) AS page_views
    FROM `smr-homepage.SMR_HOMEPAGE.TB_L2_GA4_PAGE_VIEWS`
    WHERE event_date BETWEEN @start_date AND @end_date
      AND NOT is_test_traffic
    GROUP BY date,
      hostname
  ),
  -- 이벤트 수는 세션 랜딩 사이트가 아니라 이벤트가 일어난 사이트 기준
  k AS (
    SELECT event_date AS date,
      hostname,
      COUNTIF(event_type = 'contact_submit') AS contact_submits_ga,
      COUNTIF(event_type = 'pdf_download') AS pdf_downloads,
      COUNTIF(event_type = 'cta_click') AS cta_clicks,
      COUNTIF(event_type = 'toc_click') AS toc_clicks
    FROM `smr-homepage.SMR_HOMEPAGE.TB_L2_GA4_KEY_EVENTS`
    WHERE event_date BETWEEN @start_date AND @end_date
      AND NOT is_test_traffic
    GROUP BY date,
      hostname
  ),
  w AS (
    SELECT created_date AS date,
      CASE
        site
        WHEN 'smr' THEN 'smartmediarep.com'
        WHEN 'seriesk' THEN 'seriesk.tv'
      END AS hostname,
      COUNT(*) AS contact_submissions_wix
    FROM `smr-homepage.SMR_HOMEPAGE.TB_RAW_WIX_FORM_SUBMISSIONS`
    WHERE created_date BETWEEN @start_date AND @end_date
    GROUP BY date,
      hostname
  ),
  ks AS (
    SELECT date,
      hostname
    FROM s
    UNION
    DISTINCT
    SELECT date,
      hostname
    FROM p
    UNION
    DISTINCT
    SELECT date,
      hostname
    FROM w
  )
SELECT ks.date,
  ks.hostname,
  COALESCE(s.sessions, 0) AS sessions,
  COALESCE(s.users, 0) AS users,
  COALESCE(s.new_users, 0) AS new_users,
  COALESCE(p.page_views, 0) AS page_views,
  COALESCE(s.engaged_sessions, 0) AS engaged_sessions,
  SAFE_DIVIDE(s.engaged_sessions, s.sessions) AS engagement_rate,
  SAFE_DIVIDE(s.engagement_time_sec, s.sessions) AS avg_engagement_sec,
  COALESCE(s.engagement_time_sec, 0) AS engagement_sec_total,
  COALESCE(k.contact_submits_ga, 0) AS contact_submits_ga,
  COALESCE(w.contact_submissions_wix, 0) AS contact_submissions_wix,
  COALESCE(k.pdf_downloads, 0) AS pdf_downloads,
  COALESCE(k.cta_clicks, 0) AS cta_clicks,
  COALESCE(k.toc_clicks, 0) AS toc_clicks,
  SAFE_DIVIDE(w.contact_submissions_wix, s.sessions) AS contact_rate,
  CURRENT_TIMESTAMP() AS loaded_at
FROM ks
  LEFT JOIN s USING (date, hostname)
  LEFT JOIN k USING (date, hostname)
  LEFT JOIN p USING (date, hostname)
  LEFT JOIN w USING (date, hostname);
COMMIT TRANSACTION;

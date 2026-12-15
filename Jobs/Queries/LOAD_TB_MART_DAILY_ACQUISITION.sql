-- TB_MART_DAILY_ACQUISITION 적재: 세션 → 날짜 × 사이트 × 유입(채널·소스·매체·캠페인), @start_date~@end_date 교체. 테스트 트래픽 제외
-- DELETE·INSERT를 한 트랜잭션으로 묶음(INSERT 실패 시 DELETE도 되돌림)
BEGIN TRANSACTION;
DELETE FROM `smr-homepage.SMR_HOMEPAGE.TB_MART_DAILY_ACQUISITION`
WHERE date BETWEEN @start_date AND @end_date;
INSERT INTO `smr-homepage.SMR_HOMEPAGE.TB_MART_DAILY_ACQUISITION` (
    date,
    hostname,
    channel_group,
    source,
    medium,
    campaign,
    sessions,
    users,
    new_users,
    engaged_sessions,
    avg_engagement_sec,
    engagement_sec_total,
    page_views,
    contact_submits,
    pdf_downloads,
    cta_clicks,
    loaded_at
  )
SELECT session_date AS date,
  hostname,
  channel_group,
  source,
  medium,
  campaign,
  COUNT(*) AS sessions,
  COUNT(DISTINCT user_pseudo_id) AS users,
  COUNT(DISTINCT IF(is_new_user, user_pseudo_id, NULL)) AS new_users,
  COUNTIF(is_engaged) AS engaged_sessions,
  AVG(engagement_time_sec) AS avg_engagement_sec,
  COALESCE(SUM(engagement_time_sec), 0) AS engagement_sec_total,
  SUM(page_views) AS page_views,
  SUM(contact_submits) AS contact_submits,
  SUM(pdf_downloads) AS pdf_downloads,
  SUM(cta_clicks) AS cta_clicks,
  CURRENT_TIMESTAMP() AS loaded_at
FROM `smr-homepage.SMR_HOMEPAGE.TB_L2_GA4_SESSIONS`
WHERE session_date BETWEEN @start_date AND @end_date
  AND NOT is_test_traffic
GROUP BY date,
  hostname,
  channel_group,
  source,
  medium,
  campaign;
COMMIT TRANSACTION;

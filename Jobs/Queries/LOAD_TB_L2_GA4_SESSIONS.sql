-- TB_L2_GA4_SESSIONS 적재: TB_L1_GA4_EVENTS → 세션 1개 = 1행, @start_date~@end_date 세션 시작일 기준 교체
-- 유입: 세션 안 첫 UTM(collected_traffic_source) → 없으면 첫 이벤트의 외부 page_referrer → 둘 다 없으면 (direct)
-- DELETE·INSERT를 한 트랜잭션으로 묶음(INSERT 실패 시 DELETE도 되돌림)
BEGIN TRANSACTION;
DELETE FROM `smr-homepage.SMR_HOMEPAGE.TB_L2_GA4_SESSIONS`
WHERE session_date BETWEEN @start_date AND @end_date;
INSERT INTO `smr-homepage.SMR_HOMEPAGE.TB_L2_GA4_SESSIONS` (
    session_date,
    session_key,
    user_pseudo_id,
    ga_session_id,
    is_new_user,
    hostname,
    session_start_ts,
    session_end_ts,
    landing_page_path,
    exit_page_path,
    source,
    medium,
    campaign,
    channel_group,
    device_category,
    country,
    page_views,
    unique_pages,
    engagement_time_sec,
    is_engaged,
    contact_submits,
    pdf_downloads,
    cta_clicks,
    toc_clicks,
    crossed_site,
    is_test_traffic,
    loaded_at
  ) WITH ev AS (
    -- 자정을 넘긴 세션의 앞부분을 잡기 위해 하루 앞부터 읽음
    SELECT *
    FROM `smr-homepage.SMR_HOMEPAGE.TB_L1_GA4_EVENTS`
    WHERE event_date BETWEEN DATE_SUB(@start_date, INTERVAL 1 DAY)
      AND @end_date
      AND session_key IS NOT NULL
  ),
  agg AS (
    SELECT session_key,
      ANY_VALUE(user_pseudo_id) AS user_pseudo_id,
      ANY_VALUE(ga_session_id) AS ga_session_id,
      MIN(ga_session_number) = 1 AS is_new_user,
      MIN(event_ts) AS session_start_ts,
      MAX(event_ts) AS session_end_ts,
      ARRAY_AGG(
        IF(
          event_name = 'page_view',
          STRUCT(hostname, page_path),
          NULL
        ) IGNORE NULLS
        ORDER BY event_ts
        LIMIT 1
      ) [SAFE_OFFSET(0)] AS landing,
      ARRAY_AGG(
        IF(event_name = 'page_view', page_path, NULL) IGNORE NULLS
        ORDER BY event_ts DESC
        LIMIT 1
      ) [SAFE_OFFSET(0)] AS exit_page_path,
      ARRAY_AGG(
        IF(
          source IS NOT NULL,
          STRUCT(source, medium, campaign),
          NULL
        ) IGNORE NULLS
        ORDER BY event_ts
        LIMIT 1
      ) [SAFE_OFFSET(0)] AS utm,
      ARRAY_AGG(
        page_referrer IGNORE NULLS
        ORDER BY event_ts
        LIMIT 1
      ) [SAFE_OFFSET(0)] AS first_referrer,
      ARRAY_AGG(
        STRUCT(hostname, device_category, country)
        ORDER BY event_ts
        LIMIT 1
      ) [OFFSET(0)] AS first_event,
      COUNTIF(event_name = 'page_view') AS page_views,
      COUNT(
        DISTINCT IF(
          event_name = 'page_view',
          CONCAT(hostname, page_path),
          NULL
        )
      ) AS unique_pages,
      SUM(COALESCE(engagement_time_msec, 0)) / 1000 AS engagement_time_sec,
      LOGICAL_OR(COALESCE(session_engaged, FALSE)) AS is_engaged,
      -- 이벤트 이름은 LOAD_TB_L2_GA4_KEY_EVENTS.sql과 같게 유지. filed_download는 2026-12-09 GTM 오타
      COUNTIF(event_name = 'contact_submit') AS contact_submits,
      COUNTIF(event_name IN ('file_download', 'filed_download')) AS pdf_downloads,
      COUNTIF(event_name = 'cta_click') AS cta_clicks,
      COUNTIF(event_name = 'click_toc') AS toc_clicks,
      COUNT(
        DISTINCT IF(event_name = 'page_view', hostname, NULL)
      ) > 1 AS crossed_site,
      LOGICAL_OR(is_test_traffic) AS is_test_traffic
    FROM ev
    GROUP BY session_key
  ),
  src AS (
    SELECT *,
      REGEXP_REPLACE(LOWER(NET.HOST(first_referrer)), r'^www\.', '') AS referrer_host
    FROM agg
    WHERE DATE(session_start_ts, 'Asia/Seoul') BETWEEN @start_date AND @end_date
  ),
  attributed AS (
    SELECT *,
      CASE
        WHEN utm.source IS NOT NULL THEN utm.source -- 같은 사이트 안 이동은 유입으로 보지 않음
        WHEN referrer_host IS NOT NULL
        AND referrer_host NOT IN (COALESCE(landing.hostname, first_event.hostname)) THEN referrer_host
        ELSE '(direct)'
      END AS source_resolved,
      CASE
        WHEN utm.source IS NOT NULL THEN COALESCE(utm.medium, '(not set)')
        WHEN referrer_host IS NOT NULL
        AND referrer_host NOT IN (COALESCE(landing.hostname, first_event.hostname)) THEN IF(
          REGEXP_CONTAINS(
            referrer_host,
            r'(^|\.)(google|naver|daum|bing|yahoo|duckduckgo|zum)\.'
          ),
          'organic',
          'referral'
        )
        ELSE '(none)'
      END AS medium_resolved,
      -- GA4가 UTM 없는 유입에도 '(organic)'·'(referral)' 같은 괄호 값을 넣음 → 실제 캠페인만 남김
      IF(
        utm.source IS NOT NULL AND NOT REGEXP_CONTAINS(COALESCE(utm.campaign, '(not set)'), r'^\(.*\)$'),
        utm.campaign,
        NULL
      ) AS campaign_resolved
    FROM src
  )
SELECT DATE(session_start_ts, 'Asia/Seoul') AS session_date,
  session_key,
  user_pseudo_id,
  ga_session_id,
  is_new_user,
  COALESCE(landing.hostname, first_event.hostname) AS hostname,
  session_start_ts,
  session_end_ts,
  landing.page_path AS landing_page_path,
  exit_page_path,
  source_resolved AS source,
  medium_resolved AS medium,
  campaign_resolved AS campaign,
  CASE
    WHEN REGEXP_CONTAINS(source_resolved, r'naver')
    AND medium_resolved = 'organic' THEN 'Naver 검색'
    WHEN REGEXP_CONTAINS(source_resolved, r'google')
    AND medium_resolved = 'organic' THEN 'Google 검색'
    WHEN medium_resolved = 'organic' THEN '기타 검색'
    WHEN source_resolved = '(direct)' THEN '직접 유입'
    WHEN REGEXP_CONTAINS(
      source_resolved,
      r'smartmediarep\.com|seriesk\.tv'
    ) THEN 'SMR↔Series K'
    WHEN campaign_resolved IS NOT NULL THEN '캠페인(UTM)'
    WHEN REGEXP_CONTAINS(
      source_resolved,
      r'facebook|instagram|linkedin|youtube|kakao|twitter|(^|\.)t\.co$|(^|\.)x\.com$|threads'
    ) THEN '소셜'
    WHEN medium_resolved = 'referral' THEN '추천'
    ELSE '기타'
  END AS channel_group,
  first_event.device_category AS device_category,
  first_event.country AS country,
  page_views,
  unique_pages,
  engagement_time_sec,
  is_engaged,
  contact_submits,
  pdf_downloads,
  cta_clicks,
  toc_clicks,
  crossed_site,
  is_test_traffic,
  CURRENT_TIMESTAMP() AS loaded_at
FROM attributed;
COMMIT TRANSACTION;

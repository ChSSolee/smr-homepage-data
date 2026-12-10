-- TB_L2_GA4_PAGE_VIEWS 적재: TB_L1_GA4_EVENTS의 page_view → 세션 안 순서·이전·다음 페이지, @start_date~@end_date 교체
-- 페이지 참여 시간: 해당 page_view부터 다음 page_view 전까지 발생한 이벤트의 engagement_time_msec 합
-- DELETE·INSERT를 한 트랜잭션으로 묶음(INSERT 실패 시 DELETE도 되돌림)
BEGIN TRANSACTION;
DELETE FROM `smr-homepage.SMR_HOMEPAGE.TB_L2_GA4_PAGE_VIEWS`
WHERE event_date BETWEEN @start_date AND @end_date;
INSERT INTO `smr-homepage.SMR_HOMEPAGE.TB_L2_GA4_PAGE_VIEWS` (
    event_date,
    event_ts,
    session_key,
    user_pseudo_id,
    hostname,
    page_path,
    page_title,
    page_seq,
    is_landing,
    is_exit,
    prev_hostname,
    prev_page_path,
    next_hostname,
    next_page_path,
    sec_to_next_page,
    engagement_time_sec,
    is_test_traffic,
    loaded_at
  ) WITH ev AS (
    -- 자정을 넘긴 세션의 순서를 맞추기 위해 하루 앞부터 읽음
    -- 테스트 여부는 세션 단위(테스트 세션에서 넘어가 본 운영 도메인 페이지도 제외)
    SELECT * EXCEPT (is_test_traffic),
      LOGICAL_OR(is_test_traffic) OVER (PARTITION BY session_key) AS is_test_traffic
    FROM `smr-homepage.SMR_HOMEPAGE.TB_L1_GA4_EVENTS`
    WHERE event_date BETWEEN DATE_SUB(@start_date, INTERVAL 1 DAY)
      AND @end_date
      AND session_key IS NOT NULL
  ),
  tagged AS (
    SELECT session_key,
      engagement_time_msec,
      LAST_VALUE(
        IF(event_name = 'page_view', event_ts, NULL) IGNORE NULLS
      ) OVER (
        PARTITION BY session_key
        ORDER BY event_ts ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
      ) AS pv_ts
    FROM ev
  ),
  eng AS (
    SELECT session_key,
      pv_ts,
      SUM(COALESCE(engagement_time_msec, 0)) / 1000 AS engagement_time_sec
    FROM tagged
    WHERE pv_ts IS NOT NULL
    GROUP BY session_key,
      pv_ts
  ),
  pv AS (
    SELECT event_date,
      event_ts,
      session_key,
      user_pseudo_id,
      hostname,
      page_path,
      page_title,
      is_test_traffic,
      ROW_NUMBER() OVER w AS page_seq,
      LAG(hostname) OVER w AS prev_hostname,
      LAG(page_path) OVER w AS prev_page_path,
      LEAD(hostname) OVER w AS next_hostname,
      LEAD(page_path) OVER w AS next_page_path,
      LEAD(event_ts) OVER w AS next_ts
    FROM ev
    WHERE event_name = 'page_view' WINDOW w AS (
        PARTITION BY session_key
        ORDER BY event_ts
      )
  )
SELECT pv.event_date,
  pv.event_ts,
  pv.session_key,
  pv.user_pseudo_id,
  pv.hostname,
  pv.page_path,
  pv.page_title,
  pv.page_seq,
  pv.page_seq = 1 AS is_landing,
  pv.next_ts IS NULL AS is_exit,
  pv.prev_hostname,
  pv.prev_page_path,
  pv.next_hostname,
  pv.next_page_path,
  TIMESTAMP_DIFF(pv.next_ts, pv.event_ts, MILLISECOND) / 1000 AS sec_to_next_page,
  eng.engagement_time_sec,
  pv.is_test_traffic,
  CURRENT_TIMESTAMP() AS loaded_at
FROM pv
  LEFT JOIN eng ON eng.session_key = pv.session_key
  AND eng.pv_ts = pv.event_ts
WHERE pv.event_date BETWEEN @start_date AND @end_date;
COMMIT TRANSACTION;

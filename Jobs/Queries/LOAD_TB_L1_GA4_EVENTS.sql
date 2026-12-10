-- TB_L1_GA4_EVENTS 적재: GA4 events_* 평탄화, @start_date~@end_date 날짜 단위 교체
-- ${BQ_GA4_DATASET}은 SqlJob이 env 값으로 치환. events_intraday_*는 접미사 범위에서 제외됨
-- DELETE·INSERT를 한 트랜잭션으로 묶음(INSERT 실패 시 DELETE도 되돌림)
BEGIN TRANSACTION;
DELETE FROM `smr-homepage.SMR_HOMEPAGE.TB_L1_GA4_EVENTS`
WHERE event_date BETWEEN @start_date AND @end_date;
INSERT INTO `smr-homepage.SMR_HOMEPAGE.TB_L1_GA4_EVENTS` (
    event_date,
    event_ts,
    event_name,
    user_pseudo_id,
    ga_session_id,
    session_key,
    ga_session_number,
    hostname,
    page_location,
    page_path,
    page_title,
    page_referrer,
    engagement_time_msec,
    session_engaged,
    link_url,
    link_text,
    file_name,
    form_id,
    source,
    medium,
    campaign,
    gclid,
    device_category,
    operating_system,
    browser,
    language,
    country,
    region,
    city,
    is_test_traffic,
    loaded_at
  ) WITH src AS (
    SELECT PARSE_DATE('%Y%m%d', event_date) AS event_date,
      TIMESTAMP_MICROS(event_timestamp) AS event_ts,
      event_name,
      user_pseudo_id,
      (
        SELECT value.int_value
        FROM UNNEST(event_params)
        WHERE key = 'ga_session_id'
      ) AS ga_session_id,
      (
        SELECT value.int_value
        FROM UNNEST(event_params)
        WHERE key = 'ga_session_number'
      ) AS ga_session_number,
      REGEXP_REPLACE(LOWER(device.web_info.hostname), r'^www\.', '') AS hostname,
      (
        SELECT value.string_value
        FROM UNNEST(event_params)
        WHERE key = 'page_location'
      ) AS page_location,
      (
        SELECT value.string_value
        FROM UNNEST(event_params)
        WHERE key = 'page_title'
      ) AS page_title,
      (
        SELECT value.string_value
        FROM UNNEST(event_params)
        WHERE key = 'page_referrer'
      ) AS page_referrer,
      (
        SELECT value.int_value
        FROM UNNEST(event_params)
        WHERE key = 'engagement_time_msec'
      ) AS engagement_time_msec,
      -- session_engaged는 문자열 '1' 또는 정수 1로 들어옴
      (
        SELECT COALESCE(
            value.string_value,
            CAST(value.int_value AS STRING)
          )
        FROM UNNEST(event_params)
        WHERE key = 'session_engaged'
      ) = '1' AS session_engaged,
      -- GA4 기본 매개변수(향상된 측정). form_id 등 GTM 맞춤 매개변수는 GTM 확정 후 추가
      (
        SELECT value.string_value
        FROM UNNEST(event_params)
        WHERE key = 'link_url'
      ) AS link_url,
      (
        SELECT value.string_value
        FROM UNNEST(event_params)
        WHERE key = 'link_text'
      ) AS link_text,
      (
        SELECT value.string_value
        FROM UNNEST(event_params)
        WHERE key = 'file_name'
      ) AS file_name,
      CAST(NULL AS STRING) AS form_id,
      collected_traffic_source.manual_source AS source,
      collected_traffic_source.manual_medium AS medium,
      collected_traffic_source.manual_campaign_name AS campaign,
      collected_traffic_source.gclid AS gclid,
      device.category AS device_category,
      device.operating_system AS operating_system,
      device.web_info.browser AS browser,
      device.language AS language,
      geo.country AS country,
      geo.region AS region,
      geo.city AS city
    FROM `smr-homepage.${BQ_GA4_DATASET}.events_*`
    WHERE _TABLE_SUFFIX BETWEEN FORMAT_DATE('%Y%m%d', @start_date) AND FORMAT_DATE('%Y%m%d', @end_date)
  )
SELECT event_date,
  event_ts,
  event_name,
  user_pseudo_id,
  ga_session_id,
  IF(
    ga_session_id IS NULL,
    NULL,
    CONCAT(
      user_pseudo_id,
      '.',
      CAST(ga_session_id AS STRING)
    )
  ) AS session_key,
  ga_session_number,
  hostname,
  page_location,
  -- 경로만(쿼리·해시 제외), 끝 슬래시 제거. 루트는 '/'
  COALESCE(
    NULLIF(
      RTRIM(
        REGEXP_EXTRACT(page_location, r'^https?://[^/?#]+(/[^?#]*)'),
        '/'
      ),
      ''
    ),
    '/'
  ) AS page_path,
  page_title,
  page_referrer,
  engagement_time_msec,
  session_engaged,
  link_url,
  link_text,
  file_name,
  form_id,
  source,
  medium,
  campaign,
  gclid,
  device_category,
  operating_system,
  browser,
  language,
  country,
  region,
  city,
  -- 운영 도메인 외 호스트(미리보기 wix-site-host.com 등), GTM 미리보기(Tag Assistant) 유입
  hostname NOT IN ('smartmediarep.com', 'seriesk.tv')
  OR REGEXP_CONTAINS(COALESCE(source, ''), r'tagassistant')
  OR REGEXP_CONTAINS(
    COALESCE(page_referrer, ''),
    r'tagassistant\.google\.com'
  ) AS is_test_traffic,
  CURRENT_TIMESTAMP() AS loaded_at
FROM src;
COMMIT TRANSACTION;

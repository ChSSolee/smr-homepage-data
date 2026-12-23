-- TB_L1_GA4_EVENTS 적재: GA4 events_* 평탄화, @start_date~@end_date 날짜 단위 교체
-- ${BQ_GA4_DATASET}은 SqlJob이 env 값으로 치환
-- 일일 테이블(events_YYYYMMDD) 우선, 미도착 날짜는 events_intraday_YYYYMMDD(스트리밍 잠정치)로 대신 적재
-- 일일 테이블 도착 시 GA4가 같은 날짜 intraday를 지우고, 다음 실행이 최근 N일을 다시 넣으며 정식 데이터로 교체됨
-- 일일 도착 날짜 목록을 변수로 고정해 와일드카드 테이블 범위 축소가 동작하게 함
DECLARE daily_suffixes ARRAY<STRING> DEFAULT (
  SELECT ARRAY_AGG(table_name)
  FROM `smr-homepage.${BQ_GA4_DATASET}.INFORMATION_SCHEMA.TABLES`
  WHERE REGEXP_CONTAINS(table_name, r'^events_[0-9]{8}$')
    AND table_name BETWEEN CONCAT('events_', FORMAT_DATE('%Y%m%d', @start_date))
      AND CONCAT('events_', FORMAT_DATE('%Y%m%d', @end_date))
);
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
    click_text,
    section_title,
    percent,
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
      -- GTM 이벤트 매개변수 (Data/GoogleTagManager 내보내기 기준)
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
      ) AS file_name_param,
      (
        SELECT value.string_value
        FROM UNNEST(event_params)
        WHERE key = 'form_id'
      ) AS form_id,
      (
        SELECT value.string_value
        FROM UNNEST(event_params)
        WHERE key = 'click_text'
      ) AS click_text,
      -- 2026-12-10 이전 GTM 태그의 매개변수 이름 오타(sectieon_title) 포함
      (
        SELECT value.string_value
        FROM UNNEST(event_params)
        WHERE key IN ('section_title', 'sectieon_title')
        LIMIT 1
      ) AS section_title,
      -- GTM 스크롤 깊이 변수는 숫자로 들어오지만 문자열로 바뀌는 경우 대비
      (
        SELECT COALESCE(
            value.int_value,
            SAFE_CAST(value.string_value AS INT64),
            CAST(value.double_value AS INT64)
          )
        FROM UNNEST(event_params)
        WHERE key = 'percent'
      ) AS percent,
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
      OR (
        _TABLE_SUFFIX BETWEEN CONCAT('intraday_', FORMAT_DATE('%Y%m%d', @start_date))
          AND CONCAT('intraday_', FORMAT_DATE('%Y%m%d', @end_date))
        AND CONCAT('events_', SUBSTR(_TABLE_SUFFIX, 10)) NOT IN UNNEST(COALESCE(daily_suffixes, []))
      )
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
  -- Wix 파일 주소는 해시 이름이라 dn(원래 파일명) 값을 먼저 씀
  -- GA4가 매개변수 값을 100자에서 자름: 긴 Wix 주소는 끝 '.pdf'가 잘리므로 다운로드 이벤트는 확장자 없이도 마지막 경로 사용
  COALESCE(
    file_name_param,
    REGEXP_EXTRACT(link_url, r'[?&]dn=([^&#]+)'),
    IF(
      event_name IN ('file_download', 'filed_download')
      OR REGEXP_CONTAINS(LOWER(link_url), r'\.pdf($|[?#])'),
      REGEXP_EXTRACT(link_url, r'/([^/?#]+)(?:[?#]|$)'),
      NULL
    )
  ) AS file_name,
  form_id,
  NULLIF(TRIM(click_text), '') AS click_text,
  NULLIF(TRIM(section_title), '') AS section_title,
  percent,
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

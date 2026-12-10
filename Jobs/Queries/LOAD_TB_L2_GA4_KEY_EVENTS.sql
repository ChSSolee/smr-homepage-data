-- TB_L2_GA4_KEY_EVENTS 적재: TB_L1_GA4_EVENTS의 주요 이벤트 + TB_L2_GA4_SESSIONS 유입, @start_date~@end_date 이벤트 날짜 기준 교체
-- 이벤트 이름은 LOAD_TB_L2_GA4_SESSIONS.sql의 횟수 컬럼과 같게 유지. filed_download는 2026-12-09 GTM 오타
-- DELETE·INSERT를 한 트랜잭션으로 묶음(INSERT 실패 시 DELETE도 되돌림)
BEGIN TRANSACTION;
DELETE FROM `smr-homepage.SMR_HOMEPAGE.TB_L2_GA4_KEY_EVENTS`
WHERE event_date BETWEEN @start_date AND @end_date;
INSERT INTO `smr-homepage.SMR_HOMEPAGE.TB_L2_GA4_KEY_EVENTS` (
    event_date,
    event_ts,
    event_type,
    event_name,
    session_key,
    user_pseudo_id,
    hostname,
    page_path,
    link_url,
    link_text,
    file_name,
    form_id,
    click_text,
    cta_type,
    section_title,
    landing_page_path,
    source,
    medium,
    campaign,
    channel_group,
    is_test_traffic,
    loaded_at
  ) WITH ev AS (
    SELECT *,
      CASE
        event_name
        WHEN 'contact_submit' THEN 'contact_submit'
        WHEN 'file_download' THEN 'pdf_download'
        WHEN 'filed_download' THEN 'pdf_download'
        WHEN 'cta_click' THEN 'cta_click'
        WHEN 'click_toc' THEN 'toc_click'
      END AS event_type
    FROM `smr-homepage.SMR_HOMEPAGE.TB_L1_GA4_EVENTS`
    WHERE event_date BETWEEN @start_date AND @end_date
      AND event_name IN (
        'contact_submit',
        'file_download',
        'filed_download',
        'cta_click',
        'click_toc'
      )
  ),
  -- 자정 전에 시작한 세션도 붙도록 하루 앞부터
  s AS (
    SELECT session_key,
      landing_page_path,
      source,
      medium,
      campaign,
      channel_group,
      is_test_traffic
    FROM `smr-homepage.SMR_HOMEPAGE.TB_L2_GA4_SESSIONS`
    WHERE session_date BETWEEN DATE_SUB(@start_date, INTERVAL 1 DAY)
      AND @end_date
  )
SELECT ev.event_date,
  ev.event_ts,
  ev.event_type,
  ev.event_name,
  ev.session_key,
  ev.user_pseudo_id,
  ev.hostname,
  ev.page_path,
  ev.link_url,
  ev.link_text,
  ev.file_name,
  ev.form_id,
  ev.click_text,
  -- 버튼은 GTM [Click] CTA(a.btn, PDF 제외)로 수집. 문구가 짧은 버튼(Series K 등)은 link_url로 구분
  IF(
    ev.event_type = 'cta_click',
    CASE
      WHEN REGEXP_CONTAINS(LOWER(COALESCE(ev.click_text, '')), r'문의하기|contact')
      OR REGEXP_CONTAINS(COALESCE(ev.link_url, ''), r'#contact') THEN '문의하기'
      WHEN REGEXP_CONTAINS(COALESCE(ev.click_text, ''), r'시스템') THEN '시스템 바로가기'
      WHEN REGEXP_CONTAINS(
        REGEXP_REPLACE(LOWER(COALESCE(NET.HOST(ev.link_url), '')), r'^www\.', ''),
        r'^(smartmediarep\.com|seriesk\.tv)$'
      )
      AND REGEXP_REPLACE(LOWER(NET.HOST(ev.link_url)), r'^www\.', '') != ev.hostname THEN 'SMR↔Series K 이동'
      WHEN REGEXP_CONTAINS(COALESCE(ev.click_text, ''), r'목록') THEN '목록으로'
      WHEN REGEXP_CONTAINS(COALESCE(ev.link_url, ''), r'/sales-center') THEN '광고상품'
      ELSE '기타'
    END,
    NULL
  ) AS cta_type,
  ev.section_title,
  s.landing_page_path,
  s.source,
  s.medium,
  s.campaign,
  s.channel_group,
  COALESCE(s.is_test_traffic, ev.is_test_traffic) AS is_test_traffic,
  CURRENT_TIMESTAMP() AS loaded_at
FROM ev
  LEFT JOIN s USING (session_key);
COMMIT TRANSACTION;

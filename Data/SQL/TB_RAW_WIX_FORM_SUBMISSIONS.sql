-- raw_wix.TB_RAW_WIX_FORM_SUBMISSIONS: Wix Forms 문의 제출, 제출 1건 = 1행
-- 파티션 created_date, 클러스터 site. submission_id 기준 MERGE 적재(재실행해도 중복 없음)
-- 입력값 포함(이름·이메일·회사·문의 내용). 원본 입력은 submission_data, 응답 전체는 raw에 보관
CREATE TABLE IF NOT EXISTS `smr-homepage.SMR_HOMEPAGE.TB_RAW_WIX_FORM_SUBMISSIONS` (
  submission_id STRING NOT NULL OPTIONS(description = 'Wix 제출 ID'),
  site STRING NOT NULL OPTIONS(description = '사이트 구분: smr / seriesk'),
  site_id STRING OPTIONS(description = 'Wix 사이트 ID'),
  form_id STRING NOT NULL OPTIONS(description = 'Wix 폼 ID'),
  namespace STRING OPTIONS(description = '폼 소유 앱 (wix.form_app.form)'),
  status STRING OPTIONS(description = '제출 상태 (CONFIRMED 등)'),
  created_ts TIMESTAMP NOT NULL OPTIONS(description = '접수 시각 (Wix createdDate, UTC)'),
  created_date DATE NOT NULL OPTIONS(description = '접수 날짜 (Asia/Seoul)'),
  updated_ts TIMESTAMP OPTIONS(description = '수정 시각 (Wix updatedDate)'),
  seen BOOL OPTIONS(description = '대시보드 확인 여부'),
  last_name STRING OPTIONS(description = '성'),
  first_name STRING OPTIONS(description = '이름'),
  email STRING OPTIONS(description = '이메일'),
  company STRING OPTIONS(description = '회사명 (폼에 항목이 있을 때만)'),
  message STRING OPTIONS(description = '문의 내용'),
  consent BOOL OPTIONS(description = '개인정보 수집·이용 동의'),
  contact_id STRING OPTIONS(description = 'Wix 연락처 ID'),
  submission_data JSON OPTIONS(description = '입력값 원본 (Wix 필드 키 → 값)'),
  raw JSON OPTIONS(description = 'Wix 제출 응답 전체'),
  loaded_at TIMESTAMP OPTIONS(description = '적재 시각')
) PARTITION BY created_date CLUSTER BY site OPTIONS (
  description = 'Wix Forms 문의 제출 (입력값 포함)'
);
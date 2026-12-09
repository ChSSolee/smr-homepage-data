-- 분석 데이터셋 생성: 계층은 테이블 접두사(TB_RAW_ / TB_L1_ / TB_L2_ / TB_MART_)로 구분
-- GA4 내보내기 데이터셋(analytics_속성ID)은 GA4가 생성. 위치가 다르면 조인 불가라 같은 리전(asia-northeast3)으로 연결
CREATE SCHEMA IF NOT EXISTS `smr-homepage.SMR_HOMEPAGE` OPTIONS (
  location = 'asia-northeast3',
  description = 'SMR·Series K 홈페이지 GA4·Wix 데이터 가공 (RAW → L1 → L2 → MART)'
);
# SQL

GA4 내보내기 원본과 Wix 문의 제출을 BigQuery에서 대시보드용 테이블로 가공.

- 프로젝트 `smr-homepage`, 위치 `asia-northeast3`
- 데이터셋 `SMR_HOMEPAGE` 하나. 계층은 테이블 접두사(`TB_RAW_` / `TB_L1_` / `TB_L2_` / `TB_MART_`)로 구분

## 데이터 흐름

```mermaid
flowchart LR
  GA["analytics_속성ID.events_*<br/>(GA4 내보내기, 읽기 전용)"] --> E["TB_L1_GA4_EVENTS"]
  WIX["Wix Forms API"] --> F["TB_RAW_WIX_FORM_SUBMISSIONS"]
  E --> S["TB_L2_GA4_SESSIONS"]
  E --> P["TB_L2_GA4_PAGE_VIEWS"]
  E --> K["TB_L2_GA4_KEY_EVENTS"]
  S --> K
  S --> MS["TB_MART_DAILY_SITE"]
  P --> MS
  K --> MS
  F --> MS
  P --> MP["TB_MART_DAILY_PAGE"]
  K --> MP
  S --> MA["TB_MART_DAILY_ACQUISITION"]
  MS --> LS["Looker Studio"]
  MP --> LS
  MA --> LS
```

## 계층

| 계층 | 테이블 | 단위 행 | 용도 |
| --- | --- | --- | --- |
| 원본 | `analytics_속성ID.events_YYYYMMDD` | 이벤트 | GA4가 만드는 원본. 읽기만 함 |
| RAW | `TB_RAW_WIX_FORM_SUBMISSIONS` | 문의 제출 | Wix 실제 접수 (이름·이메일·회사·문의 내용 포함) |
| L1 | `TB_L1_GA4_EVENTS` | 이벤트 | 중첩 필드(`event_params` 등) 평탄화, 테스트 트래픽 표시 |
| L2 | `TB_L2_GA4_SESSIONS` | 세션 | 랜딩·유입·맞춤 채널·세션별 전환 |
| L2 | `TB_L2_GA4_PAGE_VIEWS` | 페이지 조회 | 이전·다음 페이지, 조회 순서 (이동 경로 분석) |
| L2 | `TB_L2_GA4_KEY_EVENTS` | 주요 이벤트 | 문의 접수·PDF 다운로드·버튼 클릭(버튼 구분)·목차 클릭 + 세션 유입 |
| MART | `TB_MART_DAILY_SITE` | 날짜 × 사이트 | 스코어카드·추이. 문의는 GA·Wix 기준 둘 다 |
| MART | `TB_MART_DAILY_PAGE` | 날짜 × 사이트 × 페이지 | 페이지 순위·랜딩·CMS 상세 |
| MART | `TB_MART_DAILY_ACQUISITION` | 날짜 × 사이트 × 유입 | 채널·UTM 성과 |
| LOG | `TB_LOG_JOB_RUN` | job 실행 | 성공·실패, 처리 기간, 행 수, 처리 용량, 실패 사유. `main.py`가 모든 job을 감싸 기록(`Jobs/RunLog.py`) |

## 적재 규칙

- 최근 5일을 날짜(파티션) 단위로 지우고 다시 넣음. GA4 일일 테이블은 도착 시각이 일정하지 않고(하루 넘게 늦기도 함) 최대 72시간까지 다시 갱신될 수 있어서
- GA4 원본은 날짜별로 일일 테이블(`events_YYYYMMDD`) 우선, 미도착 날짜는 `events_intraday_YYYYMMDD`(스트리밍 잠정치)로 적재. 일일 테이블이 오면 다음 실행에서 정식 데이터로 교체됨. GA4 스트리밍 내보내기가 켜져 있어야 함
- intraday에는 `session_traffic_source_last_click`·`traffic_source`·`is_active_user`가 비어 있음. 적재 SQL은 이 필드를 쓰지 않음(유입은 `collected_traffic_source`)
- 어제 원본이 일일·intraday 모두 없으면 30분 간격 2번 재확인 후 있는 날짜만 적재하고 계속 진행
- 같은 날짜를 여러 번 돌려도 결과가 같음(멱등). Wix 제출은 `submission_id` 기준 `MERGE`
- 테스트 트래픽(`is_test_traffic`): 운영 도메인(`smartmediarep.com`, `seriesk.tv`) 외 호스트, `tagassistant.google.com` 유입. MART에서는 제외
- `TB_L1_GA4_EVENTS`는 파티션 필터 필수(`require_partition_filter`). 날짜 조건 없는 전체 조회 방지

## 파일

- `DATASETS.sql`: 데이터셋(`SMR_HOMEPAGE`) 생성. 테이블보다 먼저 한 번 실행
- `TB_{계층}_*.sql`: 테이블 생성(DDL). 테이블 하나당 파일 하나, 파일명 = 테이블명. 계층 접두사 `RAW` / `L1` / `L2` / `MART`, 실행 기록은 `LOG`
- `Jobs/Queries/LOAD_TB_*.sql`: 매일 적재(DML). `@start_date`·`@end_date` 매개변수, 기간 안 날짜를 한 트랜잭션으로 지우고 다시 넣음. `main.py`의 job이 실행
- `TB_RAW_WIX_FORM_SUBMISSIONS`는 SQL 파일 없이 `Jobs/WixFormSubmissions.py`가 `MERGE`
- 이벤트 이름·매개변수는 GTM 컨테이너(`Data/GoogleTagManager` 내보내기) 기준: `contact_submit`, `file_download`, `cta_click`, `click_toc`, `scroll_depth`. 2026-12-09~10 GTM 오타 이름(`filed_download`, `sectieon_title`)도 같이 셈

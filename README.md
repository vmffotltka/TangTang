# EnjoyTrip - Spring Batch PJT

공공데이터로 지역 관광지를 찾아보고, 여행 계획을 짜고, 다녀온 곳을 나누는 여행 서비스 **EnjoyTrip**에
**여행 뉴스 데일리 리포트** 배치를 더했습니다.

매일 아침 6개 지역의 여행 뉴스를 수집 · 정제해 DB에 저장하고(F901, F902), 생성형 AI로 요약 · 영어 번역한 뒤(F903),
PDF 리포트로 만듭니다(F904). Spring Scheduler가 정해진 시각에 자동으로 실행합니다(F905).

| 폴더 | 내용 | 자세히 |
| --- | --- | --- |
| [`back/`](back/) | Back-End: Spring Boot REST API + MyBatis + MySQL, **Spring Batch** (`back/src/main/java/com/ssafy/enjoytrip/batch/`) | [back/README.md](back/README.md) |
| [`front/`](front/) | Front-End: Vue 3 + Vite SPA | [front/README.md](front/README.md) |

## Spring Batch PJT 산출물

| 산출물 (명세서 1.6) | 위치 |
| --- | --- |
| 1) 구현 소스코드 | [`back/src/main/java/com/ssafy/enjoytrip/batch/`](back/src/main/java/com/ssafy/enjoytrip/batch/) - config · tasklet · scheduler · ai · pdf · domain · dao 패키지 |
| 1) 수집한 데이터셋 | [`back/docs/batch/enjoytrip-news-dataset-20261209.csv`](back/docs/batch/enjoytrip-news-dataset-20261209.csv) - 배치가 수집 · 정제해 저장한 기사 72건<br/>[`back/docs/batch/enjoytrip-news-20261209-2.json`](back/docs/batch/enjoytrip-news-20261209-2.json) - PDF 리포트에 담은 기사 32건과 AI 요약 · 번역 결과 |
| 1) 생성된 PDF 문서 | [`back/docs/batch/enjoytrip-news-20261209-2.pdf`](back/docs/batch/enjoytrip-news-20261209-2.pdf) |
| 2) 고찰 보고서 | [`back/docs/BATCH_REPORT.md`](back/docs/BATCH_REPORT.md) - 배치 처리 흐름, 데이터 수집 방식, 장점 · 한계, 데이터 품질과 AI 결과, 운영 개선점 |
| 3) README.md | 이 문서 + [back/README.md의 Spring Batch 절](back/README.md#spring-batch---여행-뉴스-데일리-리포트) (실행 방법 · 기능 설명) |
| 요구사항 | [`back/docs/REQUIREMENTS.md` 1.6](back/docs/REQUIREMENTS.md#16-여행-뉴스-데일리-리포트-spring-batch-pjt) (F901 ~ F906) |
| 4) 제출 파일 | `Batch_EnjoyTrip_서울_10_유현서_김보빈.zip` - 이 저장소의 `master`를 그대로 묶은 것 (API 키 파일 `config.properties` 제외) |

팀: 서울 10반 유현서 · 김보빈

## 배치 구조

```mermaid
flowchart LR
  S["@Scheduled cron<br/>매일 07:00"] --> J
  A["POST /api/reports/run<br/>(관리자)"] --> J
  subgraph J["newsReportJob"]
    direction LR
    C["① collectNewsStep<br/>크롤링 · 정제 · 저장"] -- "reportId<br/>(ExecutionContext)" --> M["② summarizeNewsStep<br/>AI 요약 · 영어 번역"]
    M --> P["③ renderPdfStep<br/>PDF · 데이터셋 JSON"]
  end
  J --> DB[(MySQL<br/>news · news_report_*<br/>BATCH_*)]
  P --> F["*.pdf"]
```

| 요구사항 | 구현 |
| --- | --- |
| F901 데이터 수집 | 지역별 "○○ 여행" 뉴스 검색 (네이버 뉴스 API, 키가 없으면 Google 뉴스 RSS를 Jsoup으로 파싱) |
| F902 데이터 저장 | 태그 제거 · 지역 무관 / 사건사고 기사 제외 · 제목 유사도로 중복 제거 → `news` 저장, 최근 7일 기사를 지역마다 6건 리포트에 담음 |
| F903 AI 요약/번역 | Spring AI(GMS `gpt-4o-mini`), JSON Schema 고정 응답, 항목별 검사, 실패 시 재시도 후 규칙 기반 요약으로 대체 |
| F904 PDF 생성 | HTML+CSS → Openhtmltopdf (나눔고딕 내장), 지역별 기사 수 막대그래프 · 요약 · 기사 표 |
| F905 자동 실행 | `@Scheduled(cron = "${batch.news-report.cron}")` 기본 매일 07:00, 관리자 API로도 실행 |
| F906 고찰 보고서 | [back/docs/BATCH_REPORT.md](back/docs/BATCH_REPORT.md) |

## 실행 방법

필요한 것: JDK 21, MySQL 8, Node.js 20.19+ / pnpm

```bash
# 1) DB (back/ 에서)
mysql -u ssafy -p < db/schema.sql
mysql -u ssafy -p enjoytrip < db/data-init.sql
mysql -u ssafy -p enjoytrip < db/data-dummy.sql

# 2) 설정: back/src/main/resources/config.properties.example → config.properties 로 복사해 키 입력 (GMS 키 포함)

# 3) Back-End (back/)
./mvnw spring-boot:run                  # http://localhost:8080/enjoytrip/api, 배치는 매일 07:00 자동 실행

# 4) Front-End (front/)
pnpm install && pnpm dev                # http://localhost:5173/enjoytrip/
```

배치를 바로 돌려 보려면 관리자(`admin` / `admin1234`)로 로그인한 뒤 `POST /enjoytrip/api/reports/run`을 호출하거나,
`NEWS_REPORT_CRON="0 * * * * *"`로 서버를 띄우면 매분 실행됩니다. 자세한 내용은 [back/README.md](back/README.md#실행하기)를 보세요.

## 브랜치

| 브랜치 | 내용 |
| --- | --- |
| `master` | 최종 제출본. `front/`에는 내비게이션 개편 · 다크모드(`feat/nav-dark-mode`)가 병합되어 있습니다. |
| `feat/nav-dark-mode` | 팀원이 Front-End에서 작업한 내비게이션 개편 · 다크모드 브랜치를 그대로 보존 (`front/`) |

`back/`과 `front/`는 각각 Vue PJT 저장소의 커밋 기록을 그대로 가져왔습니다. (`git subtree`)

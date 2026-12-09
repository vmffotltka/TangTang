# EnjoyTrip - Web Vue.js PJT (Back-End)

공공데이터로 지역 관광지를 찾아보고, 여행 계획을 짜고, 다녀온 곳을 나누는 여행 서비스입니다.
Vue PJT에서 **Front-End를 JSP에서 Vue 3(Vite) SPA로 전부 바꾸고**, **QnA 게시판**을 새로 만들었습니다.
Back-End(Spring Boot + MyBatis)는 화면을 그리지 않고 REST API만 제공하며, 인증은 세션 대신 **JWT**를 씁니다.

**Spring Batch PJT**에서는 지역 여행 뉴스를 매일 수집하고 생성형 AI로 요약·번역해 PDF 리포트로 만드는
**여행 뉴스 데일리 리포트** 배치를 추가했습니다. → [Spring Batch](#spring-batch---여행-뉴스-데일리-리포트) · [고찰 보고서](docs/BATCH_REPORT.md)

| 저장소 | 내용 |
| --- | --- |
| **[enjoytrip-front](https://lab.ssafy.com/s16/a10/02.mini-projects/12.vueproject/vueproject_yhs_kvv_frontend)** | Front-End: Vue 3 + Vite SPA |
| **[enjoytrip-back](https://lab.ssafy.com/s16/a10/02.mini-projects/12.vueproject/vueproject_yhs_kvv_backend)** | Back-End: Spring Boot REST API + MyBatis + MySQL |

이 저장소는 **Back-End(REST API 서버)**입니다. 화면은 enjoytrip-front 저장소에 있습니다.

| 산출물 (명세서 1.5) | 위치 |
| --- | --- |
| 1) README.md | 이 문서 |
| 2) 개선된 요구사항 목록 | [docs/REQUIREMENTS.md](docs/REQUIREMENTS.md) |
| 3) 구현한 소스코드 | Spring Boot 소스 [`src/`](src/) · DB 스크립트 [`db/`](db/) (Vue 소스는 enjoytrip-front 저장소) |
| 3) 실행 화면 캡처 | 아래 [실행 화면](#실행-화면) (원본: [`docs/images/`](docs/images/)) |

| 산출물 (Spring Batch PJT 1.6) | 위치 |
| --- | --- |
| 1) 구현 소스코드 | [`src/main/java/com/ssafy/enjoytrip/batch/`](src/main/java/com/ssafy/enjoytrip/batch/) (config · tasklet · scheduler · ai · pdf · domain · dao) |
| 1) 수집한 데이터셋 | [`docs/batch/enjoytrip-news-dataset-20261209.csv`](docs/batch/enjoytrip-news-dataset-20261209.csv) (배치가 수집 · 정제해 저장한 기사 72건) · [`docs/batch/enjoytrip-news-20261209-2.json`](docs/batch/enjoytrip-news-20261209-2.json) (리포트에 담은 기사 32건 + AI 요약) |
| 1) 생성된 PDF 문서 | [`docs/batch/enjoytrip-news-20261209-2.pdf`](docs/batch/enjoytrip-news-20261209-2.pdf) |
| 2) 고찰 보고서 | [docs/BATCH_REPORT.md](docs/BATCH_REPORT.md) - 배치 처리 흐름, 데이터 수집 방식, 장점·한계, 데이터 품질과 AI 결과, 운영 개선점 |
| 3) README.md | 이 문서의 [Spring Batch](#spring-batch---여행-뉴스-데일리-리포트) - 개요, 실행 방법, 기능 설명. 요구사항은 [REQUIREMENTS.md 1.6](docs/REQUIREMENTS.md#16-여행-뉴스-데일리-리포트-spring-batch-pjt) |

## 목차

1. [기술 스택](#기술-스택)
2. [구조](#구조)
3. [실행 방법](#실행-방법)
4. [Spring Batch - 여행 뉴스 데일리 리포트](#spring-batch---여행-뉴스-데일리-리포트)
5. [실행 화면](#실행-화면)
6. [REST API](#rest-api)
7. [테스트](#테스트)

## 기술 스택

| 구분 | 내용 |
| --- | --- |
| Back-End | Java 21, Spring Boot 4.1 (Spring MVC), MyBatis, Spring AI 2.0 (AI 기능) |
| 배치 | Spring Batch 6 (JobRepository: MySQL `BATCH_*` 테이블), Spring Scheduler, Jsoup(RSS 파싱), Openhtmltopdf 1.0.10 (HTML → PDF, 나눔고딕 내장) |
| 인증 | JWT (jjwt) - Access Token + Refresh Token(HttpOnly 쿠키) |
| DB | MySQL |
| 공공데이터 | 한국관광공사 국문 관광정보·관광사진, 기상청 단기예보, 한국천문연구원 출몰시각, 한국환경공단 전기차 충전소 |
| 카카오 API | 카카오맵(화면), 다음 블로그 검색 · 키워드 장소 검색(관광지 후기, F119), 카카오모빌리티 자동차 길찾기(도로 동선, F120) |
| Front-End | 별도 저장소 enjoytrip-front (Vue 3 + Vite SPA) |

## 구조

### 전체 구성

```mermaid
flowchart LR
  subgraph Browser["브라우저 (Vue 3 SPA)"]
    V["views / components"] --> S["Pinia store<br/>(auth: Access Token)"]
    V --> A["api/*.js<br/>(axios)"]
  end
  A -- "REST (JSON)<br/>Authorization: Bearer" --> C
  subgraph Server["Spring Boot (/enjoytrip)"]
    I["JwtAuthInterceptor<br/>LoginInterceptor"] --> C["RestController"]
    C --> SV["Service"] --> D["DAO (MyBatis)"]
    SV --> E["external<br/>(공공데이터 · 뉴스 크롤러)"]
  end
  D --> DB[(MySQL)]
  E --> P["공공데이터포털 API"]
```

- **화면은 모두 Vue가 그립니다.** 백엔드는 `/api/**` 아래 REST API만 제공하고, 화면 이동은 Vue Router가 처리합니다.
- **MVC 계층**: `Controller`(요청·응답, 입력 검사) → `Service`(업무 규칙, 권한) → `DAO`(MyBatis SQL)로 나눴습니다.

### 인증 흐름 (JWT)

| 단계 | 동작 |
| --- | --- |
| 로그인 | `POST /api/auth/login` → 응답 본문에 **Access Token**(30분), `Set-Cookie`로 **Refresh Token**(14일, HttpOnly). DB에는 Refresh Token의 해시만 저장 |
| API 호출 | axios가 `Authorization: Bearer <Access Token>`을 붙임. 서버 `JwtAuthInterceptor`가 검증해 로그인 사용자를 넘기고, `LoginInterceptor`가 로그인 필수 API를 막음 |
| 만료 | 401을 받으면 `POST /api/auth/refresh`로 새 토큰을 받아 **원래 요청을 다시 보냄**. 쓴 Refresh Token은 폐기(재사용 방지) |
| 새로고침 | Access Token은 메모리에만 있으므로, 앱 시작 시 Refresh 쿠키로 다시 받아 로그인 상태를 이어 감 |
| 화면 권한 | 라우터 가드: `requiresAuth`(로그인 창을 띄우고 로그인 후 원래 화면으로), `requiresAdmin`(관리자만). 서버도 작성자·관리자를 다시 확인 |

### 폴더 구조

```
src/main/java/com/ssafy/enjoytrip/
├── controller/                 *RestController (REST API)
├── interceptor/                JwtAuthInterceptor, LoginInterceptor
├── auth/                       JwtProvider (토큰 발급 · 검증)
├── model/service/              업무 로직 (Board, Member, Auth, Plan, Hotplace, Attraction, Charger, News, Worldcup, Route, Doodle ...)
├── model/dao/                  MyBatis 매퍼 인터페이스 (SQL: src/main/resources/mappers/*.xml)
├── model/dto/                  DTO
├── external/                   공공데이터 · 뉴스 크롤링 · 카카오(검색 · 길찾기) 클라이언트
├── config/                     MVC 설정(인터셉터 등록), 예외 → JSON 응답
└── batch/                      Spring Batch - 여행 뉴스 데일리 리포트
    ├── config/                 Job · Step 설정, Step 간 데이터 승격, Job 결과 리스너
    ├── tasklet/                Step 작업: 수집(Collect) → 요약(Summarize) → PDF(RenderPdf)
    ├── scheduler/              @EnableScheduling, cron 스케줄러, Job 실행기(Launcher)
    ├── ai/                     생성형 AI 호출 · 응답 검사 · 규칙 기반 대체
    ├── pdf/                    HTML+CSS → PDF (Openhtmltopdf), 데이터셋 JSON
    ├── domain/                 NewsReport · NewsReportRegion · NewsReportItem
    └── dao/                    MyBatis 매퍼 (SQL: mappers/news-report.xml)
db/                             schema.sql, data-init.sql, data-dummy.sql, enjoytrip.sql(한 번에 실행), migration-vue.sql, migration-batch.sql
```

## 실행 방법

필요한 것: JDK 21, MySQL 8

### 1. DB 준비

```bash
# 프로젝트 루트에서 실행
mysql -u root -p < db/create-user.sql     # ssafy 계정이 없으면
mysql -u ssafy -p < db/enjoytrip.sql      # 스키마 + 기본 데이터 + 예시 데이터
```

이전 단계에서 만든 `enjoytrip` DB가 이미 있으면 데이터를 지우지 않고 이번 변경분(QnA 테이블, 비밀글, Refresh Token 테이블)만 적용합니다.

```bash
mysql -u ssafy -p enjoytrip < db/migration-vue.sql
mysql -u ssafy -p enjoytrip < db/migration-batch.sql   # Spring Batch PJT: 뉴스 리포트 테이블
```

> MySQL 클라이언트 버전에 따라 `enjoytrip.sql` 안의 `SOURCE` 줄이 동작하지 않으면 `schema.sql` → `data-init.sql` → `data-dummy.sql` 순서로 따로 실행합니다.
> Spring Batch의 실행 기록 테이블(`BATCH_*`)은 서버가 처음 뜰 때 자동으로 만듭니다.

| 예시 계정 | 비밀번호 | 권한 |
| --- | --- | --- |
| `admin` | `admin1234` | 관리자 (공지사항 작성, QnA 답변, 관광지 등록, 뉴스 수집) |
| `ssafy` | `ssafy1234` | 일반 회원 (다른 예시 회원도 비밀번호 같음) |

### 2. 설정 파일

`src/main/resources/config.properties.example`을 `config.properties`로 복사해 값을 넣습니다. (`config.properties`는 git에 올라가지 않습니다.)

| 키 | 설명 |
| --- | --- |
| `db.url`, `db.username`, `db.password` | MySQL 접속 정보 |
| `data.go.kr.service-key` | 공공데이터포털 인증키 (관광정보·관광사진·단기예보·출몰시각·충전소에 각각 활용신청) |
| `kakao.js-key` | 카카오맵 JavaScript 키 (플랫폼 Web에 프론트엔드 주소 `http://localhost:5173` 등록) |
| `kakao.rest-key` | (선택) 카카오 REST API 키 - 관광지 후기(F119)의 블로그 검색 · 카카오맵 장소 찾기, 여행 동선(F120)의 카카오모빌리티 자동차 길찾기. 비워 두면 후기 영역에 검색 링크만 보이고, 동선은 직선(점선)으로 그림 |
| `naver.client-id`, `naver.client-secret` | (선택) 뉴스 검색 API. 비워 두면 Google 뉴스 RSS를 크롤링 |
| `spring.ai.*` | (선택) 여행지 월드컵·관광지 AI 안내용 LLM. `spring.ai.model.chat=none`이면 AI 없이 동작 |
| `jwt.secret` | (배포 시) 32자 이상 임의 문자열. 비워 두면 개발용 기본값 |
| `app.cors.allowed-origins` | (선택) 프론트엔드를 다른 출처에서 직접 호출할 때 허용할 주소. 기본값 `http://localhost:5173` |

### 3. 실행

```bash
./mvnw spring-boot:run        # http://localhost:8080/enjoytrip/api
./mvnw package                # 배포용 war (target/)
```

화면은 프론트엔드 저장소(enjoytrip-front)를 실행해 **http://localhost:5173/enjoytrip/** 로 접속합니다. 이 서버는 `/api/**`(REST API)와 `/hotplace/image/**`(핫플 사진)만 제공하고, 오류는 모두 `{ "message": "..." }` JSON으로 돌려줍니다.

## Spring Batch - 여행 뉴스 데일리 리포트

매일 아침 6개 지역(서울·부산·제주·강원·경북·전남광주)의 여행 뉴스를 모아 **AI가 요약·번역한 PDF 리포트**를 만듭니다.
관리자가 버튼으로 하던 뉴스 수집(F106)을 배치가 대신하고, 여행자가 한눈에 볼 수 있는 문서로 정리합니다.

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
  P --> F["report.dir/*.pdf"]
```

| 요구사항 | 구현 |
| --- | --- |
| F901 데이터 수집 | `CollectNewsTasklet` - 지역별 "○○ 여행" 뉴스 검색 (네이버 뉴스 API, 키가 없으면 Google 뉴스 RSS를 Jsoup으로 파싱). 실패해도 저장된 기사로 계속 |
| F902 데이터 저장 | 태그·엔티티 제거 → 지역 무관·사건사고 기사 제외 → 제목 유사도로 같은 사건 중복 제거 → `news` 저장 → 최근 7일 기사를 지역마다 6건 리포트에 담음 |
| F903 AI 요약/번역 | `NewsSummarizer` - Spring AI(GMS `gpt-4o-mini`)에 JSON Schema 고정 응답으로 전체·지역·기사별 요약, 핵심어, **영어 번역**. 항목별 검사, 실패 시 2회 재시도 후 **규칙 기반 요약**으로 대체, 결과는 DB 저장 |
| F904 PDF 생성 | `NewsReportPdfRenderer` - HTML+CSS → Openhtmltopdf. 숫자 요약, 영어 요약, 지역별 기사 수 막대그래프, 지역 요약·핵심어, 기사 표(원문 링크), 쪽 번호. 나눔고딕 내장 |
| F905 자동 실행 | `NewsReportScheduler` - `batch.news-report.cron` (기본 `0 0 7 * * *`, 서울 시간). 관리자 API로도 실행, 동시에 하나만 |
| F906 고찰 보고서 | [docs/BATCH_REPORT.md](docs/BATCH_REPORT.md) |

결과물 예시: [PDF](docs/batch/enjoytrip-news-20261209-2.pdf) · [데이터셋 JSON](docs/batch/enjoytrip-news-20261209-2.json) · [수집 데이터셋 CSV](docs/batch/enjoytrip-news-dataset-20261209.csv) (2026-12-09 스케줄러 실행, 기사 601건 수집 → 36건 저장 → 32건 요약, 22초)

### 실행하기

AI 요약을 쓰려면 `config.properties`(또는 환경변수)에 GMS 키를 넣습니다. 키가 없으면 규칙 기반 요약으로 PDF를 만듭니다.

```properties
spring.ai.model.chat=openai
spring.ai.openai.api-key=발급받은_GMS_키
spring.ai.openai.base-url=https://gms.ssafy.io/gmsapi/api.openai.com/v1
```

| 방법 | 명령 |
| --- | --- |
| 스케줄 (기본 매일 07:00) | 서버만 띄우면 됩니다: `./mvnw spring-boot:run` |
| 스케줄 주기 바꾸기 (예: 매분) | `NEWS_REPORT_CRON="0 * * * * *" ./mvnw spring-boot:run` (PowerShell: `$env:NEWS_REPORT_CRON="0 * * * * *"`) |
| 지금 바로 (관리자) | `POST /enjoytrip/api/reports/run` (선택: `?date=2026-12-09`) - Job이 끝나면 `{ jobExecutionId, status, reportId, pdfFile }` |
| 결과 보기 | `GET /enjoytrip/api/reports` → `GET /enjoytrip/api/reports/{id}/pdf` |

PDF와 데이터셋 JSON은 `report.dir`(기본: 사용자 홈의 `enjoytrip-report`)에 `enjoytrip-news-날짜-번호.pdf`로 저장됩니다.
실행 기록은 `BATCH_JOB_EXECUTION` · `BATCH_STEP_EXECUTION`(Step별 read / filter / write 건수), 리포트 상태는 `news_report.status`(COLLECTED → SUMMARIZED → COMPLETED / FAILED)에서 확인합니다.

## 실행 화면

> 2026-12-04, 실제 공공데이터·카카오 키로 실행해 1440×900 화면을 찍었습니다. 요구사항 번호는 [개선된 요구사항 목록](docs/REQUIREMENTS.md)과 같습니다.

### 메인 · 회원 (F107, F108)

메인 화면에서 바로 여행지 월드컵을 시작하거나 관광지를 둘러볼 수 있습니다. 로그인·회원가입·비밀번호 찾기는 어느 화면에서든 같은 창으로 뜨고, 로그인이 필요한 화면에 들어가면 로그인 후 그 화면으로 돌아옵니다.

| 메인 | 로그인 |
| --- | --- |
| ![메인 화면: 월드컵 시작, 관광지 둘러보기 버튼](docs/images/01-home.jpg) | ![로그인 창: 아이디, 비밀번호, 아이디 저장, 비밀번호 찾기](docs/images/02-login.jpg) |
| **회원가입** | **비밀번호 찾기** (아이디 + 이메일 → 임시 비밀번호) |
| ![회원가입 창: 아이디 중복 확인, 비밀번호, 이메일, 지역](docs/images/03-signup.jpg) | ![비밀번호 찾기 창](docs/images/04-find-password.jpg) |
| **마이페이지** (정보 조회·수정, 비밀번호 변경, 탈퇴) | |
| ![마이페이지: 회원 정보 수정과 탈퇴](docs/images/05-mypage.jpg) | |

### 지역별 관광정보 (F101 ~ F103, F111 ~ F113, F119)

시도·구군을 고르거나 지도를 움직여 관광지를 찾습니다. 유형 버튼은 여러 개를 함께 고를 수 있고, 가까운 마커는 숫자 묶음으로 보입니다. 목록이나 마커를 누르면 정보창, **상세보기**를 누르면 사진·소개·후기·날씨·일출일몰·AI 안내가 있는 상세 창이 열립니다.

| F101 지역별 조회 (부산 해운대구, 전체 유형) | F102 관광지 · 숙박 · 음식점 |
| --- | --- |
| ![부산 해운대구 관광지 308건과 정보창](docs/images/06-attraction-all.jpg) | ![관광지·숙박·음식점만 골라 본 지도와 목록](docs/images/07-attraction-f102.jpg) |
| **F103 문화시설 · 공연 · 여행코스 · 쇼핑** | **F112 추천 사진** (한국관광공사 관광사진) |
| ![문화시설·축제공연행사·여행코스·쇼핑만 골라 본 지도](docs/images/08-attraction-f103.jpg) | ![추천 사진 탭](docs/images/09-attraction-gallery.jpg) |
| **관광지 상세** (사진 넘겨 보기, AI 여행 안내) | **F111 날씨 · F113 일출/일몰** (기상청 · 한국천문연구원) |
| ![관광지 상세 창: 대표 사진, 주소, 전화, AI 여행 안내](docs/images/10-attraction-detail.jpg) | ![관광지 상세의 현재 날씨, 4일 예보, 일출·일몰 시각](docs/images/11-attraction-detail-weather.jpg) |
| **F119 관광지 후기** (다음 블로그 후기 3개, 카카오맵 리뷰·별점 연결) | |
| ![관광지 상세의 후기: 블로그 후기 3개와 카카오맵 리뷰·별점 보기, 블로그 후기 더 보기 버튼](docs/images/38-attraction-reviews.jpg) | |

### 나의 여행계획 (F104, F111, F113, F114, F120, F121)

화면 전체가 지도이고, 왼쪽에 떠 있는 여행 시트에서 계획을 짭니다. 담은 여행지는 **일차마다 다른 색**으로 **실제 도로를 따라** 이어지고, 구간마다 자동차 시간·거리가 붙습니다. 타임라인에서 **드래그 앤 드롭**이나 ▲▼로 순서를 바꾸고, 일차 탭에 끌어다 놓으면 그 일차로 옮겨집니다. 메모·경비, 날씨, 충전소, 저장한 계획은 시트 옆 서랍으로 열립니다.

| 처음 화면 (검색 · 지도에 그리기 · 월드컵으로 시작) | 1박 2일 계획 (일차별 색, 도로 동선, 구간 시간·거리) |
| --- | --- |
| ![여행계획 처음 화면: 세 가지 시작 방법](docs/images/39-plan-start.jpg) | ![서울 1박 2일 계획: 일차별 색으로 도로를 따라 그린 동선과 사진 타임라인](docs/images/14-plan.jpg) |
| **2일차만 보기 + F121 주변 관광지** (화면 곳곳에 고르게) | **일차별 날씨 · 일출/일몰** (서랍) |
| ![2일차 탭: 2일차 동선과 화면 곳곳에 퍼진 주변 관광지 핀](docs/images/40-plan-day.jpg) | ![일차별 날씨 서랍](docs/images/15-plan-weather.jpg) |
| **저장한 계획** (불러오기 · 공유 링크 · 삭제) | **경로 주변 충전소** (여행지마다 2km 안) |
| ![저장한 여행계획 서랍](docs/images/17-plan-saved.jpg) | ![불러온 부산 계획의 여행지별 주변 충전소](docs/images/16-plan-chargers.jpg) |

### 낙서로 코스 만들기 (F122)

지도 위에 손가락이나 마우스로 선을 쓱 그리거나 하트·별·원·물결 모양을 고르면, **그린 선을 따라** 가까운 관광지를 선의 순서대로 골라 코스를 만듭니다. 곳 수(3 ~ 8곳)와 테마(전체 · 볼거리 · 먹거리)를 바꿀 수 있고, 만든 코스는 **여행계획에 담기**로 바로 이어집니다.

| 시작 (장소로 이동한 뒤 그리기) | 서울 시내에 그린 선 → 5곳 코스 |
| --- | --- |
| ![낙서 코스 시작 화면: 지도와 그리기 도구](docs/images/43-doodle-start.jpg) | ![서울에 그린 선(빨간 점선)을 따라 고른 5곳과 도로 동선](docs/images/44-doodle-course.jpg) |
| **경주에 하트 모양** | |
| ![경주에 그린 하트를 따라 고른 5곳](docs/images/45-doodle-heart.jpg) | |

### 핫플 자랑하기 (F105, F121)

**둘러보기**는 화면 전체가 모두의 핫플 지도입니다. 동그란 사진 핀과 아래쪽 폴라로이드 카드로 보고, 장소 유형으로 거릅니다. **자랑하기**는 한 화면에 한 질문씩 ① 사진 → ② 여기 맞나요? → ③ 이름·한 줄 자랑·유형 순서로 진행합니다. 사진 속 촬영 위치·날짜(EXIF)가 있으면 미리 채웁니다.

| 둘러보기 (사진 핀 · 폴라로이드 카드) | ① 사진 한 장 |
| --- | --- |
| ![핫플 지도: 사진 핀과 폴라로이드 카드 줄, 고른 핫플 카드](docs/images/19-hotplace-list.jpg) | ![핫플 자랑하기 첫 질문: 사진 올리기](docs/images/18-hotplace.jpg) |
| **② 여기 맞나요?** (장소 검색 · 지도 누르기 · 주변 관광지 핀) | **③ 이름 · 한 줄 자랑 · 유형 · 다녀온 날** |
| ![두 번째 질문: 경복궁을 검색해 위치 고르기](docs/images/41-hotplace-place.jpg) | ![세 번째 질문: 이름, 소개, 장소 유형, 날짜 입력](docs/images/42-hotplace-about.jpg) |

### QnA 게시판 (F116) - 이번 PJT 필수 기능

회원이 질문을 남기면 관리자가 답변합니다. 목록에서 **답변 대기 / 답변 완료**를 바로 보고, **비밀글**은 작성자와 관리자만 열 수 있습니다.

| QnA 목록 (답변 상태, 비밀글 🔒) | 질문하기 (비밀글 선택) |
| --- | --- |
| ![QnA 목록: 답변 대기/완료 표시와 비밀글 자물쇠](docs/images/25-qna-list.jpg) | ![QnA 질문 작성 화면, 비밀글 체크](docs/images/27-qna-write.jpg) |
| **답변 완료된 비밀글** (작성자 본인이 열람) | **관리자 답변 작성** |
| ![답변 완료 상태의 비밀글과 관리자 답변](docs/images/26-qna-answered.jpg) | ![관리자가 답변 대기 질문에 답변을 작성](docs/images/28-qna-admin-answer.jpg) |

### 공지사항 · 여행정보공유 (F109, F110)

| F109 공지사항 목록 | F110 여행정보공유 목록 (검색 · 페이지) |
| --- | --- |
| ![공지사항 목록](docs/images/20-notice-list.jpg) | ![여행정보공유 목록](docs/images/21-board-list.jpg) |
| **글 상세 · 댓글** | **글쓰기** |
| ![게시글 상세와 댓글](docs/images/22-board-detail.jpg) | ![게시글 작성](docs/images/23-board-write.jpg) |
| **글 수정** | |
| ![게시글 수정](docs/images/24-board-edit.jpg) | |

### 전기차 충전소 · 관광지 뉴스 · 관광지 등록 (F114, F106, F115)

| F114 전기차 충전소 (충전기별 실시간 상태) | F106 관광지 뉴스 (크롤링 → DB, 지역별) |
| --- | --- |
| ![충전소 목록과 지도, 충전기별 상태 정보창](docs/images/12-charger.jpg) | ![지역별로 거른 관광지 뉴스 카드](docs/images/13-news.jpg) |
| **F115 관리자 관광지 등록** (지도 클릭 → 주소 자동 입력) | |
| ![관리자 관광지 등록 화면](docs/images/29-attraction-regist.jpg) | |

### 여행지 월드컵 (F117)

취향 질문 12개에 답하면 어울리는 관광지로 대진을 만들고, 1:1로 고른 결과로 취향 리포트와 일차별 코스를 만듭니다. 만든 코스는 나의 여행계획에 저장됩니다. 진행 중인 대진은 서버에 id로 보관해 새로고침해도 이어서 할 수 있습니다.

| 시작 | 취향 질문 |
| --- | --- |
| ![월드컵 시작 화면](docs/images/30-worldcup-intro.jpg) | ![취향 질문: 두 카드 중 하나 고르기](docs/images/31-worldcup-quiz.jpg) |
| **대결** | **취향 리포트** |
| ![16강 대결 화면](docs/images/32-worldcup-match.jpg) | ![우승지와 취향 리포트](docs/images/33-worldcup-report.jpg) |
| **여행 코스** (일차별 도로 동선 미리보기 지도, 나의 여행계획에 저장) | |
| ![1박 2일 코스와 일차별 도로 동선 미리보기 지도](docs/images/34-worldcup-course.jpg) | |

### 모바일 화면 (NF102)

| 메인 | QnA | 지역별 관광정보 |
| --- | --- | --- |
| ![모바일 메인](docs/images/35-mobile-home.jpg) | ![모바일 QnA 목록](docs/images/36-mobile-qna.jpg) | ![모바일 지역별 관광정보: 패널 아래 지도](docs/images/37-mobile-attraction.jpg) |
| **여행계획** (지도 아래 여행 시트) | **낙서 코스** (손가락으로 그리기) | **핫플 둘러보기** |
| ![모바일 여행계획: 지도 위 도로 동선과 아래쪽 여행 시트](docs/images/46-mobile-plan.jpg) | ![모바일 낙서 코스: 물결 모양 코스](docs/images/47-mobile-doodle.jpg) | ![모바일 핫플 지도: 사진 핀과 폴라로이드 카드](docs/images/48-mobile-hotplace.jpg) |

## REST API

모든 주소는 context path `/enjoytrip` 아래에 있습니다. 🔒 로그인 필요, 👑 관리자만. 오류는 `{ "message": "..." }`와 상태 코드(400·401·403·404·409 등)로 돌려줍니다.

| 기능 | 메서드 · 주소 | 설명 |
| --- | --- | --- |
| 인증 | `POST /api/auth/login` | 로그인 → Access Token + Refresh 쿠키 |
| | `POST /api/auth/refresh` | Refresh 쿠키로 토큰 재발급 |
| | `POST /api/auth/logout` | Refresh Token 폐기 |
| | `POST /api/auth/password-reset` | 아이디 + 이메일 확인 후 임시 비밀번호 |
| 회원 | `POST /api/members` | 회원가입 |
| | `GET /api/members/{id}/available` | 아이디 중복 확인 |
| | `GET · PUT · DELETE /api/members/me` 🔒 | 내 정보 조회 · 수정 · 탈퇴 |
| 게시판 | `GET /api/boards?type={board\|notice\|qna}&key=&word=&page=` | 목록 (검색 · 페이지) |
| | `GET /api/boards/{no}` | 상세 (+ 댓글, QnA 답변, 수정·삭제·답변 가능 여부) |
| | `POST /api/boards` 🔒 · `PUT · DELETE /api/boards/{no}` 🔒 | 글 등록 · 수정 · 삭제 (공지사항은 👑) |
| | `POST /api/boards/{no}/comments` 🔒 · `DELETE /api/boards/comments/{id}` 🔒 | 댓글 (여행정보공유만) |
| | `PUT · DELETE /api/boards/{no}/answer` 👑 | QnA 답변 등록·수정 · 삭제 |
| 관광지 | `GET /api/attractions?sido=&gugun=&type=` | 지역별 조회 |
| | `GET /api/attractions/nearby` · `/search?keyword=` · `/gallery` · `/{contentId}` | 주변 · 이름 검색 · 추천 사진 · 상세 |
| | `GET /api/attractions/{contentId}/reviews` | 후기: 블로그 후기 3개 · 카카오맵 장소 주소 (F119) |
| | `GET /api/attractions/spread?swLat=&swLng=&neLat=&neLng=&cell=&type=` | 지도 화면을 칸으로 나눠 칸마다 대표 관광지 한 곳 (F121, 반경 20km 까지) |
| | `GET /api/attractions/admin` · `POST /api/attractions` · `DELETE /api/attractions/{id}` 👑 | 관리자 관광지 등록 |
| 지역 | `GET /api/regions` · `/api/regions/{sidoCode}/guguns` | 시도 · 구군 |
| 날씨 | `GET /api/weather/current` · `/forecast` · `/sun` | 현재 날씨 · 단기예보 · 일출일몰 |
| 충전소 | `GET /api/chargers?sido=&gugun=` | 충전소와 충전기 상태 |
| 여행계획 | `GET · POST /api/plans` 🔒 · `GET · PUT · DELETE /api/plans/{id}` 🔒 | 내 여행계획 CRUD |
| | `GET /api/plans/{id}/chargers` 🔒 | 여행지별 주변 충전소 |
| 동선 | `GET /api/routes?points=위도,경도;위도,경도;...` | 방문 순서대로 자동차 도로 동선과 구간별 시간·거리 (F120, 못 찾은 구간은 `road=false` 직선) |
| 낙서 코스 | `POST /api/doodle/course` `{ path, count, theme }` | 그린 선을 따라 관광지 3 ~ 8곳을 골라 순서대로 (F122) |
| 핫플 | `GET /api/hotplaces/types` · `GET /api/hotplaces` · `POST /api/hotplaces` 🔒 · `DELETE /api/hotplaces/{id}` 🔒 | 핫플 (사진은 multipart) |
| 뉴스 | `GET /api/news?region=` · `POST /api/news/collect` 👑 | 뉴스 조회 · 수집 |
| 월드컵 | `GET /api/worldcup/options` · `GET /api/worldcup/current?id=` · `POST /api/worldcup` · `/votes` · `/undo` · `/report?id=` · `/course` | 여행지 월드컵 |
| AI 안내 | `POST /api/ai/trips/planned` · `/planned/stream` | 관광지 AI 안내 |
| 뉴스 리포트 | `GET /api/reports?limit=` · `GET /api/reports/{id}` | 리포트 목록(실행 중 여부) · 상세(지역 요약 · 기사) |
| | `GET /api/reports/{id}/pdf` | 리포트 PDF (브라우저에서 열림) |
| | `POST /api/reports/run?date=` 👑 | newsReportJob 바로 실행 (수십 초, 실행 중이면 409) |
| 설정 | `GET /api/config` | 화면에서 쓰는 공개 설정 (카카오맵 키) |

## 테스트

```bash
./mvnw test     # MySQL 필요. 실제 API 키가 필요한 테스트는 자동으로 건너뜀
```

2026-12-04 결과: **181개 실행, 실패 0**, 7개 건너뜀(실제 LLM·공공데이터 키가 필요한 연결 테스트).
화면은 실행한 앱에서 회원·관리자로 각 기능을 직접 조작해 확인했고, 위 실행 화면이 그 결과입니다.

Spring Batch PJT에서 16개를 더했습니다. `NewsReportJobTest`는 크롤러와 AI만 mock으로 바꾸고 **실제 Job을 MySQL · JobRepository와 함께 끝까지 실행**해, 정상 흐름 · 크롤링 실패 시 계속 진행 · PDF 실패 시 FAILED 표시를 확인합니다.
`NewsSummarizerTest`(AI 응답 검사 · 재시도 · 규칙 기반 대체), `NewsReportPdfRendererTest`(PDF · 데이터셋), `NewsReportRestControllerTest`(권한)도 있습니다.

2026-12-09 결과: **197개 실행**, 배치 테스트 16개 모두 통과. 실패 2개는 `WorldcupDaoTest`로, 전국 관광지(`AttractionBulkLoader`)를 적재하지 않은 새 DB(예시 관광지 22곳)에서 부산 해수욕장 8곳 이상을 기대하는 테스트입니다. 전국 관광지를 적재한 DB에서는 통과합니다.

---

이전 단계(Spring AI PJT)의 산출물: [기능별 실행·검증 결과](docs/RESULTS.md), [고찰 보고서](docs/REPORT.md)

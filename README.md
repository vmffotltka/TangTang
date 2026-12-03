# EnjoyTrip - Web Vue.js PJT

공공데이터로 지역 관광지를 찾아보고, 여행 계획을 짜고, 다녀온 곳을 나누는 여행 서비스입니다.
이번 단계에서는 **Front-End를 JSP에서 Vue 3(Vite) SPA로 전부 바꾸고**, **QnA 게시판**을 새로 만들었습니다.
Back-End(Spring Boot + MyBatis)는 화면을 그리지 않고 REST API만 제공하며, 인증은 세션 대신 **JWT**를 씁니다.

| 산출물 (명세서 1.5) | 위치 |
| --- | --- |
| 1) README.md | 이 문서 |
| 2) 개선된 요구사항 목록 | [docs/REQUIREMENTS.md](docs/REQUIREMENTS.md) |
| 3) 구현한 소스코드 | Front-End [`frontend/`](frontend/) · Back-End [`src/`](src/) · DB [`db/`](db/) |
| 3) 실행 화면 캡처 | 아래 [실행 화면](#실행-화면) (원본: [`docs/images/`](docs/images/)) |

## 목차

1. [기술 스택](#기술-스택)
2. [구조](#구조)
3. [실행 방법](#실행-방법)
4. [실행 화면](#실행-화면)
5. [REST API](#rest-api)
6. [테스트](#테스트)

## 기술 스택

| 구분 | 내용 |
| --- | --- |
| Front-End | Vue 3 (`<script setup>`), Vite, Vue Router, Pinia, axios, Bootstrap 5.3, pnpm |
| Front-End 라이브러리 | `jwt-decode` (토큰 만료·권한 확인), `nprogress` + `@vueuse/integrations` (요청 진행 표시줄) |
| Back-End | Java 21, Spring Boot 4.1 (Spring MVC), MyBatis, Spring AI 2.0 (AI 기능) |
| 인증 | JWT (jjwt) - Access Token + Refresh Token(HttpOnly 쿠키) |
| DB | MySQL |
| 지도 | Kakao Map JavaScript API (장소 검색, 좌표 ↔ 주소, 마커 클러스터) |
| 공공데이터 | 한국관광공사 국문 관광정보·관광사진, 기상청 단기예보, 한국천문연구원 출몰시각, 한국환경공단 전기차 충전소 |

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

- **화면은 모두 Vue가 그립니다.** Spring은 `/api/**` 아래 REST API와 빌드된 Vue 파일(`index.html`, JS, CSS)만 내보냅니다.
  주소창에 `/enjoytrip/plan`처럼 직접 들어와도 `SpaController`가 `index.html`을 돌려주고, 나머지는 Vue Router가 처리합니다.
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
frontend/                       Vue 3 SPA (Vite)
├── src/
│   ├── api/                    REST 호출 (http.js: axios 인스턴스, 토큰 · 자동 재발급 · 진행 표시줄)
│   ├── stores/                 Pinia - auth(로그인 사용자 · 토큰), ui(로그인 창 · 알림)
│   ├── router/                 화면 주소와 권한(requiresAuth / requiresAdmin)
│   ├── views/                  화면 (attraction, plan, hotplace, board, member, charger, news, worldcup, admin)
│   ├── components/             화면 조각 (layout, auth, attraction, map, charger, worldcup, common ...)
│   ├── composables/            지도 정보창 · "이 지도에서 다시 찾기" 등 여러 화면이 쓰는 로직
│   └── utils/                  카카오맵, 날씨 · 사진(EXIF) · 여행계획 임시 저장 등 도우미
└── vite.config.js              base /enjoytrip/, 개발 서버 → Spring 프록시, 빌드 결과는 src/main/resources/static

src/main/java/com/ssafy/enjoytrip/
├── controller/                 *RestController (REST API), SpaController (Vue 화면 주소 → index.html)
├── interceptor/                JwtAuthInterceptor, LoginInterceptor
├── auth/                       JwtProvider (토큰 발급 · 검증)
├── model/service/              업무 로직 (Board, Member, Auth, Plan, Hotplace, Attraction, Charger, News, Worldcup ...)
├── model/dao/                  MyBatis 매퍼 인터페이스 (SQL: src/main/resources/mappers/*.xml)
├── model/dto/                  DTO
├── external/                   공공데이터 · 뉴스 크롤링 클라이언트
└── config/                     MVC 설정(인터셉터 등록), 예외 → JSON 응답

db/                             schema.sql, data-init.sql, data-dummy.sql, enjoytrip.sql(한 번에 실행), migration-vue.sql
```

## 실행 방법

필요한 것: JDK 21, MySQL 8, Node.js 20.19 또는 22.12 이상(개발은 24), pnpm (개발은 12)

### 1. DB 준비

```bash
# 프로젝트 루트에서 실행
mysql -u root -p < db/create-user.sql     # ssafy 계정이 없으면
mysql -u ssafy -p < db/enjoytrip.sql      # 스키마 + 기본 데이터 + 예시 데이터
```

이전 단계에서 만든 `enjoytrip` DB가 이미 있으면 데이터를 지우지 않고 이번 변경분(QnA 테이블, 비밀글, Refresh Token 테이블)만 적용합니다.

```bash
mysql -u ssafy -p enjoytrip < db/migration-vue.sql
```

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
| `kakao.js-key` | 카카오맵 JavaScript 키 (플랫폼 Web에 `http://localhost:8080`, `http://localhost:5173` 등록) |
| `naver.client-id`, `naver.client-secret` | (선택) 뉴스 검색 API. 비워 두면 Google 뉴스 RSS를 크롤링 |
| `spring.ai.*` | (선택) 여행지 월드컵·관광지 AI 안내용 LLM. `spring.ai.model.chat=none`이면 AI 없이 동작 |
| `jwt.secret` | (배포 시) 32자 이상 임의 문자열. 비워 두면 개발용 기본값 |

### 3-A. 개발 모드 (Vue 개발 서버 + Spring)

```bash
# 터미널 1 - Back-End (http://localhost:8080/enjoytrip/api)
./mvnw spring-boot:run

# 터미널 2 - Front-End (http://localhost:5173/enjoytrip/)
cd frontend
pnpm install
pnpm dev
```

Vite 개발 서버가 `/enjoytrip/api` 요청을 8080으로 넘기므로(같은 출처) Refresh Token 쿠키가 그대로 오갑니다.
접속 주소: **http://localhost:5173/enjoytrip/**

### 3-B. 배포 모드 (Spring 하나로 실행)

```bash
cd frontend && pnpm install && pnpm build   # → src/main/resources/static 에 빌드
cd .. && ./mvnw spring-boot:run              # 또는 ./mvnw package 후 war 실행
```

접속 주소: **http://localhost:8080/enjoytrip/**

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

### 지역별 관광정보 (F101 ~ F103, F111 ~ F113)

시도·구군을 고르거나 지도를 움직여 관광지를 찾습니다. 유형 버튼은 여러 개를 함께 고를 수 있고, 가까운 마커는 숫자 묶음으로 보입니다. 목록이나 마커를 누르면 정보창, **상세보기**를 누르면 사진·소개·날씨·일출일몰·AI 안내가 있는 상세 창이 열립니다.

| F101 지역별 조회 (부산 해운대구, 전체 유형) | F102 관광지 · 숙박 · 음식점 |
| --- | --- |
| ![부산 해운대구 관광지 308건과 정보창](docs/images/06-attraction-all.jpg) | ![관광지·숙박·음식점만 골라 본 지도와 목록](docs/images/07-attraction-f102.jpg) |
| **F103 문화시설 · 공연 · 여행코스 · 쇼핑** | **F112 추천 사진** (한국관광공사 관광사진) |
| ![문화시설·축제공연행사·여행코스·쇼핑만 골라 본 지도](docs/images/08-attraction-f103.jpg) | ![추천 사진 탭](docs/images/09-attraction-gallery.jpg) |
| **관광지 상세** (사진 넘겨 보기, AI 여행 안내) | **F111 날씨 · F113 일출/일몰** (기상청 · 한국천문연구원) |
| ![관광지 상세 창: 대표 사진, 주소, 전화, AI 여행 안내](docs/images/10-attraction-detail.jpg) | ![관광지 상세의 현재 날씨, 4일 예보, 일출·일몰 시각](docs/images/11-attraction-detail-weather.jpg) |

### 나의 여행계획 (F104, F111, F113, F114)

검색해서 담은 여행지를 왼쪽 목록에서 **드래그 앤 드롭**이나 ▲▼로 순서를 바꾸면 지도의 동선과 구간 거리가 바로 바뀝니다. 오른쪽에서 일정·경비·상세 계획을 입력해 저장하고, 일차별 날씨와 경로 주변 충전소를 확인합니다.

| 일정 작성 (동선, 구간 거리, 방문 일차, 경비, 상세 계획) | 일차별 날씨 · 일출/일몰 |
| --- | --- |
| ![여행계획: 여행지 4곳의 동선과 일정 정보](docs/images/14-plan.jpg) | ![일차별 날씨 탭](docs/images/15-plan-weather.jpg) |
| **저장 목록** (불러오기 · 공유 링크 · 삭제) | **경로 주변 충전소** (여행지마다 2km 안) |
| ![저장한 여행계획 목록](docs/images/17-plan-saved.jpg) | ![불러온 부산 계획의 여행지별 주변 충전소](docs/images/16-plan-chargers.jpg) |

### 핫플 자랑하기 (F105)

사진을 올리면 사진 속 촬영 위치·날짜(EXIF)로 지도와 날짜를 채웁니다. 장소를 검색하거나 지도를 눌러 위치를 정하고, 장소 유형과 소개를 적어 등록합니다.

| 핫플 등록 | 등록된 핫플 |
| --- | --- |
| ![핫플 등록: 사진, 이름, 날짜, 장소 유형, 소개와 지도 위치](docs/images/18-hotplace.jpg) | ![등록한 핫플이 목록과 지도에 사진과 함께 표시](docs/images/19-hotplace-list.jpg) |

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
| **여행 코스** (나의 여행계획에 저장) | |
| ![1박 2일 코스와 동선 미리보기](docs/images/34-worldcup-course.jpg) | |

### 모바일 화면 (NF102)

| 메인 | QnA | 지역별 관광정보 |
| --- | --- | --- |
| ![모바일 메인](docs/images/35-mobile-home.jpg) | ![모바일 QnA 목록](docs/images/36-mobile-qna.jpg) | ![모바일 지역별 관광정보: 패널 아래 지도](docs/images/37-mobile-attraction.jpg) |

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
| | `GET /api/attractions/admin` · `POST /api/attractions` · `DELETE /api/attractions/{id}` 👑 | 관리자 관광지 등록 |
| 지역 | `GET /api/regions` · `/api/regions/{sidoCode}/guguns` | 시도 · 구군 |
| 날씨 | `GET /api/weather/current` · `/forecast` · `/sun` | 현재 날씨 · 단기예보 · 일출일몰 |
| 충전소 | `GET /api/chargers?sido=&gugun=` | 충전소와 충전기 상태 |
| 여행계획 | `GET · POST /api/plans` 🔒 · `GET · PUT · DELETE /api/plans/{id}` 🔒 | 내 여행계획 CRUD |
| | `GET /api/plans/{id}/chargers` 🔒 | 여행지별 주변 충전소 |
| 핫플 | `GET /api/hotplaces/types` · `GET /api/hotplaces` · `POST /api/hotplaces` 🔒 · `DELETE /api/hotplaces/{id}` 🔒 | 핫플 (사진은 multipart) |
| 뉴스 | `GET /api/news?region=` · `POST /api/news/collect` 👑 | 뉴스 조회 · 수집 |
| 월드컵 | `GET /api/worldcup/options` · `GET /api/worldcup/current?id=` · `POST /api/worldcup` · `/votes` · `/undo` · `/report?id=` · `/course` | 여행지 월드컵 |
| AI 안내 | `POST /api/ai/trips/planned` · `/planned/stream` | 관광지 AI 안내 |
| 설정 | `GET /api/config` | 화면에서 쓰는 공개 설정 (카카오맵 키) |

## 테스트

```bash
./mvnw test     # MySQL 필요. 실제 API 키가 필요한 테스트는 자동으로 건너뜀
```

2026-12-04 결과: **151개 실행, 실패 0**, 7개 건너뜀(실제 LLM·공공데이터 키가 필요한 연결 테스트).
화면은 실행한 앱에서 회원·관리자로 각 기능을 직접 조작해 확인했고, 위 실행 화면이 그 결과입니다.

---

이전 단계(Spring AI PJT)의 산출물: [기능별 실행·검증 결과](docs/RESULTS.md), [고찰 보고서](docs/REPORT.md)

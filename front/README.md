# EnjoyTrip - Web Vue.js PJT (Front-End)

공공데이터로 지역 관광지를 찾아보고, 여행 계획을 짜고, 다녀온 곳을 나누는 여행 서비스입니다.
이번 단계에서는 **Front-End를 JSP에서 Vue 3(Vite) SPA로 전부 바꾸고**, **QnA 게시판**을 새로 만들었습니다.
Back-End(Spring Boot + MyBatis)는 화면을 그리지 않고 REST API만 제공하며, 인증은 세션 대신 **JWT**를 씁니다.

| 저장소 | 내용 |
| --- | --- |
| **[enjoytrip-front](https://lab.ssafy.com/s16/a10/02.mini-projects/12.vueproject/vueproject_yhs_kvv_frontend)** | Front-End: Vue 3 + Vite SPA |
| **[enjoytrip-back](https://lab.ssafy.com/s16/a10/02.mini-projects/12.vueproject/vueproject_yhs_kvv_backend)** | Back-End: Spring Boot REST API + MyBatis + MySQL |

이 저장소는 **Front-End**입니다. 실행하려면 백엔드(enjoytrip-back)가 함께 떠 있어야 합니다.

| 산출물 (명세서 1.5) | 위치 |
| --- | --- |
| 1) README.md | 이 문서 |
| 2) 개선된 요구사항 목록 | [docs/REQUIREMENTS.md](docs/REQUIREMENTS.md) |
| 3) 구현한 소스코드 | Vue 소스 [`src/`](src/) (백엔드 소스와 DB 스크립트는 enjoytrip-back 저장소) |
| 3) 실행 화면 캡처 | 아래 [실행 화면](#실행-화면) (원본: [`docs/images/`](docs/images/)) |

## 목차

1. [기술 스택](#기술-스택)
2. [구조](#구조)
3. [실행 방법](#실행-방법)
4. [실행 화면](#실행-화면)

## 기술 스택

| 구분 | 내용 |
| --- | --- |
| Front-End | Vue 3 (`<script setup>`), Vite, Vue Router, Pinia, axios, Bootstrap 5.3, pnpm |
| Front-End 라이브러리 | `jwt-decode` (토큰 만료·권한 확인), `nprogress` + `@vueuse/integrations` (요청 진행 표시줄) |
| 지도 | Kakao Map JavaScript API (장소 검색, 좌표 ↔ 주소, 마커 클러스터, 지도 위 카드 · 핀). 자동차 도로 동선은 백엔드가 카카오모빌리티 길찾기로 찾아 줌 |
| Back-End | 별도 저장소 enjoytrip-back (Spring Boot REST API) |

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
enjoytrip-front/                Vue 3 SPA (Vite)
├── src/
│   ├── api/                    REST 호출 (http.js: axios 인스턴스, 토큰 · 자동 재발급 · 진행 표시줄)
│   ├── stores/                 Pinia - auth(로그인 사용자 · 토큰), ui(로그인 창 · 알림)
│   ├── router/                 화면 주소와 권한(requiresAuth / requiresAdmin)
│   ├── views/                  화면 (attraction, plan, hotplace, doodle, board, member, charger, news, worldcup, admin)
│   ├── components/             화면 조각 (layout, auth, attraction, map, charger, worldcup, common ...)
│   ├── composables/            지도 위 정보 카드(관광지 · 충전소) 등 여러 화면이 쓰는 로직
│   └── utils/                  카카오맵, 도로 동선(routeLayer) · 주변 관광지 핀(nearbyLayer) · 낙서 모양(doodle),
│                               날씨 · 사진(EXIF) · 여행계획 임시 저장 등 도우미
└── vite.config.js              base /enjoytrip/, 개발 서버 → Spring 프록시, 빌드 결과는 dist/, BACKEND_URL 로 백엔드 주소 지정
```

## 실행 방법

필요한 것: Node.js 20.19 또는 22.12 이상(개발은 24), pnpm (개발은 12), 그리고 실행 중인 **백엔드(enjoytrip-back)**

1. 백엔드를 먼저 실행합니다. DB 준비와 설정은 enjoytrip-back 저장소의 README를 따릅니다. (기본 주소 http://localhost:8080/enjoytrip/api)
2. 프론트엔드를 실행합니다.

```bash
pnpm install
pnpm dev                                        # http://localhost:5173/enjoytrip/
BACKEND_URL=http://localhost:8081 pnpm dev      # 백엔드가 8080 이 아닐 때 (PowerShell: $env:BACKEND_URL="http://localhost:8081"; pnpm dev)
```

Vite 개발 서버가 `/enjoytrip/api`와 `/enjoytrip/hotplace/image` 요청을 백엔드로 넘깁니다(proxy). 브라우저 입장에서는 같은 출처라서 Refresh Token 쿠키가 그대로 오갑니다.

배포용 빌드:

```bash
pnpm build      # → dist/
pnpm preview    # 빌드 결과 확인 (http://localhost:4173/enjoytrip/, 같은 proxy 설정 사용)
```

`dist/`를 웹 서버(nginx 등)에 올릴 때는 `/enjoytrip/api`, `/enjoytrip/hotplace/image`를 백엔드로 넘기고, 그 밖의 `/enjoytrip/*` 주소는 `index.html`을 돌려주도록 설정합니다. (Vue Router history 모드)

예시 계정: 관리자 `admin` / `admin1234`, 회원 `ssafy` / `ssafy1234`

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

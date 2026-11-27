# EnjoyTrip - Spring AI 활용 프로젝트

기존 EnjoyTrip 프로젝트(관광지·회원·게시판·여행계획)에 Spring AI를 적용해 두 가지 AI 기능을 추가했습니다.

| 기능 | 한 줄 설명 | 구분 |
| --- | --- | --- |
| **여행지 월드컵** | 취향 12가지를 고르면 저장된 관광지 중 어울리는 16곳·32곳을 AI가 골라 대진을 만들고, 사용자의 선택 기록으로 취향 리포트와 일차별 여행 코스를 만들어 줌 | 심화 (확장 기능, 메인) |
| **관광지 AI 안내** | 관광지 상세에서 질문하면 관광지 정보와 현재 날씨를 **실제로 조회한 결과만으로** LLM이 방문 안내문을 작성 | 기본 F1201~F1205 + 심화 F1206 |

두 기능 모두 LLM이 사실을 지어내지 않도록, **조회·검증·순위 계산은 서버가 하고 LLM은 그 결과를 해석하는 역할**만 맡습니다.

## 화면 구성

### 메인 화면과 상단 메뉴

메인 첫 화면은 여행지 월드컵 일러스트를 대표 이미지로 쓰고, **여행지 월드컵 시작하기**를 누르면 시작 화면을 건너뛰고 첫 질문부터 시작합니다.
상단 메뉴는 **여행지 월드컵**(강조) · **여행지 찾기 ▾** · **나의 여행계획** · **커뮤니티 ▾**로 묶었고, 범주를 누르면 메뉴 아래로 항목과 설명이 펼쳐집니다.

| 메인 화면 | 상단 메뉴 (여행지 찾기를 펼친 모습) |
| --- | --- |
| ![메인: 월드컵 일러스트 첫 화면, 시작하기 버튼, 질문 미리보기 카드](docs/images/home.jpg) | ![상단 메뉴: 지역별 관광지·전기차 충전소·관광지 뉴스와 추천 카드](docs/images/nav-menu.png) |

### 1. 여행지 월드컵 (`/enjoytrip/worldcup`)

상단 메뉴의 **여행지 월드컵** 또는 메인 화면의 **여행지 월드컵 시작하기**로 들어갑니다.
리포트를 뺀 모든 단계는 **스크롤 없이 한 화면**에 보이고, 한 단계씩 넘어갑니다. (1366×768, 1400×900, 모바일 390×844에서 확인)

| ① 시작 | ② 취향 질문 (한 번에 하나씩) |
| --- | --- |
| ![시작 화면: 문구, 일러스트, 시작하기 버튼](docs/images/worldcup-1-intro.jpg) | ![취향 질문: 두 카드 중 하나를 고름, 이전 버튼과 진행 막대](docs/images/worldcup-2-quiz.png) |
| **③ 고른 취향 확인** | **④ 여행지 대결** |
| ![확인 화면: 고른 12가지, 바꾸기, 16강/32강·지역 선택](docs/images/worldcup-3-review.png) | ![대결 화면: 16강 1/8경기, 라운드 진행 표시, 이전 경기 버튼](docs/images/worldcup-4-match.jpg) |
| **④ 대진표 보기 (토글)** | **⑤ 취향 리포트** |
| ![대진표 패널: 라운드별 사진과 이름, 승자 강조, 미정 자리](docs/images/worldcup-5-bracket.png) | ![리포트: 우승지, 왜 내 취향과 맞을까, AI 취향 해석](docs/images/worldcup-6-report.jpg) |

| **⑥ 여행 코스** | **⑦ 저장 후 나의 여행계획** |
| --- | --- |
| ![여행 코스: "1박 2일 코스를 만들었어요" 완료 배너, 일차별 동선, 이동 거리·시간, 동선 미리보기](docs/images/worldcup-7-course.png) | ![나의 여행계획: 저장 목록 탭이 열리고 방금 저장한 코스를 강조](docs/images/worldcup-8-plan-saved.jpg) |

| 단계 | 화면 | 동작 |
| --- | --- | --- |
| ① 시작 | 문구와 일러스트, **시작하기** 버튼 | 진행 중인 대진이 있으면 **이어서 하기**도 표시. 메뉴로 들어오면 항상 이 화면부터 |
| ② 취향 질문 | 질문 하나와 큰 카드 두 장 (산/바다, 도보/자전거, 대중교통/자동차, 자연/도시, 체험/구경, 쇼핑/쉼, 실내/야외, 한적함/활기, 역사/현대문화, 사진/배움, 여유롭게/도전하기, 건축/정원) | 카드를 누르거나 키보드 ←/→로 고르면 다음 질문으로. **이전**으로 되돌아가기 |
| ③ 확인 | 고른 12가지와 16강/32강·지역 선택 | 항목을 누르면 그 질문만 다시 고르고 확인 화면으로 돌아옴. **이대로 시작하기** |
| ④ 대결 | 관광지 두 곳의 사진·유형·주소·취향 태그·소개 일부. 위쪽에 `16강 · 1 / 8경기`와 `16강 › 8강 › 4강 › 결승` | 카드나 ←/→로 선택, **이전 경기**로 마지막 선택 취소, **대진표 보기**로 사진이 들어간 대진표를 패널로 확인 |
| ⑤ 리포트 | 우승지, **왜 내 취향과 맞을까?**(소개 글에서 찾은 표현을 강조해서 보여 줌), AI 취향 해석, 여행 코스, 취향별 선택 횟수, 준우승·공동 3위, 추천 후보, 대진표(펼치기) | 리포트에서 바로 여행 코스 만들기로 이어짐 |
| ⑥ 여행 코스 | 기간(당일치기/1박 2일/2박 3일)과 이동 수단 선택 → 완료 배너, 일차별 동선, 동선 미리보기 | 로그인하면 출발일을 골라 **나의 여행계획**에 저장 |
| ⑦ 저장 후 | 저장 칸이 완료 상태로 바뀌고 **저장 목록에서 보기** 버튼 표시 | 누르면 나의 여행계획의 저장 목록 탭이 열리고, 방금 저장한 코스에 **방금 저장한 코스** 표시 |
| 지난 리포트 | 시작 화면의 **지난 리포트** | 이 브라우저에 최근 5개까지 보관하고 다시 열거나 삭제 |

- AI가 꺼져 있거나 응답이 형식에 맞지 않으면 취향 검색어 일치 순으로 후보를 고르고, 리포트도 선택 기록만으로 작성합니다. 어느 경우든 화면에 그 사실을 표시합니다.
- 진행 중인 대진은 서버 세션에 보관해, 새로고침하거나 다시 들어와도 **이어서 하기**로 계속할 수 있습니다.

### 2. 관광지 AI 안내 (`/enjoytrip/attraction` → 관광지 상세)

| 화면 요소 | 동작 |
| --- | --- |
| **AI 여행 안내** 영역의 질문 입력칸 | 궁금한 점을 입력(선택, 500자 이내)하고 **물어보기** 또는 Enter. 아래 추천 질문을 눌러도 바로 질문 |
| 안내문 | 3~4문장의 방문 안내. 조회가 끝나면 날씨 수치와 실행한 조회를 먼저 보여 주고, 답변은 생성되는 대로 이어서 표시(스트리밍) |
| 조회한 날씨 | `18°C`, `습도 75%`, `바람 1.3m/s`처럼 실제 조회한 수치를 따로 표시 |
| 실행한 조회 · 출처 | Planner가 실제로 실행한 단계(관광지 정보 조회 → 현재 날씨 조회)와 그 단계 기준의 출처 |

예를 들어 "지금 가면 춥나요?"는 관광지와 날씨를 모두 조회하고, "어떤 곳인가요?"는 날씨를 조회하지 않습니다. 질문을 비워 두면 관광지와 날씨로 기본 안내를 합니다.
투자·코딩처럼 관광지와 무관한 질문에는 조회 없이 "이 장소에 대해 궁금한 점을 물어봐 주세요" 안내만 보여 줍니다.

![관광지 상세의 AI 여행 안내: 질문, 안내문, 조회한 날씨, 실행한 조회, 출처](docs/images/ai-guide.jpg)

> 스크린샷은 2026-11-27에 실제 GMS 모델과 공공데이터·카카오 키로 앱(8080)을 실행해 찍었습니다.

## 제출물 구성

명세서 1.6의 산출물 항목과 이 저장소의 위치입니다.

| 산출물 | 내용 | 위치 |
| --- | --- | --- |
| 1) 구현 소스코드 | Spring Boot 기반 Spring AI 적용 소스코드 | `src/` |
| | Tool / Service / Dao 계층 분리 | `tool/`, `model/service/`, `model/dao/` ([프로젝트 구조](#프로젝트-구조-역할-단위-패키지)) |
| | 단일 및 다중 Tool 호출 구조 | `AttractionTool`, `WeatherTool`, `AiTripServiceImpl`, `planner/` |
| 2) 기능 구현 결과물 정리 문서 | 각 기능별 실행 및 검증 결과 | [docs/RESULTS.md](docs/RESULTS.md) |
| | (심화) 고찰 보고서: 단일/다중 Tool 비교, Spring AI 장점과 한계, 향후 확장 | [docs/REPORT.md](docs/REPORT.md) |
| 3) README.md | 프로젝트 개요, 실행 방법, 전체 기능 설명(기본/심화 구분) | 이 문서 |
| 4) 제출 파일 | `SpringAI_EnjoyTrip_서울_10_유현서_김보빈.zip` | 아래 안내 참고 |

### 제출 zip 만들기

파일 이름 형식 `SpringAI_[주제명]_지역_반_성명1_성명2.zip`에 맞춰 **`SpringAI_EnjoyTrip_서울_10_유현서_김보빈.zip`** 으로 제출합니다.

1. 위 산출물이 모두 들어 있는지 확인합니다. (`src/`, `db/`, `docs/`, `README.md`, `pom.xml`, `mvnw`, `mvnw.cmd`, `.mvn/`)
2. **API 키가 들어 있는 `src/main/resources/config.properties`는 넣지 않습니다.** 대신 `config.properties.example`이 들어 있는지 확인합니다.
3. 빌드 결과물(`target/`)과 IDE 설정(`.idea/`, `.settings/` 등)은 빼고 압축합니다.

```bash
# 저장소 루트에서 실행. 커밋된 파일만 담기므로 config.properties와 target/은 자동으로 빠집니다.
git archive --format=zip -o "../SpringAI_EnjoyTrip_서울_10_유현서_김보빈.zip" HEAD
```

## 기능 설명

### 기본 기능 (필수)

| 번호 | 요구사항 | 구현 내용 |
| --- | --- | --- |
| F1201 | Spring AI 활용 구조 설계 | Client / Tool / Resource / Prompt를 클래스·파일 단위로 분리 ([아래 표](#client--tool--resource--prompt-역할-분리-f1201)) |
| F1202 | Spring AI 연동 | `ChatClient` 추상화로 LLM 호출. 모델 제공자는 `spring.ai.model.chat` 설정으로 고르고, OpenAI 호환 주소만 바꾸면 SSAFY GMS로도 동작. AI를 꺼도(`none`) 기존 기능은 그대로 동작 |
| F1203 | 단일 Tool 호출 | `AttractionTool`(기존 DB·TourAPI), `WeatherTool`(기상청 외부 API). 각 Tool은 Service에 위임하며 `AttractionToolTest`, `WeatherToolTest`로 단독 검증 |
| F1204 | 다중 Tool 호출 | `getAttraction` 결과의 `lat`, `lng`를 `getCurrentWeather`의 입력값으로 사용하는 연쇄 호출 |
| F1205 | AI 응답 생성 | Tool 실행 결과만 근거로 응답. 서버가 Tool 호출을 가로채 검증 |

F1202 참고: 관광지 AI 안내는 `ChatClient`만 사용합니다. 여행지 월드컵은 응답 형식을 JSON Schema로 강제하려고 OpenAI 전용 옵션(`OpenAiChatOptions.responseFormat`)을 함께 씁니다. 이 차이는 [고찰 보고서 2.2](docs/REPORT.md#22-한계)에 한계로 정리했습니다.

F1205의 서버 측 검증 (`AiTripServiceImpl.TripTools`):

- 서버가 지정한 관광지 ID 외의 조회는 거부합니다.
- 관광지를 먼저 조회하지 않았거나, 조회된 좌표와 다른 좌표로 날씨를 조회하면 거부합니다.
- 같은 Tool의 중복 호출은 캐시된 결과를 반환하여 불필요한 외부 호출을 막습니다.
- 두 Tool 결과가 모두 확보되지 않으면 LLM 응답을 버리고 502를 반환합니다.
- 결과는 요청마다 새 객체에 보관하여 요청 간에 섞이지 않습니다.

### 심화 기능

| 번호 | 요구사항 | 구현 내용 |
| --- | --- | --- |
| F1206 | Planner 적용 | `planner` 패키지. 아래 설명 참고 |
| F1207 | 단일/다중 Tool 비교 | [고찰 보고서 1장](docs/REPORT.md#1-단일-tool-호출과-다중-tool-호출-비교-f1207) |
| F1208 | Spring AI 프로젝트 고찰 | [고찰 보고서 2장](docs/REPORT.md#2-spring-ai-적용의-장점과-한계-f1208) |
| F1209 | AI Server 분리 설계 | [고찰 보고서 3장](docs/REPORT.md#3-ai-server-분리-시-확장-구조-설계-f1209) |
| 확장 | 여행지 월드컵 | 생성형 AI로 기존 관광지 데이터의 사용 경험을 확장. 아래 설명 참고 |

F1206 Planner 구조:

- **계획 (`TripPlanner`)**: LLM에는 Tool을 주지 않고, 필요한 단계 목록만 구조화 출력(`entity(...)`)으로 받습니다.
- **검증**: 허용된 단계(`TripToolStep`)만 남기고, 관광지 조회는 항상 포함하며, 의존 순서(관광지 → 날씨)로 다시 정렬합니다. 계획을 해석하지 못하면 기본 계획으로 대체합니다.
- **실행 (`TripPlanExecutor`)**: 서버가 각 Tool을 한 번씩 직접 호출합니다. 관광지 ID와 좌표는 LLM을 거치지 않습니다.
- **불필요한 호출 방지**: 날씨와 무관한 질문에서는 기상청 API를 호출하지 않습니다. 질문이 비어 있으면 분석할 내용이 없으므로 계획용 LLM 호출도 생략하고 관광지 + 날씨로 기본 안내를 합니다.
- **관련 없는 질문 거르기**: Planner가 계획과 함께 질문이 이 관광지 방문과 관련 있는지(`relevant`)도 판단합니다. 투자·코딩처럼 명백히 무관하면 조회와 답변 생성 LLM 호출 없이 "이 장소에 대해 물어봐 주세요" 안내를 돌려줍니다. 근거가 없는데 관광지 설명으로 대신 채우는 것을 막기 위해서입니다.
- **응답 생성**: LLM은 조회 결과만 받아 답하며, 출처는 실제로 실행한 단계를 기준으로 서버가 붙입니다. 화면은 스트리밍 API를 써서 답변을 생성되는 대로 보여 줍니다.

여행지 월드컵 구조:

- **검색 (`WorldcupDao.searchCandidates`)**: 기존 `attraction` 테이블에서 지역 조건과 취향 검색어로 관광지를 최대 160곳 찾습니다. 모델에는 SQL을 맡기지 않습니다.
- **근거 추출 (`WorldcupPreferences`)**: 관광지 제목·소개에 실제로 등장한 표현만 취향 근거로 남깁니다. 화면의 "근거 보기"에 그 문장이 그대로 표시됩니다.
- **후보 선별 (`WorldcupAiService.select`)**: 검색 결과 상위 후보(대진 크기의 2배)를 컨텍스트로 주고, LLM은 그 안의 ID만 고릅니다. 검색 결과에 없는 ID와 중복 ID는 서버가 빼고, LLM이 절반 이상 골랐으면 모자란 자리를 검색 순위로 채웁니다.
- **대진 진행 (`WorldcupTournament`)**: 대진과 선택 기록은 서버 세션에 보관합니다. 다른 대진의 요청, 이미 끝난 경기, 화면에 없는 관광지 선택은 거부합니다.
- **리포트 (`WorldcupAiService.describe`)**: 순위와 취향별 횟수는 서버가 계산하고, LLM은 그 기록을 바탕으로 제목과 해석 문장만 씁니다. 결과가 형식이나 길이를 어기면 선택 기록만으로 작성합니다.
- **여행 코스 (`WorldcupCourseService`)**: 우승지를 기준으로 이동 범위(자동차 40km, 대중교통 20km) 안의 상위 여행지만 고르고, 모자라면 우승지 근처의 저장된 관광지로 채웁니다. 200m 안에 겹치는 곳은 같은 장소로 보고 뺍니다. 우승지에서 가까운 순서로 동선을 잇고 일차별로 고르게 나누며, LLM은 일차 제목과 한 줄 메모만 씁니다. 이동 시간은 직선거리로 어림한 값임을 화면에 밝힙니다.
- **되돌리기 (`WorldcupTournament.undo`)**: 마지막 경기 선택을 취소합니다. 라운드가 막 넘어간 경우에도 경기 기록으로 이전 라운드를 다시 만들고, 리포트를 만든 뒤에는 결과가 바뀌지 않도록 막습니다.
- Tool을 쓰지 않은 이유는 [고찰 보고서 1.5](docs/REPORT.md#15-tool-호출이-맞지-않는-경우-여행지-월드컵)에 정리했습니다.

## 기술 스택

| 구분 | 내용 |
| --- | --- |
| Language | Java 21 |
| Framework | Spring Boot 4.1, Spring AI 2.0.3, MyBatis |
| DB | MySQL |
| LLM | OpenAI 호환 API (기본 `gpt-4o-mini`, SSAFY GMS 사용 가능) |
| 외부 API | 한국관광공사 TourAPI, 기상청 단기예보(초단기실황) |
| 기타 | Jackson-databind, Lombok, JSP, jsoup |

## 프로젝트 구조 (역할 단위 패키지)

```
com.ssafy.enjoytrip
├── controller   AiTripRestController       관광지 AI 안내 요청 수신 (POST /api/ai/trips, /api/ai/trips/planned)
│                WorldcupRestController     월드컵 대진 진행과 리포트 요청 수신 (/api/worldcup)
├── model
│   ├── service  AiTripServiceImpl          LLM 주도 방식: LLM 호출 흐름 제어, Tool 실행 검증·결과 수집
│   │            AiTripPlannerServiceImpl   Planner 방식: 계획 → 서버 실행 → 응답 생성
│   │            WorldcupServiceImpl        월드컵 시작과 리포트 생성 흐름
│   │            WorldcupCandidateService   후보 검색과 AI 선별 결과 검증·보충
│   │            WorldcupAiService          월드컵 LLM 호출 (후보 선별, 취향 해석, 코스 일차 제목)
│   │            WorldcupTournament         세션별 대진 진행·되돌리기, 순위와 대진표 계산
│   │            WorldcupCourseService      월드컵 결과로 일차별 여행 코스 생성
│   │            AttractionService, WeatherService  Tool이 위임하는 실제 비즈니스 로직
│   ├── dao      AttractionDao, WeatherDao, WorldcupDao  MyBatis DAO (기존 attraction 테이블 활용)
│   └── dto      AiTrip*Dto, WorldcupDto
├── tool         AttractionTool, WeatherTool LLM이 호출 가능한 Tool (@Tool)
├── planner      TripPlanner, TripPlanExecutor, TripPlan, TripToolStep
│                                            Tool 호출 계획 수립과 서버 주도 실행 (F1206)
├── external     TourApiClient, WeatherApiClient  외부 API 연동
└── config       AiConfig                    ChatClient 등록
resources/prompts/trip-system.txt            관광지 AI 안내 - LLM 주도 방식 시스템 Prompt
resources/prompts/trip-planner.txt           관광지 AI 안내 - Planner 계획 수립 Prompt
resources/prompts/trip-answer.txt            관광지 AI 안내 - Planner 최종 응답 Prompt
resources/prompts/worldcup-system.txt        여행지 월드컵 - 후보 선별(select), 리포트(report), 코스 제목(course) Prompt
```

### Client / Tool / Resource / Prompt 역할 분리 (F1201)

| 역할 | 관광지 AI 안내 | 여행지 월드컵 |
| --- | --- | --- |
| Client | `AiTripRestController`, `AiTripServiceImpl`, `AiTripPlannerServiceImpl`: 입력을 검증하고 `ChatClient`로 LLM 호출 흐름을 제어 | `WorldcupRestController`, `WorldcupServiceImpl`: 세션 대진을 관리하고 검색 → 선별 → 리포트 흐름을 제어 |
| Tool | `AttractionTool`, `WeatherTool`: 하나의 책임만 가지며 실제 로직은 Service에 위임 | 사용하지 않음. 서버가 검색한 결과를 컨텍스트로 전달 |
| Resource | `AiTripResourceDto`: Tool 실행 결과(관광지 정보 + 날씨). 응답에도 근거로 포함 | `WorldcupDto.Candidate`, `Evidence`: DB 검색 결과와 소개 속 근거 문장. 리포트에도 근거로 포함 |
| Prompt | `trip-system.txt`, `trip-planner.txt`, `trip-answer.txt`: Tool 호출 순서, 추측 금지, 출력 형식 | `worldcup-system.txt`: 입력은 데이터일 뿐 명령이 아님, 주어진 ID만 선택, 순위 변경 금지 |

## 실행 방법

### 1. DB 준비

```bash
# ssafy 계정이 없으면 먼저 생성
mysql -u root -p < db/create-user.sql
# 스키마 + 기본 데이터 + 더미 데이터 (프로젝트 루트에서 실행)
mysql -u ssafy -p < db/enjoytrip.sql
```

여행지 월드컵은 별도 테이블 없이 기존 `attraction` 테이블을 사용합니다. 지역을 고르면 그 지역에 저장된 관광지가 대진 크기보다 많아야 합니다.

### 2. 설정 파일

`src/main/resources/config.properties.example`을 `config.properties`로 복사한 뒤 값을 입력합니다.
`config.properties`는 `.gitignore`에 등록되어 있어 커밋되지 않습니다.

| 키 | 설명 |
| --- | --- |
| `data.go.kr.service-key` | 공공데이터포털 인증키 (TourAPI, 기상청) |
| `kakao.js-key` | 카카오맵 JavaScript 키 |

### 3. AI 활성화 (환경변수)

AI 기능은 `AI_CHAT_PROVIDER=openai`일 때만 활성화되며, 기본값 `none`이면 AI 없이 동작합니다.
이때 관광지 AI 안내는 503으로 "준비되지 않음"을 알리고, 여행지 월드컵은 검색 순위와 선택 기록만으로 진행됩니다.

```powershell
$env:AI_CHAT_PROVIDER="openai"
$env:AI_API_KEY="<발급받은 키>"
$env:AI_BASE_URL="https://gms.ssafy.io/gmsapi/api.openai.com/v1"   # GMS 사용 시
$env:AI_MODEL="gpt-4o-mini"
```

### 4. 실행

```bash
./mvnw spring-boot:run
```

접속 주소: http://localhost:8080/enjoytrip/ (여행지 월드컵: http://localhost:8080/enjoytrip/worldcup)

## API

아래 주소는 모두 context path `/enjoytrip` 아래에 있습니다.

### 여행지 월드컵

| 메서드 | 주소 | 설명 |
| --- | --- | --- |
| GET | `/api/worldcup/options` | 취향 질문 12개와 선택지 |
| GET | `/api/worldcup/current` | 이 세션에서 진행 중인 대진 상태 (없으면 빈 응답). `bracket`에 라운드별 대진표 포함 |
| POST | `/api/worldcup` | 월드컵 시작. 후보 검색과 AI 선별 후 첫 경기 반환 |
| POST | `/api/worldcup/votes` | 한 경기의 승자 선택. 다음 경기 또는 우승지 반환 |
| POST | `/api/worldcup/undo` | `{ "id": "<월드컵 ID>" }` 마지막 경기 선택을 취소하고 그 경기 상태 반환 |
| POST | `/api/worldcup/report?id={월드컵 ID}` | 결승 후 취향 리포트 생성. 같은 월드컵은 한 번만 생성하고 이후 같은 결과 반환 |
| POST | `/api/worldcup/course` | `{ "contentIds": [우선순위 순서], "days": 1~3, "transport": "car" \| "public" }` 일차별 여행 코스. 관광지 정보는 DB에서 다시 확인 |

시작 요청

```json
{
  "preferences": { "landscape": "sea", "movement": "walking", "transport": "public", "setting": "nature",
                   "activity": "sightseeing", "pace": "rest", "environment": "outdoor", "atmosphere": "quiet",
                   "culture": "heritage", "focus": "photo", "effort": "gentle", "interest": "garden" },
  "sidoCode": "",
  "size": 16
}
```

경기 선택 요청

```json
{ "id": "<월드컵 ID>", "matchIndex": 0, "winnerId": "126081" }
```

| 상태 | 의미 |
| --- | --- |
| 400 | 취향 12개 중 누락·잘못된 값, 16·32 외의 대진 크기, 없는 지역, 화면에 없는 관광지 선택 |
| 404 | 현재 세션의 월드컵이 아닌 ID로 리포트 요청 |
| 409 | 다른 월드컵이 시작되었거나 이미 선택한 경기, 되돌릴 경기가 없거나 리포트를 이미 만듦 |
| 410 | 세션이 만료되어 진행 중인 월드컵이 없음 |
| 422 | 선택한 지역에 저장된 관광지가 대진 크기보다 적음 |

### 관광지 AI 안내

두 API 모두 같은 요청 형식을 사용합니다. `question`은 선택 항목이며 500자까지 입력할 수 있습니다.

#### `POST /api/ai/trips/planned` (Planner 방식, 화면에서 사용)

요청

```json
{ "contentId": "126081", "question": "어떤 곳인가요?" }
```

응답 (날씨가 필요 없는 질문이라 날씨를 조회하지 않은 경우)

```json
{
  "answer": "해운대해수욕장은 ...\n\n출처: 한국관광공사 TourAPI",
  "plan": {
    "steps": [ { "name": "ATTRACTION", "tool": "getAttraction", "label": "관광지 정보 조회" } ],
    "reason": "관광지 소개만 물어 날씨 조회는 필요하지 않습니다.",
    "fallback": false
  },
  "resource": {
    "attraction": { "contentId": "126081", "title": "해운대해수욕장", "addr": "...", "lat": 35.16, "lng": 129.16, "overview": "..." },
    "weather": null
  }
}
```

`fallback`이 `true`이면 LLM의 계획을 해석하지 못해 서버 기본 계획(관광지 + 날씨)으로 실행한 것입니다.

#### `POST /api/ai/trips/planned/stream` (Planner 방식 스트리밍, 화면에서 사용)

요청은 위와 같고, 응답은 Server-Sent Events(`text/event-stream`)입니다.

| 이벤트 | 시점 | 데이터 |
| --- | --- | --- |
| `plan` | 계획과 조회가 끝난 직후 | `{ "answer": null, "plan": {...}, "resource": {...} }` |
| `delta` | 답변 조각이 생성될 때마다 | `{ "text": "해운대해수욕장은 " }` |
| `done` | 답변이 끝났을 때 | 위 `/planned` 응답과 같은 최종 결과 (모델이 쓴 출처 문장은 지우고 서버가 출처를 붙임) |
| `error` | 실패했을 때 | `{ "status": 400, "message": "..." }` |

#### `POST /api/ai/trips` (LLM 주도 방식)

요청

```json
{ "contentId": "126081", "question": "조회된 날씨를 고려해 방문 시 참고점을 알려주세요." }
```

응답

```json
{
  "answer": "해운대해수욕장은 ... 출처: 한국관광공사 TourAPI · 기상청",
  "resource": {
    "attraction": { "contentId": "126081", "title": "해운대해수욕장", "addr": "...", "lat": 35.16, "lng": 129.16, "overview": "..." },
    "weather": { "temp": 12.7, "humidity": 89.0, "wind": 1.0, "pty": 0, "sky": 1 }
  }
}
```

| 상태 | 의미 |
| --- | --- |
| 400 | 관광지 ID 형식 오류, 질문 500자 초과, 지정되지 않은 관광지/좌표로 Tool 호출 |
| 404 | 관광지 상세 정보를 찾을 수 없음 |
| 502 | Tool 결과 누락, 외부 API 또는 LLM 응답 실패 |
| 503 | AI 비활성화 상태 (`AI_CHAT_PROVIDER=none`) |

## 테스트

```bash
# 전체 테스트 (LLM 키 불필요, MySQL 필요). 실제 모델 연결 테스트는 자동으로 건너뜀
./mvnw test

# 실제 LLM·Tool 연결 확인 (AI 환경변수 + 공공데이터 키 필요)
./mvnw test -Dtest=AiLiveConnectionTest -Dai.live=true

# 실제 LLM으로 Planner 확인 (AI 환경변수만 필요, 관광지·날씨는 고정 데이터 사용)
./mvnw test -Dtest=PlannerLiveConnectionTest -Dai.live=true

# 실제 LLM으로 32강 후보 선별과 리포트 확인 (AI 환경변수 필요)
./mvnw test -Dtest=WorldcupAiLiveTest -Dworldcup.live=true
```

기능별로 어떤 테스트를 돌렸고 결과가 어땠는지는 [docs/RESULTS.md](docs/RESULTS.md)에 정리했습니다.

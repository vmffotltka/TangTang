# EnjoyTrip - Spring AI 활용 프로젝트

기존 EnjoyTrip(관광지·회원·게시판·여행계획) 프로젝트에 **Spring AI 기반 Tool 호출 구조**를 적용해,
사용자가 선택한 관광지의 정보와 현재 날씨를 **실제 조회한 결과만으로** LLM이 방문 안내문을 생성하도록 구현했습니다.

## 서비스 시나리오

1. 사용자가 지도에서 관광지 상세 모달을 열고, 궁금한 점을 입력한 뒤 **AI 안내** 버튼을 누릅니다.
2. **Planner**가 질문을 분석해 필요한 조회 단계를 정합니다. 날씨와 관련된 질문이면 관광지와 날씨를, 소개만 묻는 질문이면 관광지만 조회합니다.
3. 서버가 계획대로 `getAttraction`(관광지 조회) → `getCurrentWeather`(날씨 조회)를 직접 실행합니다. 관광지의 위도·경도가 날씨 조회의 입력값으로 전달됩니다. (다중 Tool 연쇄 호출)
4. LLM은 실행 결과만을 근거로 3~5문장의 방문 안내문을 생성합니다.
5. 응답에는 안내문(`answer`), 실제로 실행한 계획(`plan`), 근거로 사용한 조회 결과(`resource`)가 함께 반환됩니다.

같은 기능을 **LLM이 Tool을 직접 호출하는 방식**(`/api/ai/trips`)으로도 구현해 두어, 두 구조를 비교할 수 있습니다.

### 두 가지 실행 방식

```
[LLM 주도]  Client → LLM ⇄ Tool 호출(서버가 가로채 검증) ⇄ LLM ⇄ Tool 호출 → LLM → 응답
[Planner]   Client → LLM(계획 JSON) → 서버가 검증 후 Tool 실행 → LLM(조회 결과로 응답 생성) → 응답
```

## 기술 스택

| 구분 | 내용 |
| --- | --- |
| Language | Java 21 |
| Framework | Spring Boot 4.1, Spring AI 2.0.3, MyBatis |
| DB | MySQL |
| LLM | OpenAI 호환 API (기본 `gpt-4o-mini`, SSAFY GMS 사용 가능) |
| 외부 API | 한국관광공사 TourAPI, 기상청 단기예보(초단기실황) |
| 기타 | Jackson-databind, Lombok, JSP |

## 프로젝트 구조 (역할 단위 패키지)

```
com.ssafy.enjoytrip
├── controller   AiTripRestController       사용자 요청 수신 (POST /api/ai/trips)
├── model
│   ├── service  AiTripServiceImpl          LLM 호출 흐름 제어, Tool 실행 검증·결과 수집
│   │            AttractionService, WeatherService  Tool이 위임하는 실제 비즈니스 로직
│   ├── dao      AttractionDao, WeatherDao   기존 프로젝트 DAO (MyBatis)
│   └── dto      AiTripRequestDto / AiTripResponseDto / AiTripResourceDto
├── tool         AttractionTool, WeatherTool LLM이 호출 가능한 Tool (@Tool)
├── planner      TripPlanner, TripPlanExecutor, TripPlan, TripToolStep
│                                            Tool 호출 계획 수립과 서버 주도 실행 (F1206)
├── external     TourApiClient, WeatherApiClient  외부 API 연동
└── config       AiConfig                    ChatClient 등록
resources/prompts/trip-system.txt            LLM 주도 방식 시스템 Prompt
resources/prompts/trip-planner.txt           Planner 계획 수립 Prompt
resources/prompts/trip-answer.txt            Planner 방식 최종 응답 Prompt
```

### Client / Tool / Resource / Prompt 역할 분리 (F1201)

| 역할 | 구현 | 설명 |
| --- | --- | --- |
| Client | `AiTripRestController`, `AiTripServiceImpl` | 요청을 받아 입력을 검증하고, `ChatClient`로 LLM 호출 흐름을 제어 |
| Tool | `AttractionTool`, `WeatherTool` | 하나의 책임만 가지며, 실제 로직은 Service 계층에 위임 |
| Resource | `AiTripResourceDto` | Tool 실행 결과(관광지 정보 + 날씨). 응답에도 근거로 포함 |
| Prompt | `prompts/trip-system.txt` | Tool 호출 순서, 추측 금지, 출력 형식 등 LLM 맥락 관리 |

## 실행 방법

### 1. DB 준비

```bash
# ssafy 계정이 없으면 먼저 생성
mysql -u root -p < db/create-user.sql
# 스키마 + 기본 데이터 + 더미 데이터 (프로젝트 루트에서 실행)
mysql -u ssafy -p < db/enjoytrip.sql
```

### 2. 설정 파일

`src/main/resources/config.properties.example`을 `config.properties`로 복사한 뒤 값을 입력합니다.
`config.properties`는 `.gitignore`에 등록되어 있어 커밋되지 않습니다.

| 키 | 설명 |
| --- | --- |
| `data.go.kr.service-key` | 공공데이터포털 인증키 (TourAPI, 기상청) |
| `kakao.js-key` | 카카오맵 JavaScript 키 |

### 3. AI 활성화 (환경변수)

AI 기능은 `AI_CHAT_PROVIDER=openai`일 때만 활성화되며, 기본값 `none`이면 기존 기능만 동작합니다.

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

접속 주소: http://localhost:8080/enjoytrip/

## API

두 API 모두 같은 요청 형식을 사용합니다. `question`은 선택 항목이며 500자까지 입력할 수 있습니다.

### `POST /enjoytrip/api/ai/trips/planned` (Planner 방식, 화면에서 사용)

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

### `POST /enjoytrip/api/ai/trips` (LLM 주도 방식)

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
| 502 | Tool 결과 누락, 외부 API 또는 LLM 응답 실패 |
| 503 | AI 비활성화 상태 (`AI_CHAT_PROVIDER=none`) |

## 기능 설명

### 기본 기능 (필수)

| 번호 | 요구사항 | 구현 내용 |
| --- | --- | --- |
| F1201 | Spring AI 활용 구조 설계 | Client / Tool / Resource / Prompt를 클래스·파일 단위로 분리 (위 표 참고) |
| F1202 | Spring AI 연동 | `ChatClient` 추상화로 LLM 호출. 벤더는 `spring.ai.model.chat` 설정으로 선택하여 코드가 특정 벤더에 종속되지 않음 |
| F1203 | 단일 Tool 호출 | `AttractionTool`(기존 DB·TourAPI), `WeatherTool`(기상청 외부 API). 각 Tool은 Service에 위임하며 `AttractionToolTest`, `WeatherToolTest`로 단독 검증 |
| F1204 | 다중 Tool 호출 | `getAttraction` 결과의 `lat`, `lng`를 `getCurrentWeather`의 입력값으로 사용하는 연쇄 호출 |
| F1205 | AI 응답 생성 | Tool 실행 결과만 근거로 응답. 서버가 Tool 호출을 가로채 검증함 |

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

F1206 Planner 구조:

- **계획 (`TripPlanner`)**: LLM에는 Tool을 주지 않고, 필요한 단계 목록만 구조화 출력(`entity(...)`)으로 받습니다.
- **검증**: 허용된 단계(`TripToolStep`)만 남기고, 관광지 조회는 항상 포함하며, 의존 순서(관광지 → 날씨)로 다시 정렬합니다. 계획을 해석하지 못하면 기본 계획으로 대체합니다.
- **실행 (`TripPlanExecutor`)**: 서버가 각 Tool을 한 번씩 직접 호출합니다. 관광지 ID와 좌표는 LLM을 거치지 않습니다.
- **불필요한 호출 방지**: 날씨와 무관한 질문에서는 기상청 API를 호출하지 않습니다.
- **응답 생성**: LLM은 조회 결과만 받아 답하며, 출처는 실제로 실행한 단계를 기준으로 서버가 붙입니다.

## 테스트

```bash
# AI 관련 단위 테스트 (LLM 키 불필요, MySQL 필요)
./mvnw test -Dtest="TripPlannerTest,TripPlanExecutorTest,AiTripPlannerServiceTest,AiTripServiceTest,AiConfigTest,AttractionToolTest,WeatherToolTest,AiTripRestControllerTest"

# 실제 LLM·Tool 연결 확인 (AI 환경변수 설정 후, 공공데이터 키도 필요)
./mvnw test -Dtest=AiLiveConnectionTest -Dai.live=true

# 실제 LLM으로 Planner 확인 (AI 환경변수만 필요, 관광지·날씨는 고정 데이터 사용)
./mvnw test -Dtest=PlannerLiveConnectionTest -Dai.live=true
```

# Spring AI 활용 프로젝트 고찰 보고서

> 대상 요구사항: F1207 (단일/다중 Tool 비교), F1208 (Spring AI 장점과 한계), F1209 (AI Server 분리 설계)

이 프로젝트에는 같은 기능(관광지 방문 안내)을 두 가지 구조로 구현해 두었습니다.

| 구분 | API | 핵심 클래스 |
| --- | --- | --- |
| LLM 주도 방식 | `POST /api/ai/trips` | `AiTripServiceImpl` |
| Planner 방식 (서버 주도) | `POST /api/ai/trips/planned` | `TripPlanner`, `TripPlanExecutor`, `AiTripPlannerServiceImpl` |

아래 분석은 두 구현을 직접 비교한 결과입니다.

---

## 1. 단일 Tool 호출과 다중 Tool 호출 비교 (F1207)

### 1.1 단일 Tool 호출

`AttractionTool.getAttraction` 또는 `WeatherTool.getCurrentWeather`를 하나만 호출하는 구조입니다.

```
사용자 → Client → LLM ─(Tool 호출)→ Tool → Service → DAO / 외부 API
                   └──(결과)────────────────────────────────┘ → 최종 응답
```

- 입력값을 사용자 요청에서 바로 얻을 수 있어 흐름이 단순합니다.
- Tool 하나의 책임이 명확해서 단독으로 테스트하기 쉽습니다. (`AttractionToolTest`, `WeatherToolTest`)
- 다만 "이 관광지에 지금 가도 될까?"처럼 **두 종류의 정보가 필요한 질문**에는 답할 수 없습니다.
  날씨 Tool만 있으면 좌표를 모르고, 관광지 Tool만 있으면 날씨를 모릅니다.

### 1.2 다중 Tool 연쇄 호출

관광지 조회 결과의 `lat`, `lng`를 날씨 조회의 입력값으로 넘기는 구조입니다.

```
getAttraction(contentId) ──lat, lng──▶ getCurrentWeather(lat, lng) ──▶ 두 결과로 최종 응답
```

- 앞 Tool의 출력이 다음 Tool의 입력이 되므로 **순서가 반드시 지켜져야** 합니다.
- 연쇄 과정에서 값이 바뀌면(예: LLM이 좌표를 반올림하거나 추측) 엉뚱한 지역의 날씨로 답하게 됩니다.
- 따라서 단일 호출보다 **검증 지점이 늘어납니다.** 이 프로젝트에서는 두 방식 모두 서버가 순서와 입력값을 보장합니다.

### 1.3 다중 Tool을 누가 제어하는가: LLM 주도 vs Planner

| 비교 항목 | LLM 주도 (`/api/ai/trips`) | Planner (`/api/ai/trips/planned`) |
| --- | --- | --- |
| Tool 호출 결정 | LLM이 Tool 정의를 보고 직접 호출 | LLM은 단계 목록(JSON)만 제안하고 서버가 실행 |
| 순서 보장 | Prompt로 지시하고, 서버가 호출을 가로채 위반 시 거부 | `TripToolStep` 선언 순서로 서버가 정렬해 실행 |
| 좌표 전달 | LLM이 결과를 읽어 인자로 다시 전달. 서버가 값 일치 여부를 검사 | 서버가 결과 객체에서 바로 꺼내 전달. 변조될 여지가 없음 |
| 불필요한 호출 | 질문과 관계없이 항상 두 Tool을 모두 호출 | 날씨와 무관한 질문이면 날씨 조회를 생략 |
| LLM 왕복 횟수 | 최소 3회 (관광지 호출 → 날씨 호출 → 최종 응답. 좌표 의존성 때문에 병렬 호출 불가) | 항상 2회 (계획 → 최종 응답) |
| 매 요청 전송량 | 왕복마다 Tool 정의(설명, 파라미터 스키마)와 누적 대화를 다시 전송 | 계획 단계에 단계 목록만, 응답 단계에 조회 결과만 전송 |
| 실패 처리 | Tool 오류가 `ToolExecutionException`으로 감싸져 원인을 꺼내야 함 | 일반 메서드 호출이라 `ServiceException`을 그대로 전달 |
| LLM 오작동 시 | 다른 관광지 ID나 좌표로 호출하면 400. 결과가 빠지면 502 | 계획을 해석하지 못하면 기본 계획(관광지 + 날씨)으로 대체 |
| 유연성 | 새 Tool을 등록하면 LLM이 알아서 조합할 여지가 큼 | 새 단계를 enum과 Executor에 명시적으로 추가해야 함 |
| 테스트 | ChatClient의 fluent API를 mock하고 Tool 호출을 흉내 내야 함 | 계획 정규화와 실행을 LLM 없이 각각 테스트 가능 |

### 1.4 분석

- **결과의 신뢰성**은 Planner 방식이 높습니다. 관광지 ID와 좌표가 LLM을 거치지 않으므로, LLM은 "무엇을 조회할지"만 정하고 "어떤 값으로 조회할지"에는 관여하지 못합니다.
  LLM 주도 방식은 같은 수준을 보장하려고 `TripTools`에서 모든 호출을 가로채 ID, 좌표, 순서, 중복을 일일이 검사합니다.
  즉 LLM 주도 방식도 안전하지만, **검증 코드가 Tool 호출 루프 바깥에서 사후에 동작**한다는 차이가 있습니다.
- **비용과 지연 시간**도 Planner 방식이 유리합니다. LLM 왕복이 3회 이상에서 2회로 줄고, 날씨가 필요 없는 질문에서는 기상청 API 호출도 사라집니다.
- **유연성**은 LLM 주도 방식이 유리합니다. Tool이 많아지고 조합이 다양해지면, 모든 순서를 서버 코드로 정의하기 어렵습니다.
- **결론**: 이 프로젝트처럼 Tool 수가 적고 의존 관계가 고정된 시나리오는 Planner 방식이 적합합니다.
  Tool이 많고 질문 유형이 열려 있다면 LLM 주도 방식에 서버 검증을 결합하는 것이 현실적입니다.
  화면의 AI 안내 버튼은 Planner 방식을 사용합니다.

---

## 2. Spring AI 적용의 장점과 한계 (F1208)

### 2.1 장점

1. **벤더 독립적인 호출 구조**
   서비스 코드는 `ChatClient`만 사용합니다. 모델 제공자는 `spring.ai.model.chat` 설정으로 고르고, OpenAI 호환 주소(`base-url`)만 바꾸면 SSAFY GMS로도 동작합니다.
   AI를 끈 상태(`none`)에서도 기존 기능은 그대로 실행됩니다. (`AiConfig`의 `@ConditionalOnProperty`)
2. **기존 Service를 그대로 Tool로 노출**
   `@Tool`, `@ToolParam` 어노테이션만 붙이면 메서드 시그니처에서 JSON 스키마가 자동으로 만들어집니다.
   Tool 클래스는 기존 `AttractionService`, `WeatherService`에 위임만 하므로 비즈니스 로직이 중복되지 않습니다.
3. **구조화 출력**
   Planner는 `call().entity(Draft.class)` 한 줄로 LLM 응답을 Java record로 받습니다. 형식 지시문 생성과 JSON 파싱을 프레임워크가 맡습니다.
4. **확장 지점이 인터페이스로 열려 있음**
   `ToolCallback`을 감싸 Tool 실행을 가로채는 검증(`AiTripServiceImpl.TripTools`)을 프레임워크 수정 없이 구현했습니다.
5. **테스트 용이성**
   `ChatModel` 인터페이스만 구현한 가짜 모델(`StubChatModel`)을 실제 `ChatClient`에 연결하면, API 키 없이도 프롬프트 구성과 구조화 출력 변환까지 검증할 수 있습니다.

### 2.2 한계

1. **Tool 호출 루프가 프레임워크 내부에 있음**
   LLM 주도 방식에서는 Tool 호출 순서, 횟수, 인자를 직접 제어할 수 없습니다. 모든 호출을 가로채는 래퍼를 별도로 만들어야 했고, 이 한계가 Planner 구조를 도입한 이유입니다.
2. **"벤더 독립"은 API 수준까지만**
   코드는 바뀌지 않아도 Tool 호출 지원 여부, 구조화 출력의 정확도, 한국어 품질은 모델마다 다릅니다. 모델을 바꾸면 프롬프트와 검증 로직을 다시 확인해야 합니다.
3. **구조화 출력도 결국 모델의 협조에 의존**
   모델이 형식을 어기면 변환이 실패합니다. 그래서 Planner에는 기본 계획으로 대체하는 경로가 필요했습니다.
4. **빠른 버전 변화**
   Spring AI 1.x와 2.x 사이에 설정 키와 동작이 바뀌었습니다. 예를 들어 2.0의 OpenAI 연동은 `base-url`에 `/v1`까지 포함해야 합니다. 자료를 찾을 때 버전을 확인해야 합니다.
5. **비결정성과 비용**
   같은 입력에도 응답이 달라질 수 있어 단위 테스트는 가짜 모델로, 실제 연결은 별도 테스트(`AiLiveConnectionTest`, `-Dai.live=true`)로 나누었습니다.
   LLM 왕복마다 지연 시간과 토큰 비용이 쌓이는 점도 구조를 설계할 때 고려해야 합니다.

---

## 3. AI Server 분리 시 확장 구조 설계 (F1209)

### 3.1 현재 구조

웹 화면, 도메인 API, AI 기능이 하나의 Spring Boot 애플리케이션에 들어 있습니다.

```mermaid
flowchart LR
  B[브라우저] --> W[EnjoyTrip 서버]
  subgraph W[EnjoyTrip 서버 - 단일 애플리케이션]
    C[AiTripRestController] --> P[Planner / AiTripService]
    P --> T[AttractionTool / WeatherTool]
    T --> S[Service] --> D[(MySQL)]
    S --> X[TourAPI / 기상청]
  end
  P --> L[LLM API]
```

문제점

- LLM 응답 대기(수 초)가 웹 요청 스레드를 점유해, AI 사용량이 늘면 일반 기능까지 느려질 수 있습니다.
- AI 기능만 따로 확장하거나 배포할 수 없습니다.
- 프롬프트를 수정하거나 모델을 교체할 때도 전체 애플리케이션을 다시 배포해야 합니다.

### 3.2 분리 설계: MCP 기반 AI Server

```mermaid
flowchart LR
  B[브라우저] --> W[EnjoyTrip 서버]
  W -- REST --> A[AI Server]
  A -- MCP Client --> M[EnjoyTrip MCP Server]
  A --> L[LLM API]
  M --> S[Service / DAO]
  S --> D[(MySQL)]
  S --> X[TourAPI / 기상청]
```

| 구성 요소 | 역할 | 현재 코드에서 옮길 것 |
| --- | --- | --- |
| EnjoyTrip 서버 | 화면, 회원, 게시판 등 기존 기능. AI 요청은 AI Server로 전달 | `AiTripRestController` (프록시로 변경) |
| AI Server | Planner, 프롬프트, LLM 호출, 최종 응답 생성 | `planner` 패키지, `prompts/`, `AiTripPlannerServiceImpl` |
| EnjoyTrip MCP Server | 도메인 기능을 MCP Tool로 노출 | `tool` 패키지 (`@Tool` 메서드를 그대로 재사용) |

MCP(Model Context Protocol)를 선택한 이유

- `tool` 패키지의 `@Tool` 메서드는 Spring AI MCP Server starter를 쓰면 **Tool 클래스를 수정하지 않고**, `MethodToolCallbackProvider` 빈만 등록해 MCP Tool로 노출할 수 있습니다.
- AI Server는 MCP Client로 Tool 목록을 받아 오므로, 도메인 서버에 Tool이 추가되어도 AI Server의 코드를 고칠 필요가 없습니다.
- 다른 AI 클라이언트(다른 팀의 에이전트, IDE 등)도 같은 Tool을 표준 방식으로 재사용할 수 있습니다.

### 3.3 분리할 때 고려할 점

| 항목 | 설계 |
| --- | --- |
| 서버 주도 실행 유지 | AI Server의 Planner가 MCP Tool을 직접 호출하고, LLM에는 계획과 최종 응답 생성만 맡깁니다. 지금의 Planner 구조를 그대로 옮길 수 있습니다. |
| 인증 | 서버 간 호출에는 서비스 토큰을 사용합니다. 사용자 정보가 필요한 Tool은 EnjoyTrip 서버가 검증한 사용자 ID만 전달합니다. |
| 장애 격리 | AI Server에 타임아웃과 재시도 횟수 제한을 둡니다. AI Server가 다운되어도 EnjoyTrip 서버는 "AI 안내를 이용할 수 없음"만 표시하고 나머지 기능은 유지합니다. (지금도 AI 비활성 시 503으로 같은 동작) |
| 응답 지연 | 긴 응답은 SSE 스트리밍(`ChatClient.stream()`)으로 전달해 체감 대기 시간을 줄입니다. |
| 캐시 | 관광지 정보는 변경이 드물어 MCP Server 쪽에서 캐시하고, 날씨는 관측 주기(1시간) 단위로 캐시합니다. |
| 비용 관리 | AI Server에서 사용자별 요청 횟수를 제한하고, 토큰 사용량을 Micrometer 지표로 수집합니다. |
| 프롬프트 관리 | 프롬프트를 AI Server의 설정이나 DB로 분리해, 재배포 없이 버전을 바꾸고 이전 버전으로 되돌릴 수 있게 합니다. |
| 독립 확장 | AI Server만 인스턴스를 늘리거나, 모델별로 서버를 나누어 운영할 수 있습니다. |

### 3.4 단계적 전환 순서

1. `tool` 패키지를 MCP Server로 노출하고, 현재 서버 안에서 MCP Client로 호출하도록 바꿔 동작을 확인합니다.
2. `planner`, `prompts`, `AiTripPlannerServiceImpl`을 별도 AI Server 프로젝트로 옮깁니다.
3. `AiTripRestController`를 AI Server를 호출하는 프록시로 바꾸고, 타임아웃과 장애 시 응답을 설정합니다.
4. 스트리밍, 캐시, 사용량 제한을 차례로 추가합니다.

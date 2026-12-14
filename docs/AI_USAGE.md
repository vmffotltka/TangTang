# 외부 API 및 생성형 AI 활용 정리

> 명세서 1.6 산출물 "외부 API 및 생성형 AI 활용 내용 정리 문서".
> 탕탕은 일상 속 사소한 분쟁을 AI 변호사가 변론하고, AI 판사와 사용자 배심원이 각각 판결하는 서비스입니다. 생성형 AI 는 이 재판의 대부분 단계에 들어가고, 외부 API 는 오늘의 사건 수집, 판사의 사실 확인, 판결 · 변론의 법령 근거(RAG)에 씁니다.

## 1. 한눈에 보기

| 구분 | 무엇을 | 어디에 | 명세서 요구사항 |
|---|---|---|---|
| 생성형 AI | AI 변호사 상담 (실시간 스트리밍) | 상담실 S05 | **F1310** AI API 호출 · 응답 |
| 생성형 AI | 상담 내용 → 진술서 초안 (사실 · 주장 · 증거) | 진술서 S06 | F1314 도메인 데이터 분석 |
| 생성형 AI | AI 변호사 3라운드 변론, AI 국선변호인 | 법정 S07, 배치 | F1314 |
| 생성형 AI | AI 판사: 쟁점 추출 → 판례 · 통계 근거 → 판결문 | 선고 S08, 배치 | **F1314** 저장된 도메인 데이터를 AI 입력으로 분석 |
| 생성형 AI | 뉴스 기사 → "생활 논쟁" 후보 변환, 주간 판례집 요지 · 총평 | Spring Batch | F1314 |
| 생성형 AI · 임베딩 | 법령 조문 → "일상 상황" 설명 + 임베딩, 하이브리드 검색으로 판사 · 변호사에게 조문 제공 (RAG) | legalCorpusJob, 판사 · 변호사 Tool `searchLaws`, 선고 S08 · 상담 S05 · 판례 S09 | F1314 · [RAG](RAG.md) |
| 외부 API | 언론사 사회면 RSS 6곳 | 오늘의 사건 (todayCaseJob) | 심화: 외부 데이터 |
| 외부 API | 통계청 KOSIS 공유서비스 Open API | 판사 Tool `getPublicStats` | 심화: 공공 데이터 |
| 외부 API | NAVER 검색 API (웹 문서) | 판사 Tool `webSearch` | 심화: 외부 API |
| 외부 API | 국가법령정보 공동활용 Open API (법제처) | 법령 근거 자료 (legalCorpusJob) | 심화: 공공 데이터 |

모든 AI 호출은 **백엔드에서만** 합니다. 프론트는 우리 서버의 REST API(`/api/cases/{id}/consult` 등)만 부르고, API 키는 브라우저에 나가지 않습니다.

## 2. 구성

```mermaid
flowchart LR
  subgraph Front["Vue 3 SPA"]
    C[상담실 S05] -->|POST SSE| API
    S[진술서 S06] --> API
    V[선고 S08] --> API
  end
  subgraph Back["Spring Boot"]
    API[REST Controller] --> SVC[Service]
    SVC --> AG[Agent<br/>Consult · Lawyer · Judge]
    PL[JudgePlanner] --> TOOLS
    AG --> GW[AiGateway<br/>재시도 · 호출 상한 · 로그]
    AG --> TOOLS[Tool 10종<br/>@Tool]
    TOOLS --> DB[(MySQL)]
    TOOLS --> EXT[외부 API<br/>KOSIS · NAVER]
    TOOLS --> LAW[법령 검색<br/>TF-IDF + 임베딩 RRF]
    BATCH[Spring Batch<br/>Job 6종] --> AG
    BATCH --> RSS[언론사 RSS]
    BATCH --> OPENLAW[국가법령정보<br/>Open API]
  end
  GW -->|OpenAI 호환| GMS[SSAFY GMS<br/>gpt-4o-mini<br/>text-embedding-3-large]
```

| 계층 | 클래스 | 역할 |
|---|---|---|
| 관문 | `ai/AiGateway` | 모든 LLM 호출이 지나감. 최대 3회 재시도, 사건당 호출 상한 60회, 호출마다 `llm_call_log` 기록(성공 여부 · 지연 시간 · 오류) |
| 에이전트 | `agent/ConsultAgent`, `LawyerAgent`, `JudgeAgent`, `IssueExtractor` | 역할별 프롬프트 · 온도 · 토큰 한도 |
| Tool | `tool/ConsultTools`, `LawyerTools`, `JudgeTools` | 모델이 부르는 함수 (Spring AI `@Tool`) |
| Planner | `planner/JudgePlanner` | 판사 Tool 호출 순서를 코드로 정함 |
| 배치 | `batch/ai/IssueConverter`, `WeeklyReportWriter`, `LawGlossWriter` | 뉴스 변환, 판례집 요약, 조문 상황 설명 |
| 법령 RAG | `legal/LawChunker`, `LegalSearchService`, `LegalCitations` | 조문 나누기, 하이브리드 검색, 인용 조문 검증 ([RAG](RAG.md)) |
| 외부 | `external/KosisClient`, `WebSearchClient`, `LawApiClient`, `batch/tasklet/NewsCrawler` | 외부 API 호출 |
| 프롬프트 | `resources/prompts/*.txt` 9개 | 상담, 진술서, 변호사, 국선변호인, 쟁점, 판사, 오늘의 사건, 판례집, 조문 상황 설명 |

## 3. 모델과 설정

| 항목 | 값 | 설정 위치 |
|---|---|---|
| 프레임워크 | Spring AI 2.0 (`spring-ai-starter-model-openai`) | `pom.xml` |
| 엔드포인트 | SSAFY GMS (OpenAI 호환) `https://gms.ssafy.io/gmsapi/api.openai.com/v1` | `config.properties` |
| 모델 | `gpt-4o-mini` (설정만 바꾸면 다른 모델로 교체) | `spring.ai.openai.chat.model` |
| 임베딩 | `text-embedding-3-large` (3072차원, 조문 127개 · 검색어). 없으면 키워드 검색만 | `spring.ai.openai.embedding.model` |
| 온도 | 변호사 0.7 (말투 다양성), 판사 0.2 (판결 일관성) | `court.ai.*-temperature` |
| 토큰 한도 | 변호사 700 (양측 동일) | `court.ai.lawyer-max-tokens` |
| 재시도 · 상한 | 3회, 사건당 60회 | `court.ai.max-attempts`, `max-calls-per-case` |
| 타임아웃 | 60초 | `spring.ai.openai.timeout` |

API 키는 `back/src/main/resources/config.properties` 에만 두고, 이 파일은 `.gitignore` 에 있어 저장소에 올라가지 않습니다. 키가 없으면 `spring.ai.model.chat=none` 으로 두고 규칙 기반 대체 응답으로 동작합니다 (6장).

## 4. AI 기능별 설명

### 4.1 AI 변호사 상담 (F1310)

- 사용자가 입력창에 있었던 일을 적고 **보내기**를 누르면 `POST /api/cases/{id}/consult` 를 호출합니다.
- 서버는 `ConsultAgent` 로 답을 만들어 SSE 로 글자 단위로 흘려 보냅니다 (`token` 이벤트).
- 답변 중에는 버튼이 "답변 중…"으로 바뀌고 입력이 잠깁니다. 실패하면 화면에 오류 메시지를 보여 줍니다.
- AI 변호사는 대화 중 `saveFact` Tool 로 **언제 · 누가 · 무엇을 · 한 말 · 원하는 것** 5가지 사실 슬롯을 채우고, 화면 오른쪽 체크리스트가 함께 채워집니다 (`done` 이벤트).

### 4.2 진술서 초안

- **진술서 초안 만들기**를 누르면 상담 기록과 사실 슬롯을 넣어 사실(FACT) · 주장(CLAIM) · 증거(EVIDENCE) 항목으로 된 진술서를 만듭니다.
- 사용자는 항목별로 고치고 확정합니다. AI 결과를 그대로 쓰지 않고 사람이 확인하는 단계입니다.

### 4.3 AI 변호사 변론 · 국선변호인

- 양측 진술서가 확정되면 `LawyerAgent` 가 모두진술 · 반박 · 최종변론 3라운드를 씁니다.
- 원고 · 피고 변호사는 같은 모델 · 같은 프롬프트 · 같은 토큰 한도를 씁니다 (공정성).
- 변론은 진술서 항목 번호(`[사실1]`)를 인용하고, `searchPrecedents` 로 비슷한 과거 판례를 찾아 쓸 수 있습니다.
- 당사자는 라운드 사이에 보충 지시를 한 번 할 수 있습니다.
- 피고가 24시간 안에 응하지 않으면 배치(publicDefenderJob)가 AI 국선변호인 진술서를 씁니다. 상대 진술서와 사건 요약만 씁니다.

### 4.4 AI 판사 (F1314 - 저장된 도메인 데이터 분석)

판사는 DB 에 저장된 사건 · 진술서 · 변론 · 과거 판결을 입력으로 받아 판결문을 씁니다. `JudgePlanner` 가 Tool 호출 순서를 정합니다.

| 단계 | Tool | 하는 일 |
|---|---|---|
| 1 | `getCaseSummary`, `getStatement`, `getArguments` | 사건 자료. 원고 · 피고를 **당사자 A / B** 로 익명화하고, 누가 A 인지는 무작위로 섞음 (위치 편향 방지) |
| 2 | `extractIssues` | 쟁점 2~3개와 유형: 사실(FACT) · 취향(TASTE) · 약속(PROMISE) |
| 3 | `searchPrecedents` | 쟁점마다 비슷한 과거 판례 상위 3건 (TF-IDF 코사인 + 최소 힙) |
| 3-1 | `searchLaws` | 사건 요약 + 쟁점별 법률 개념(`lawQuery`)으로 조문을 찾고 RRF 로 합쳐 상위 5개 (RAG-Fusion). 판사는 이 목록 밖의 조문을 인용할 수 없음 ([RAG 5장](RAG.md#5-ai-에-연결)) |
| 4 | `webSearch`, `getPublicStats` | **사실 쟁점에만** 웹 검색 · KOSIS 공공 통계. 취향 · 약속 다툼은 건너뜀 (불필요한 호출 줄이기) |
| 5 | `getCategoryStats` | 같은 분야 과거 사건의 AI 판결 · 배심원 다수결 분포 |
| 6 | (판결) | 1~5 결과만 근거로 주문 · 이유 · 형량을 JSON 으로 작성. 인용한 판례 번호와 통계 출처를 남김 |

- 선고 화면에는 판결문과 함께 Planner 가 밟은 단계(trace), 인용 판례, **근거 법령**(이유에 실제로 쓴 조문만, 원문 링크), 공공 통계, 배심원 결과가 나란히 나옵니다.
- 판결에 실패하면 사건은 휴정(RECESS)으로 가고, 배치가 다시 시도합니다.

### 4.5 Spring Batch 의 AI

| Job | AI 사용 | 실패 처리 |
|---|---|---|
| todayCaseJob | 정제한 뉴스 기사를 "양쪽 입장이 갈리는 생활 논쟁" JSON(제목 · 요약 · A/B 입장)으로 변환 | 3회 실패한 기사만 skip 하고 기록. AI 가 없으면 규칙 후보를 `REVIEW` 로 두고 관리자 승인 후 공개 |
| weeklyReportJob | 지난주 화제 판결 5건의 요지와 한 주 총평 | 규칙 기반 요약으로 대체하고 PDF 에 "AI 미사용" 표시 |
| verdictJob | 투표 마감 사건 판결 (4.4) | 휴정 후 다음 실행에서 재시도 |
| publicDefenderJob | 국선변호인 진술서 · 멈춘 변론 진행 | 다음 실행에서 재시도 |
| legalCorpusJob | 조문마다 "이런 일상 상황에 해당" 설명 (색인 · 임베딩에만 쓰고 화면에는 원문만) + 임베딩 | 빠진 항목은 하나씩 다시 요청, 그래도 실패하면 skip 하고 설명 없이 원문만 색인 |

## 5. 외부 API

| API | 쓰는 곳 | 요청 | 응답 활용 | 키 · 실패 시 |
|---|---|---|---|---|
| 언론사 RSS (연합뉴스, 동아일보, 경향신문, SBS, JTBC, 조선일보 사회면) | `NewsCrawler` (Jsoup) | 매일 07:00 RSS XML + 기사 본문 | 제목 · 본문 · 언론사 · 시각을 `news_source` 에 저장. URL SHA-256 로 중복 제거, 광고 · 정치 · 사건사고 · 민감 사안 제외, 본문 정제 | 키 필요 없음. 언론사 한 곳이 실패해도 나머지로 진행 |
| 통계청 KOSIS 공유서비스 (`statisticsSearch.do`) | `KosisClient` → 판사 `getPublicStats` | 쟁점 키워드 (예: 가사노동시간, 1인 가구) | 통계표 이름 · 기관 · 기간 · 링크를 판결 근거로 표시 | `kosis.api-key`. 없으면 "설정되지 않음"을 돌려주고 통계를 지어내지 않음 |
| NAVER 검색 (웹 문서) | `WebSearchClient` → 판사 `webSearch` | 확인할 사실 문장 | 상위 결과의 제목 · 요약 · 링크를 사실 확인 근거로 사용 | `naver.client-id/secret`. 없으면 "설정되지 않음" |
| 국가법령정보 공동활용 (`lawSearch.do`, `lawService.do`) | `LawApiClient` → legalCorpusJob | 법령명으로 현행 법령 ID 검색 → 본문 XML | 목록(`corpus.json`)에 적은 조문만 항 · 호 단위로 나눠 `legal_doc` 에 저장. 판결 · 변론 · 상담 · 판례 화면의 근거 법령 | `law.oc` (무료, 서버 IP 등록 필요). 없거나 실패하면 이미 저장된 조문으로 검색 계속 |

## 6. 안전장치

| 위험 | 대응 | 위치 |
|---|---|---|
| LLM 장애 · 지연 | 3회 재시도 → 실패 시 대체 응답(상담 · 진술서) 또는 휴정(판결) · 배치 재시도 | `AiGateway`, `VerdictService` |
| 비용 폭주 | 사건당 호출 상한 60회, 사실 쟁점에만 외부 검색 | `AiGateway`, `JudgePlanner` |
| 판결 편향 | 당사자 A/B 익명화 + 순서 무작위, 양측 변호사 같은 조건 | `JudgeTools`, `LawyerAgent` |
| 근거 없는 판결 (환각) | Planner 가 모은 Tool 결과만 근거로 쓰게 하고, 인용 판례 번호 · 통계 출처를 함께 저장 | `prompts/judge.txt`, `verdict.cited_precedents` |
| 지어낸 조문 인용 | 검색 결과에 없는 "OO법 제N조"는 서버가 "관련 법령"으로 바꿈. 근거 법령 목록은 모델이 낸 목록이 아니라 이유 본문에서 다시 뽑음 | `legal/LegalCitations`, `JudgeAgent`, `LawyerAgent`, `verdict.cited_laws` |
| 개인정보 | 실명 · 전화번호 · 이메일 패턴 마스킹 (입력 · 진술 · 판결문) | `common/TextSafety` |
| 유해 표현 | 생성 뒤 모욕 · 혐오 표현 검사, 걸리면 한 번 다시 생성 | `TextSafety`, 각 Agent |
| 뉴스 오남용 | AI 없이 규칙으로 고른 후보는 자동 공개하지 않고 관리자 검토 | `TodayCaseRegistrar`, 관리자 S14 |
| 운영 확인 | 호출마다 `llm_call_log`, 관리자 대시보드에 호출 수 · 실패율 | `AdminController` |

## 7. 프롬프트 설계

| 프롬프트 | 핵심 지시 |
|---|---|
| `consult.txt` | 맡은 측의 변호사로 상담. 5개 사실 슬롯(WHEN · WHO · WHAT · QUOTE · WANT) 중 비어 있는 것(`{missing}`)을 채우는 것이 목표, 실명은 받지 않음 |
| `statement.txt` | 의뢰인이 직접 말한 사실만 FACT, 원하는 결과는 CLAIM, 언급된 증거만 EVIDENCE. 3~8개, JSON 만 출력 |
| `lawyer.txt` | `{round}` 라운드 성격(모두진술 · 반박 · 최종변론)에 맞게, `getStatement` · `getArguments` · `searchPrecedents` 사용, 진술서에 없는 사실 금지, `[사실1]` 처럼 항목 번호 인용 |
| `defender-statement.txt` | 원고 진술에서 피고에게 유리한 해석만 찾고 새 사실은 만들지 않음, CLAIM 은 "~가 확인되지 않는다"처럼 신중하게 |
| `issues.txt` | 익명화된 A · B 진술서에서 쟁점 2~3개와 유형(FACT / TASTE / PROMISE), FACT 면 통계 검색어 |
| `judge.txt` | [Tool 결과]만 근거, 없는 사실 · 판례 · 통계는 만들지 않음, 진술 항목 번호 · 판례 사건번호 · 통계표명과 기준 시점을 이유에 적기, 화해 권고 가능. 조문은 `searchLaws` 결과에 있는 것만 "취지"로 인용, 맞는 조문이 없으면 법령을 언급하지 않음 |
| `legal-gloss.txt` | 조문마다 그 조문이 걸리는 구체적인 생활 장면 2~3개 + 키워드, "관계" · "문제" 같은 막연한 말 금지, 받은 항목은 모두 출력 |
| `today-case.txt` | 실제 인물 · 기관 · 정치 이슈 제외, 기사 속 사람은 가상의 일반인으로, 사건 사고 · 범죄 · 광고는 `suitable=false`, 찬반이 팽팽할수록 debateScore 높게 |
| `weekly-report.txt` | 사건별 판결 요지 2~3문장(판결문에 없는 내용 금지), "이번 주 민심" 총평 4~5문장, AI 와 배심원이 엇갈린 이유 짚기 |

## 8. 결과와 한계

- **키가 없어도 동작**합니다. 모든 AI 기능에 규칙 기반 대체 경로가 있고, 화면 · PDF 에 "AI 미사용"이 표시됩니다.
- AI 를 켠 상태와 끈 상태의 배치 결과 비교, 지표(변환 성공률, 후보 품질, 호출 실패율)는 [배치 고찰 보고서 4.5](BATCH_REPORT.md#45-ai-를-켜고-측정한-결과-2026-12-11)에 있습니다.

### 8.1 GMS 로 실제 호출해 확인한 것 (2026-12-11)

SSAFY GMS `gpt-4o-mini` 로 재판 한 건을 접수부터 선고까지 6번 돌리고, 배치 Job 도 AI 를 켜고 다시 돌렸습니다. 그날 AI 호출 102건이 모두 성공했습니다 (재시도 · 대체 응답 0건).

| 기능 | 평균 지연 | 관찰 |
|---|---:|---|
| 상담 (SSE) | 첫 글자 1.5 ~ 5.6초, 전체 3.4초 | 빈 사실 슬롯을 순서대로 묻고, 다 채우면 진술서 만들기를 안내함 |
| 진술서 초안 | 2.5초 | 사실 · 증거 · 주장으로 나눔. 상담에 없던 내용은 만들지 않음 |
| 변호사 변론 | 6.0초 | 진술서 번호([사실1])를 인용함 |
| 판사 (쟁점 + 판결) | 1.4 + 3.4초 | 쟁점 2 ~ 3개, 사실 쟁점에만 외부 조회 |

**실호출에서 찾아 고친 문제 - 상대 편을 드는 변호사 (2026-12-14).** 실제 모델(gpt-4o-mini)로 재판 5건을 돌리니 변론 30건 중 6건이 상대의 손을 들어 달라고 했습니다. 모두 2 · 3라운드였고, 기록 속 상대 변론을 베낀 것이었습니다. 진술서와 직전 변론을 "당신 / 상대"로 표시해 직접 건네고, 다 쓴 변론이 어느 편인지 확인하는 호출(`LAWYER_CHECK`)을 더해 틀리면 다시 쓰게 했습니다. 고친 뒤 같은 사건 8건의 변론 48건은 모두 자기 편이었습니다(요약과 결론 문장을 사람이 읽듯 확인). 확인 호출만큼 변론 1건당 AI 호출이 1회 늘었습니다.

**실호출에서 찾아 고친 문제 - 지칭의 시점.** 키 없이 규칙 기반으로 돌릴 때는 드러나지 않았던 문제입니다.

| 증상 | 원인 | 고친 것 |
|---|---|---|
| 피고 변호사가 원고 편을 듦, 판결이 배심원 다수와 반대 | 판사에게 A/B 로 익명화해 넘기면서 진술 속 "본인 · 상대방 · 원고 · 피고"는 그대로 둠 → A 의 "상대방"과 B 의 "상대방"이 다른 사람 | 진술 · 변론의 모든 호칭을 당사자 A / B 로 바꿔 넘김 (`TrialRecordService.anonymize`) |
| 피고 진술서에 원고의 주장이 피고가 인정한 사실처럼 들어감 | 원고가 쓴 사건 요약을 피고 쪽 상담 · 진술서 생성에도 그대로 줌 | 요약이 누구 시점인지 `summaryNote` 로 알림, 사실(FACT)은 의뢰인이 상담에서 한 말로만 쓰게 함 |
| 진술서에 "룸메이트가 ..." 가 남아 누구인지 헷갈림 | 프롬프트로 금지해도 모델이 관계 호칭을 씀 | 저장 전에 관계 호칭을 "상대방"으로 치환하고 조사도 맞춤 (`룸메이트가` → `상대방이`) |
| 판결문에 "피고이", "(A의 [사실1])" 가 보임 | A/B → 원고/피고 복원이 "당사자 A" 만 바꾸고 조사는 그대로 둠 | 맨 A/B + 조사까지 복원 (`JudgeAgent.restore`) |

같은 사건으로 돌린 6번의 판결은 피고 승(뒤집힘) → 화해 권고 ×2 → 원고 승 ×3 으로 바뀌었고, 마지막 3번은 배심원 다수(원고 승)와 일치했습니다. 고친 규칙은 단위 테스트 8건으로 고정했습니다.

**남은 한계** - 변론 3라운드에서 피고 변호사가 자기 진술서와 반대되는 문장("야근으로 설거지를 미루지 않았습니다")을 쓴 경우가 한 번 있었습니다. 진술서에 없는 사실을 쓰지 말라는 프롬프트만으로는 막히지 않아, 변론을 저장하기 전에 진술서와 대조하는 검증 단계가 다음 과제입니다. 뉴스 변환에서는 AI 가 미담 기사에도 반대 입장을 지어내 "논쟁 적합"으로 판정했습니다 (배치 보고서 4.5 발견 2).
- KOSIS · NAVER 키가 없으면 판사의 사실 확인 Tool 은 "설정되지 않음"을 돌려주고, 판결은 판례 · 진술서 · 과거 민심만 근거로 씁니다.
- 판결은 재미를 위한 시뮬레이션이며 법적 효력이 없습니다.

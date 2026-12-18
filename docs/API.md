# 탕탕 REST API 명세

> 명세서 1.3 작업 순서 10 "REST API 명세". 서버를 실행하면 **Swagger UI** 에서 같은 내용을 직접 호출해 볼 수 있습니다.
>
> - Swagger UI: `http://localhost:8080/swagger-ui.html`
> - OpenAPI JSON: `http://localhost:8080/v3/api-docs`
> - 로그인 API 로 받은 `accessToken` 을 Swagger 오른쪽 위 **Authorize** 에 넣으면 인증이 필요한 API 도 시험할 수 있습니다.

## 공통 규칙

| 항목 | 내용 |
|---|---|
| 기본 주소 | `http://localhost:8080` (프론트 개발 서버는 `/api` 를 이 주소로 프록시) |
| 형식 | 요청 · 응답 모두 JSON (`Content-Type: application/json`). 상담만 SSE(`text/event-stream`), 판례집은 PDF |
| 인증 | `Authorization: Bearer <JWT>`. 로그인 응답의 `accessToken`. 유효 12시간, 로그아웃 · 탈퇴하면 즉시 무효 |
| 오류 응답 | `{ "status": 409, "message": "변론이 시작된 사건은 취하할 수 없습니다." }` |
| 상태 코드 | 200 성공, 201 생성, 400 입력 오류, 401 로그인 필요, 403 권한 없음, 404 없음, 409 상태 충돌(중복 · 진행 단계 위반), 429 로그인 시도 초과, 500 서버 오류 |
| 페이지 | 목록 API 는 `page`(1부터) · `size` 를 받고 `{ items, page, size, total }` 을 돌려줍니다 |

인증 열: **X** 누구나 · **선택** 로그인하면 내 정보(내 투표 등)가 함께 옴 · **O** 회원 · **관리자** 관리자만

요구사항 열: 명세서 번호(F13xx) / 프로젝트 요구사항 명세서 번호(F01~F29). 대응표는 [요구사항 명세서](../planning/docs/요구사항-명세서.md#6-명세서-요구사항-대응표)에 있습니다.

---

## 1. 회원 · 인증

| 메서드 | 경로 | 인증 | 요청 | 설명 | 요구사항 |
|---|---|---|---|---|---|
| POST | `/api/members` | X | `email`\*, `password`\*(8자+), `nickname`\*(2~12자), `bio`(선택, 60자) | 회원가입. 201 + 회원 정보 | F1305 / F01 |
| POST | `/api/auth/login` | X | `email`\*, `password`\* | 로그인. `{ accessToken, member }`. 같은 이메일로 5번 틀리면 5분 동안 429 | F1309 / F02 |
| POST | `/api/auth/logout` | O | - | 로그아웃. 토큰을 만료 시각까지 블랙리스트에 둠 | F1309 / F02 |
| GET | `/api/members/me` | O | - | 마이페이지: 회원 정보, 내 사건, 재판 전적, 배심원 적중률, Elo 변화 | F1306 / F01, F03 |
| PUT | `/api/members/me` | O | `nickname`, `bio`, `currentPassword`, `newPassword` | 정보 수정. 수정 가능: 닉네임 · 한 줄 소개 · 비밀번호(현재 비밀번호 확인). 수정 불가: 이메일 · 가입일 · 논리력 | F1307 / F01 |
| DELETE | `/api/members/me` | O | `password`\* | 탈퇴 (비활성화). 아래 "탈퇴 정책" 참고 | F1308 / F01 |

**탈퇴 정책 (F1308)**

1. 비밀번호를 다시 확인합니다.
2. 당사자로 걸린 사건이 아직 선고되지 않았으면 `409` 로 막습니다. 변론 전 사건은 먼저 취하하고, 변론 중인 사건은 선고 뒤에 탈퇴합니다. 상대방의 재판이 중간에 끊기지 않게 하기 위해서입니다.
3. 회원 행은 지우지 않고 `status = WITHDRAWN` 으로 바꾸고, 이메일 · 닉네임을 `withdrawn-N@deleted.local` · `탈퇴회원N` 으로 덮습니다. 같은 이메일로 다시 가입할 수 있습니다.
4. 선고된 사건, 배심원 투표, 글 · 댓글은 익명으로 남아 판결 · 랭킹 통계가 바뀌지 않습니다.
5. 지금 쓰던 토큰은 폐기되고, 다른 기기의 토큰도 다음 요청부터 401 이 됩니다 (요청마다 회원 상태 확인).

## 2. 사건 (자율 도메인 데이터)

| 메서드 | 경로 | 인증 | 요청 | 설명 | 요구사항 |
|---|---|---|---|---|---|
| GET | `/api/home` | 선택 | - | 메인: 오늘의 사건, 배심원을 기다리는 사건(층화 추출), 화제의 판결 | F1302 / F06, F23 |
| GET | `/api/meta/categories` | X | - | 분야 목록 (생활, 연애, 직장, 음식, 돈, 가족, 친구, 이웃) | |
| POST | `/api/cases` | O | `title`\*(40자), `category`\*, `summary`\*(200자), `relation`(선택, 20자) | 사건 접수. 사건번호 · 초대 코드 발급, 작성자 = 원고. 실명 · 연락처 자동 가림 | F1301 / F04 |
| GET | `/api/cases` | X | `status`, `category`, `type`, `q`, `sort`(latest / popular), `page`, `size` | 사건 목록 (원고 · 피고 닉네임 포함) | F1302 / F06 |
| GET | `/api/cases/{id}` | 선택 | - | 사건 상세(법정): 사건, 확정 진술서, 변론, 내 투표, 투표 가능 여부. 당사자에게는 작전 회의 상태 `huddle` { `round`, `ready`, `opponentReady`, `opponentAi`, `opensAt` } | F1302 / F06 |
| PUT | `/api/cases/{id}` | O | `title`\*, `category`\*, `summary`\*, `relation` | 사건 정보 수정. **원고만, 진술서 확정 전** | F1303 / F04 |
| DELETE | `/api/cases/{id}` | O | - | 사건 취하. **원고 또는 관리자, 변론 시작 전(FILED · CONSULTING)**. 상담 · 진술서 · 댓글 · 반응 · 신고 함께 삭제 | F1304 / F04 |
| POST | `/api/cases/{id}/like` | O | `up`(true / false / null) | 흥미로워요 · 별로예요 (Wilson score 갱신) | F21 |
| GET | `/api/invites/{code}` | X | - | 초대장(소환장) 정보 | F05 |
| POST | `/api/invites/{code}/accept` | O | - | 피고로 응소 | F05 |

## 3. AI 변호사 · 진술서 · 변론

| 메서드 | 경로 | 인증 | 요청 | 설명 | 요구사항 |
|---|---|---|---|---|---|
| POST | `/api/cases/{id}/consult` | O (당사자) | `message`\*(1000자) | **AI 변호사 상담 (SSE)**. `token` 이벤트로 답변 글자를 흘려 보내고, 마지막 `done` 이벤트에 갱신된 사실 체크리스트와 답에 나온 조문(`{ checklist, laws[] }`)을 담아 끝냄 | **F1310** / F07 |
| GET | `/api/cases/{id}/consult` | O (당사자) | - | 내 상담 기록(변호사 답마다 `laws[]` 근거 칩)과 사실 체크리스트 | F07 |
| GET | `/api/cases/{id}/statement` | O (당사자) | - | 내 진술서 | F08 |
| POST | `/api/cases/{id}/statement` | O (당사자) | - | 상담 내용으로 AI 진술서 초안 생성 (사실 · 주장 · 증거) | F1314 / F08 |
| PUT | `/api/cases/{id}/statement` | O (당사자) | `items[]` (`itemType`, `content`) | 진술서 항목 수정 | F1303 / F08 |
| POST | `/api/cases/{id}/statement/confirm` | O (당사자) | `openToJury`(기본 false) | 진술서 확정과 배심원 공개 동의. 양측 확정 시 변론 시작 | F08 |
| POST | `/api/cases/{id}/defender` | O (원고) | - | **상대 없이 바로 시작**. 원고 진술서가 확정됐고 피고가 아직 안 들어왔을 때, 피고 자리를 AI 국선변호인에게 맡기고 변론 시작. 이후 초대 링크로는 참여 불가 (409) | F05 / F10 |
| GET | `/api/cases/{id}/arguments` | X | - | 라운드별 변론 (4~5줄 요약 + 전문 + 근거 `grounds`[법령 · 판례, 쉬운 설명]). 상대가 정한 작전 `instruction` 은 가리고 `instructed` 만 보임 | F09 |
| POST | `/api/cases/{id}/huddle` | O (당사자) | - | **작전 회의** (1 · 2라운드 뒤 휴정). 내 변호사의 판세 읽기 `read`, 작전 3가지 `options[]`(`title`, `order`), 되묻는 질문 `question`. 휴정마다 한 번 만들고 저장 | F11 |
| POST | `/api/cases/{id}/arguments/instruction` | O (당사자) | `instruction`(300자, 없으면 "변호사에게 맡기기") | 작전을 정함. 양측이 정했거나, 상대가 AI 국선변호인이거나, 마지막 변론 뒤 `court.trial.huddle-wait-minutes`(3분)이 지나면 다음 라운드 시작. 응답 `{ ok, round, waiting, opensAt }` | F11 |
| POST | `/api/cases/{id}/arguments/next` | O (당사자) | - | 작전 회의 중이면 "맡기기"와 같음. 멈춘 라운드는 다시 요청 | F09 |

## 4. 배심원 · 판결

| 메서드 | 경로 | 인증 | 요청 | 설명 | 요구사항 |
|---|---|---|---|---|---|
| POST | `/api/cases/{id}/votes` | O (당사자 제외) | `choice`\*(P / D / SETTLE), `opinion`\*(100자) | 블라인드 투표 + 한 줄 의견 | F12 |
| PUT | `/api/cases/{id}/jury` | O (당사자) | `open`\* | 배심원 공개 동의 변경. 변론이 끝날 때 양측이 모두 동의했으면 공개하고 투표를 열며, 아니면 바로 판결. 공개된 재판에서 `false` 는 즉시 비공개로 전환 | F12 |
| GET | `/api/cases/{id}/votes` | 선택 | - | 한 줄 의견 (선고 전에는 내 표 외의 선택을 가림, Wilson 순) | F12 |
| POST | `/api/votes/{voteId}/like` | O | `up` | 한 줄 의견 추천 | F21 |
| GET | `/api/cases/{id}/verdict` | X | - | 판결문(주문 · 이유 · 형량), 배심원 결과, 인용 판례 · 공공 통계, 근거 법령(`citedLaws[]`: `ref`, `title`, `excerpt`, `url`), Planner 단계 | F1314 / F13, F14 |
| POST | `/api/cases/{id}/appeal` | O (패소 측) | `reason`\*(300자) | 항소 (1회, 2심) | F17 |
| GET | `/api/precedents` | X | `q`, `category`, `k` | 판례 검색 (TF-IDF 코사인 상위 k) | F15 |
| GET | `/api/legal/search` | X | `q`\*(300자), `k`(기본 5, 최대 10), `mode`(hybrid / sparse / dense) | 법령 조문 검색. 키워드(TF-IDF) + 의미(임베딩)를 RRF 로 합친 상위 k, 조문당 1개. 관련도가 너무 낮으면 빈 목록 ([RAG](RAG.md)) | F1313 · F1314 |
| GET | `/api/legal/status` | X | - | 색인된 조문 수, 임베딩 모델 · 사용 여부 | F1313 |

**라이브 배심 (발표장 QR 투표)** - 투표는 위 `POST /api/cases/{id}/votes` 를 그대로 씁니다. 자세한 흐름은 [라이브 배심](LIVE_JURY.md).

| 메서드 | 경로 | 인증 | 요청 | 설명 |
|---|---|---|---|---|
| POST | `/api/live` | O (관리자) | - | 세션 만들기 → `code` (6자) |
| POST | `/api/live/{code}/open` | O (진행자) | `caseId`\* | 심리 중인 공개 사건 띄우기 (세션당 사건마다 한 번) |
| POST | `/api/live/{code}/close` | O (진행자) | - | 마감 · 공개. 판결(AI 1번)과 Elo 정산은 백그라운드 |
| POST | `/api/live/{code}/join` | 선택 | `name`(12자) | 입장. 로그인하지 않았으면 손님 토큰 발급 (IP 마다 1분 120번) |
| GET | `/api/live/{code}` · `/stream` | X | - | 현재 상태 / SSE `state` 이벤트 (공개 전에는 표 수 · 한 줄 의견만) |
| GET | `/api/live/{code}/me` | O | - | 내 적중 수 · 순위 |

## 5. 커뮤니티

| 메서드 | 경로 | 인증 | 요청 | 설명 | 요구사항 |
|---|---|---|---|---|---|
| GET | `/api/notices` | X | `page`, `size` | 공지 목록 (고정 공지 먼저) | F19 |
| GET | `/api/notices/{id}` | X | - | 공지 상세 | F19 |
| POST / PUT / DELETE | `/api/notices`, `/api/notices/{id}` | 관리자 | `title`\*, `content`\*, `pinned` | 공지 작성 · 수정 · 삭제 | F19 |
| GET | `/api/boards` | X | `q`, `page`, `size` | 자유게시판 목록 · 검색 | F1311 / F20 |
| GET | `/api/boards/{id}` | 선택 | - | 게시글 상세 | F1311 / F20 |
| POST / PUT / DELETE | `/api/boards`, `/api/boards/{id}` | O (작성자) | `title`\*, `content`\* | 게시글 작성 · 수정 · 삭제 | F1311 / F20 |
| GET | `/api/comments` | X | `targetType`\*(CASE / BOARD), `targetId`\* | 댓글 목록 (방청석 · 게시판 공용) | F1312 / F20 |
| POST | `/api/comments` | O | `targetType`\*, `targetId`\*, `content`\*(500자) | 댓글 작성 | F1312 / F20 |
| PUT | `/api/comments/{id}` | O (작성자) | `content`\* | 댓글 수정 | F1312 / F20 |
| DELETE | `/api/comments/{id}` | O (작성자 · 관리자) | - | 댓글 삭제 | F1312 / F20 |
| GET | `/api/qna` | X | `status`(WAITING / DONE), `page`, `size` | QnA 목록 | F28 |
| GET | `/api/qna/{id}` | X | - | QnA 상세 | F28 |
| POST / PUT / DELETE | `/api/qna`, `/api/qna/{id}` | O (작성자) | `title`\*, `content`\* | 질문 작성 · 수정 · 삭제 | F28 |
| POST | `/api/admin/qna/{id}/answer` | 관리자 | `answer`\* | 관리자 답변 | F28 |
| POST | `/api/reports` | O | `targetType`\*(CASE / COMMENT / BOARD), `targetId`\*, `reason`\* | 신고 | F26 |
| GET | `/api/rankings/cases` | X | `limit` | 인기 사건 (Wilson score) | F21 |
| GET | `/api/rankings/jurors` | X | `limit` | 배심원 논리력 (Elo) | F21 |
| GET | `/api/stats/match-rate` | X | - | 분야별 AI vs 민심 일치율 | F22 |

## 6. 관리자 · Spring Batch

| 메서드 | 경로 | 인증 | 요청 | 설명 | 요구사항 |
|---|---|---|---|---|---|
| GET | `/api/admin/dashboard` | 관리자 | - | 사건 현황, LLM 호출 수 · 실패율, 배치 실행 기록 | F27 |
| GET | `/api/admin/reports` | 관리자 | - | 신고 목록 | F26 |
| PUT | `/api/admin/reports/{id}` | 관리자 | `status`\*(BLINDED / REJECTED) | 신고 처리 (가리기 / 기각) | F26 |
| POST | `/api/admin/cases/{id}/close-vote` | 관리자 | `minutes` | 시연용: 투표 마감을 앞당김 | F24 |
| POST | `/api/admin/members/temporary-password` | 관리자 | `email`\* | 본인을 확인한 회원에게 줄 임시 비밀번호 발급 (관리자 계정은 불가) | F02 |
| GET | `/api/admin/batch/jobs` | 관리자 | - | Job 6종과 마지막 실행 결과 | F905 |
| POST | `/api/admin/batch/{job}/run` | 관리자 | `date`(선택, 기준일) | Job 즉시 실행 | F905 |
| GET | `/api/admin/batch/output` | 관리자 | - | 배치 결과 파일 목록 (PDF · CSV) | F904 |
| GET | `/api/admin/news` | 관리자 | `status` | 오늘의 사건 후보 (REVIEW · CONVERTED · REGISTERED · REJECTED · FAILED) | F23 |
| POST | `/api/admin/news/{id}/approve` | 관리자 | - | 후보를 공개 사건으로 등록 | F23 |
| POST | `/api/admin/news/{id}/reject` | 관리자 | - | 후보 반려 | F23 |
| GET | `/api/reports/weekly` | X | - | 주간 판례집 목록 | F25 |
| GET | `/api/reports/weekly/{id}/pdf` | X | - | 주간 판례집 PDF 내려받기 | F25 |

## 사건 상태와 허용 동작

| 상태 | 뜻 | 수정 (PUT) | 취하 (DELETE) | 투표 |
|---|---|---|---|---|
| FILED | 접수, 피고 응답 대기 | 원고 | 원고 · 관리자 | - |
| CONSULTING | 양측 상담 · 진술서 작성 | 원고 (진술서 확정 전) | 원고 · 관리자 | - |
| ARGUING | AI 변호사 변론 3라운드 | - | - | - |
| DELIBERATING | 배심원 심리 (투표) | - | - | 당사자 외 회원 |
| JUDGING | AI 판사 판결 작성 | - | - | - |
| SENTENCED | 선고 | - | - | - |
| RECESS | 휴정 (판결 실패, 재시도 대기) | - | - | - |

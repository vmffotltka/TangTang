# 탕탕 · AI 분쟁 재판소

> AI가 여는 법정. 근거로 내리는 판결.
> 각자의 AI 변호사와 변론을 준비하고, 법령과 제출된 기록을 바탕으로 AI의 판단을 확인합니다. 재판 없이 비공개 상담만 시작할 수도 있습니다.

**배포:** [탕탕 열기](https://tangtang-court.vercel.app) (프런트 Vercel · 백엔드 Render · GitLab CI) · 무료 서버라 한동안 접속이 없으면 첫 요청이 1분가량 걸립니다. [배포 기록](docs/upgrade/frontend-deployment.md) · [CI/CD 와 배포](docs/DEPLOY.md)

| 도메인 | 팀 | 소속 | 프로젝트 |
|---|---|---|---|
| 생활 · 커뮤니티 | 유현서 (팀장) · 김보빈 (팀원) | SSAFY 16기 Java 전공 10반 | SSAFY 최종 관통 프로젝트 |

![탕탕 메인 화면](docs/presentation/shots/00-home.png)

## 최근 변경 · 2026-12-22

발표 시나리오(재판 열기 → 상담 → 진술서 → 변론 → 배심 → 라이브 QR → 선고 → 항소)를 SSAFY GMS 실호출로 처음부터 끝까지 돌리며 다듬었습니다. 아래 GIF 는 그 실행을 녹화한 것입니다.

| 영역 | 변경 사항 |
|---|---|
| 배심원 논리력 | 선고되는 순간 바로 Elo 정산(같은 사건은 한 번만, 배치는 빠진 것만 보정). 선고 화면에 **내 배심원 성적표**(적중 도장, 점수 변화, 티어, 순위), 투표 아래에 현재 점수 · 순위 줄. 로그인 없이 참여한 **손님 배심원**은 랭킹에서 빼고 그렇게 안내 |
| 랭킹 | 인기 재판을 표 막대 · 불꽃 배지 카드로, "AI vs 배심원" 탭에 분야별 일치율 도넛 · 막대, 배심원 탭에 티어 포디움. 랭킹 API 에서 이메일이 나가던 문제 수정 |
| 시연 데이터 | 실제 재판처럼 상담 · 진술서 · 변론 · 투표 · 판결까지 갖춘 사건 24건을 직접 써서 추가 - **회원 41 · 재판 46 · 배심원 표 895** ([data.sql](back/db/data.sql), 생성기 [generate-data.js](back/db/tools/generate-data.js)) |
| AI 변호사 상담 | 의뢰인 말을 그대로 따라 하거나 "필수 사실이 채워졌습니다" 같은 내부 말을 하던 문제 → 빠진 항목만 공감 한 줄 + 질문 하나 |
| 진술서 | 의뢰인이 말한 **금액 · 따옴표 말이 빠지면** 서버가 짚어 다시 쓰게 함, 의뢰인 발언에 없는 **증거(EVIDENCE)** 도 막음, "회사 입사 동기" 같은 꾸밈 관계어도 "상대방"으로 |
| 탕탕 미션 | 진 쪽이 이긴 쪽 주장을 대신 외치는 식으로 뒤집히던 문제 → 만회 · 존중 행동으로 |
| 시연 데이터 초기화 | `data.sql` 이 입장 · 라이브 배심 테이블을 비우지 않아 다시 적재하면 비회원 재판 열기가 409 로 실패하던 문제 수정 |
| 발표 자료 | [슬라이드](docs/presentation/slides.html) · [PDF](docs/presentation/탕탕_발표자료.pdf) · [10분 진행표](docs/presentation/SCRIPT.md) 를 현재 기능 · 수치로 다시 만듦 |

검증: 백엔드 **154개**, 브라우저 **35개**(실제 백엔드 연결 5개 별도) 통과, API 흐름 스크립트 3종(`back/scripts/verify-*.py`) 통과, 위 시나리오 실호출 점검. DB 를 새로 만들지 않고 이어 쓰면 [실행 방법 1](#1-db)의 마이그레이션을 적용하세요.

| 재판 열기 | AI 변호사 상담 → 진술서 |
|---|---|
| ![재판 열기](docs/presentation/gifs/01-file-case.gif) | ![상담](docs/presentation/gifs/02-consult.gif) |
| **법정 - 변론 3라운드** | **배심원 투표 · 실시간 의견** |
| ![법정](docs/presentation/gifs/03-courtroom.gif) | ![투표](docs/presentation/gifs/04-jury-vote.gif) |
| **라이브 배심 (발표장 QR)** | **선고 · 배심원 성적표** |
| ![라이브 배심](docs/presentation/gifs/05-live-jury.gif) | ![선고](docs/presentation/gifs/06-verdict-elo.gif) |
| **랭킹** | **라이브 배심 - 휴대폰** |
| ![랭킹](docs/presentation/gifs/07-rankings.gif) | <img src="docs/presentation/shots/37-phone0-result.png" width="220" alt="휴대폰 결과"> |

라이브 배심은 관리자 → **발표 화면 열기** 에서 시작합니다. 휴대폰이 들어오려면 배포 주소나 노트북 LAN IP 로 열어야 합니다 (127.0.0.1 은 휴대폰에서 열리지 않음). 자세한 준비는 [발표 진행표](docs/presentation/SCRIPT.md#라이브-배심-준비-시연-).

<details>
<summary>이전 변경 · 2026-12-18 (화면 개편 · 변론 근거 · 작전 회의 · 라이브 배심)</summary>

화면을 다시 짜고, 변론에 근거와 작전 회의를 더했습니다.

| 영역 | 변경 사항 |
|---|---|
| 화면 | 한 화면에 할 일 하나. 원고 · 피고 · 판사 캐릭터가 안내하는 법정, 재판을 법정 장면으로 재생. 홈은 법정 사진 위에서 세 사람이 차례로 말하고, 황동 저울이 말하는 쪽으로 기울며 판사석 · 발언대는 호두나무와 황동 |
| 메뉴 | 아래에 있던 판결 기록 · 랭킹 · 방청석 이야기 · 공지 · 문의 · 로그인을 상단으로. 핵심(재판 구경 · AI 상담 · 내 기록)은 크게, 나머지는 작게. 바닥글에 팀 정보 |
| 사건 목록 | 카드마다 원고 · 피고 닉네임 표시 (F1302 작성자 정보) |
| 변론 근거 (RAG) | 재판마다 법령 · 판례를 골라 양측 변호사에게 똑같이 주고, 변론마다 실제로 인용한 근거를 카드로 표시 |
| 작전 회의 | 라운드 사이 휴정 때 내 변호사가 작전을 제안하고, 의뢰인이 다음 변론에서 강조할 점을 정함 |
| 시작 · 초대 | 초대 링크 공유 버튼, PIN 한 칸 입력, 상대가 오지 않으면 **상대 없이 바로 시작**(AI 국선변호인) |
| 배심원 공개 | 진술서를 낼 때 각자 공개 여부를 고르고, **양쪽이 모두 동의한 재판만** 공개해 배심원 투표 |
| AI 상담 | 답을 기다리는 동안에도 입력창 유지, 접수 때 적은 관계는 다시 묻지 않음, 답마다 근거 법령을 작은 칩으로. AI 답의 번호 목록 · 굵게를 읽기 좋게 표시(`**` 기호가 그대로 보이던 문제 수정), 법정 말풍선 · 판결문에서는 기호를 지움. 의뢰인이 말하지 않은 "원하는 결과"를 지어 저장하지 않고 물어봄 |
| 상담 참고 조문 | "커리어 고민" 상담에 공유물 조문이 뜨던 문제 수정 - 키워드 · 의미 검색 **양쪽에 걸린 조문만** 보여 주고 고민 · 어떻게 같은 군말은 키워드에서 뺌. 무관 질의 11개 중 조문이 뜨는 것 11 → 4 ([RAG 4.4](docs/RAG.md#44-상담-패널---엄격-검색-2026-12-18)) |
| 라이브 배심 | 발표장 청중이 **QR 로 배심원**이 되어 투표하고, 마감하면 AI 판결과 발표장 다수결을 나란히 공개. 여러 사건을 이어 하면 **족집게 배심원 TOP 3**. 실시간 SSE · 블라인드 · 입장 제한, 연결 500곳 · 100표 동시 시험 ([라이브 배심](docs/LIVE_JURY.md)) |
| 판결 | 진 쪽에게 사건에 맞춘 장난스러운 한 문장 **탕탕 미션** 🎯. 원고 · 피고를 뒤바꾼 판결문은 서버가 검사해 다시 쓰게 함 |
| 비용 · 안정성 | 기본 모델을 `gpt-4o-mini` 로(모델은 설정으로 바꿈), 동시에 여러 재판이 열려도 밀리지 않게, AI 변호사가 상대 편을 들던 문제 수정 |
| 보안 | 공개된 닉네임만으로 비밀번호를 바꿀 수 있던 문제 수정 |

검증: 백엔드 **129개**, 브라우저 **27개**(실제 백엔드 연결 시나리오 5개 별도) 통과. 아래 화면 22장은 이 버전을 다시 실행해 촬영했습니다. DB 를 새로 만들 때는 [실행 방법 1](#1-db)의 마이그레이션 `20261215_jury_consent.sql` · `20261215_debate_evidence.sql` · `20261218_live_jury.sql` 을 적용하세요.

</details>

<details>
<summary>이전 변경 · 2026-12-11 (프런트 개편 통합)</summary>

최신 마스터의 법령 RAG·사건 수정·회원 관리 기능과 프런트 개편을 통합했습니다. 기능별 브랜치와 원본 커밋 이력을 유지하며 병합했습니다.

| 영역 | 변경 사항 |
|---|---|
| 디자인 | 짙은 초록·브러시드 실버·Pretendard로 통일. 새 법정 배경, 좌우로 기우는 큰 저울과 받침 그림자, 섹션 슬라이드, 금속 반사 로고·버튼, 순차 등장·VS 대립 모션 |
| 재판 입장 | 이메일 없이 접수. 원고·피고 각각 **입장번호 10자리 + 비밀번호 4자리**로 재입장하고, 상대에게는 별도 초대 링크 전달 |
| AI 상담 | 재판 없는 비공개 상담, 대화 저장·재입장·상담 종료. 재판 상담에는 사실 체크리스트·진술서 작성·참고 조문 표시(키워드·의미가 모두 맞는 조문만) |
| 재판 관리 | 상대 참여 전 작성자 삭제, 참여 후 종료 요청→상대 동의·거절·요청 철회. 종료 후 기록은 읽기 전용으로 보존 |
| 공개 법정 | 최근 공개 사건을 진행·종료 모두 표시. 카드 배지는 **진행 중 / 재판 종료**로 단순화하고 완료된 판결 열람 지원 |
| 기존 마스터 기능 | 사건 수정·관계 입력, 회원 소개·탈퇴 정책, 댓글 수정, 초대 링크 복구, Pinia 캐시, 법령 검색·근거 인용·판결 카드 저장 유지 |
| 화면 기록 | README 기존 캡처 **18장 전부 교체**, 사건 수정·번호 입장·상담 전용·법령 검색 **4장 추가** |
| 프런트 배포 | Vercel 프로덕션 공개, 내부 경로 새로고침 지원, REST·SSE API 주소 환경 설정. GitLab CI 설정은 준비되어 있으며 Runner·배포 변수 연결은 추후 진행. 켜는 방법과 백엔드 배포 · 비용은 [CI/CD 와 배포](docs/DEPLOY.md) |

당시 검증: 백엔드 71개, 브라우저 20개 통과. [통합·검증 기록](docs/upgrade/master-integration.md) · [기능별 커밋](docs/upgrade/feature-commits.md)

</details>


> **평가 항목 바로 보기** → [평가 항목 대응표](#평가-항목-대응표) · 필수 F1301 ~ F1310 모두 구현 · 산출물 14종 제출 · [최종 보고서](docs/FINAL_REPORT.md) · [발표 자료](docs/presentation/탕탕_발표자료.pdf)

## 목차

1. **[평가 항목 대응표](#평가-항목-대응표)** - 제출 산출물 · 필수 · 추가 · 심화 · 비기능 · 기술 요건
2. [한눈에 보기](#한눈에-보기)
3. [화면](#화면)
4. [산출물](#산출물) · [활용 데이터셋](#활용-데이터셋)
5. [관통 프로젝트 요구사항 대응](#관통-프로젝트-요구사항-대응)
6. [기술 스택](#기술-스택) · [폴더 구조](#폴더-구조) · [실행 방법](#실행-방법)
7. [Spring Batch 구현](#spring-batch-구현)
8. [전체 기능](#전체-기능) · [AI 구성](#ai-구성) · [알고리즘](#알고리즘-1)
9. [UI · UX](#ui--ux)
10. [진행 상황과 남은 일](#진행-상황과-남은-일)

## 평가 항목 대응표

> Final Project 명세서(Java Track, 자율 도메인 13회차)의 평가 항목을 순서대로 정리했습니다. 각 줄의 링크에서 구현 코드 · 화면 · 문서를 바로 확인할 수 있습니다.
> 항목별 세부 근거는 [요구사항 명세서 6장 대응표](planning/docs/요구사항-명세서.md#6-명세서-요구사항-대응표)에 있습니다.

| 영역 | 결과 |
|---|---|
| 필수 기능 F1301 ~ F1310 | **10 / 10 구현** |
| 추가 기능 F1311 · F1312 + 추가 목록 | 커뮤니티 · 검색 필터 · 관리자 · 랭킹 · 파일(PDF) 구현 |
| 심화 기능 F1313 · F1314 | 외부 API 4종(법제처 국가법령정보 포함) + 생성형 AI 데이터 분석(AI 판사, **법령 근거 RAG**) 구현 |
| 비기능 NF1301 ~ NF1304 | 4 / 4 대응 |
| 제출 산출물 (명세서 1.6) | **14 / 14 제출** |
| 검증 | 백엔드 154건 · 브라우저 35건 통과, 발표 시나리오 GMS 실호출 점검(2026-12-22). 이전 통합 기록은 [여기](docs/upgrade/master-integration.md). 기존 GMS 실호출·API E2E 28건 및 법령 평가 28질의는 [기존 검증](docs/AI_USAGE.md) · [RAG 4장](docs/RAG.md#4-검색과-평가) 참조 |

### 1. 제출 산출물 (명세서 1.6)

| 구분 | 산출물 | 위치 | 제출 |
|---|---|---|:---:|
| 설계 문서 | 요구사항 정의서 | [planning/docs/요구사항-명세서.md](planning/docs/요구사항-명세서.md) (명세서 번호 대응표 6장) | ✅ |
| 〃 | Use-Case Diagram | [planning/docs/images/usecase.png](planning/docs/images/usecase.png) | ✅ |
| 〃 | ER Diagram | [docs/ERD.md](docs/ERD.md) · [erd.png](docs/images/erd.png) - 기존 설계·정규화 설명. 통합 스키마는 28개 테이블 | ✅ |
| 〃 | WBS | [planning/docs/WBS.md](planning/docs/WBS.md) | ✅ |
| 〃 | Gantt Chart | [planning/docs/images/gantt.png](planning/docs/images/gantt.png) | ✅ |
| 〃 | 화면 설계서 | [planning/docs/화면설계서.pdf](planning/docs/화면설계서.pdf) (화면 15개) · 구현 화면 [docs/SCENARIOS.md](docs/SCENARIOS.md) (44장) | ✅ |
| 〃 | REST API 명세 (작업 순서 10) | [docs/API.md](docs/API.md) · 실행 후 Swagger UI `http://localhost:8080/swagger-ui.html` | ✅ |
| 구현 결과물 | Back-End (Spring Boot) 소스 | [back/](back/) | ✅ |
| 〃 | Front-End (Vue.js) 소스 | [front/](front/) | ✅ |
| 〃 | DB Schema.sql | [back/db/schema.sql](back/db/schema.sql) (시연 데이터 [data.sql](back/db/data.sql)) | ✅ |
| 〃 | 활용 데이터 셋 | [전체 데이터와 사용처](#활용-데이터셋) · [news-dataset-20261211.csv](docs/batch/news-dataset-20261211.csv) (언론사 RSS 367건 + AI 가공), 합성 데이터 [data.sql](back/db/data.sql) · [생성기](back/db/tools/generate-data.js) | ✅ |
| 결과 정리 | 최종 보고서 | [docs/FINAL_REPORT.md](docs/FINAL_REPORT.md) | ✅ |
| 〃 | 발표 자료 (PDF) | [docs/presentation/탕탕_발표자료.pdf](docs/presentation/탕탕_발표자료.pdf) | ✅ |
| 〃 | 외부 API 및 생성형 AI 활용 정리 | [docs/AI_USAGE.md](docs/AI_USAGE.md) | ✅ |

제출 파일 이름: `Final_[주제명]_지역_반_성명1_성명2.zip` 형식으로 압축해 제출합니다.

### 2. 기본 기능 - 필수 (명세서 1.4 - 1)

자율 도메인 데이터는 **사건(trial_case)** 입니다. 사건을 접수(작성) · 조회 · 수정 · 취하(삭제)합니다.

| 번호 | 요구사항 | 명세서 세부 조건 → 탕탕 구현 | 화면 · API · 코드 | |
|---|---|---|---|:---:|
| F1301 | 도메인 데이터 작성 | 입력 화면으로 등록 / **필수(제목 · 분야 · 한 줄 요약) · 선택(상대와의 관계) 구분 표시** / 작성자(원고 회원)와 연결 저장 / 성공 시 사건번호 · 초대 링크 안내, 실패 시 오류 표시 | S03 · `POST /api/access/cases` (이메일 없이 접수), `POST /api/cases` (회원 API) · [CaseNewView.vue](front/src/views/CaseNewView.vue) · [CaseController](back/src/main/java/com/ssafy/court/controller/CaseController.java) | ✅ |
| F1302 | 도메인 데이터 조회 | **목록(S09)과 상세(S07 법정) 화면 분리** / 상태 · 분야 필터, 검색, 정렬 / 원고 · 피고 닉네임(작성자 정보)을 **목록 카드와 법정 화면 모두**에 표시 | S09 · S07 · `GET /api/cases`, `GET /api/cases/{id}` · [CaseListView.vue](front/src/views/CaseListView.vue) · [CourtView.vue](front/src/views/CourtView.vue) | ✅ |
| F1303 | 도메인 데이터 수정 | **작성자(원고)·관리자** 수정 / 기존 내용을 채운 수정 화면 / 저장 즉시 법정 화면에 반영 / 진술서 확정 후에는 잠금 | S03 수정 (`/cases/:id/edit`) · `PUT /api/cases/{id}` · [CaseService.update](back/src/main/java/com/ssafy/court/service/CaseService.java) | ✅ |
| F1304 | 도메인 데이터 삭제 | **상대 참여 전 작성자만** 확인 창을 거쳐 삭제 / 삭제된 사건의 목록 · 검색 · 초대 · 재입장 차단 / 상대 참여 후에는 상호 동의로 종료 | 재판 관리 · `DELETE /api/cases/{id}` · [CaseLifecycleService](back/src/main/java/com/ssafy/court/service/CaseLifecycleService.java) | ✅ |
| F1305 | 회원 작성 | 회원가입 화면 / **필수(이메일 · 닉네임 · 비밀번호) · 선택(한 줄 소개) 구분** / 가입 후 바로 로그인되어 서비스 이용 | S02 · `POST /api/members` · [SignupView.vue](front/src/views/SignupView.vue) | ✅ |
| F1306 | 회원 조회 | 로그인한 본인 정보 조회 / 기본 정보(이메일 · 닉네임 · 가입일 · 논리력) + 내 사건 · 전적 · 적중률 | S11 · `GET /api/members/me` · [MyPageView.vue](front/src/views/MyPageView.vue) | ✅ |
| F1307 | 회원 수정 | **수정 가능(닉네임 · 소개 · 비밀번호)과 수정 불가(이메일 · 가입일 · 논리력) 칸을 구분** / 저장 즉시 화면 · 헤더에 반영 | S11 · `PUT /api/members/me` · [MemberService.update](back/src/main/java/com/ssafy/court/service/MemberService.java) | ✅ |
| F1308 | 회원 삭제 | 비밀번호 확인 후 **탈퇴(비활성화)** / 이후 로그인 · 기존 토큰 모두 차단 / **작성 데이터 정책**: 진행 중 사건·상담이 있으면 탈퇴 불가, 선고·합의 종료 사건 · 투표 · 글은 "탈퇴회원N"으로 익명 보존 | S11 · `DELETE /api/members/me` · [MemberService.withdraw](back/src/main/java/com/ssafy/court/service/MemberService.java) | ✅ |
| F1309 | 로그인 / 로그아웃 | 입장번호 + PIN 또는 이메일 + 비밀번호로 JWT 로그인 / 인증 필요 화면은 라우터 가드 · API 는 `@Login` 검사 / **로그아웃 즉시 토큰 무효화**(블랙리스트) | S02 · `POST /api/auth/login`, `/logout` · [JwtProvider](back/src/main/java/com/ssafy/court/auth/JwtProvider.java) · [router](front/src/router/index.js) | ✅ |
| F1310 | AI API 호출 / 응답 | 입력창 + 보내기 버튼 → **백엔드 AI 엔드포인트** 호출 → 응답 텍스트 출력(SSE 스트리밍) / **요청 중 로딩 표시**, 실패 시 오류 메시지 | S05 AI 변호사 상담 · `POST /api/cases/{id}/consult` · [ConsultView.vue](front/src/views/ConsultView.vue) · [ConsultAgent](back/src/main/java/com/ssafy/court/agent/ConsultAgent.java) | ✅ |

### 3. 추가 기능 (명세서 1.4 - 2)

| 번호 · 목록 | 요구사항 | 탕탕 구현 | 화면 · 코드 | |
|---|---|---|---|:---:|
| F1311 | 게시판 관리 | 자유게시판 글 작성 · 조회 · 수정 · 삭제 · 검색, 공지사항(관리자 작성 · 고정), QnA | S12 · S13 · S15 · [CommunityController](back/src/main/java/com/ssafy/court/controller/CommunityController.java) | ✅ |
| F1312 | 댓글 관리 | 게시글 · 사건 방청석 댓글 작성 · 조회 · 수정 · 삭제 | `/api/comments` · [CommentSection.vue](front/src/components/CommentSection.vue) | ✅ |
| ① 커뮤니티 | | 게시판 · 댓글 · 신고 · 한 줄 의견 · 흥미 추천 | S07 · S13 | ✅ |
| ② 태그 / 검색 필터 | | 사건 상태 · 분야 필터, 제목 검색, 판례 검색(TF-IDF) | S09 · [PrecedentView.vue](front/src/views/PrecedentView.vue) | ✅ |
| ③ 관리자 기능 | | 대시보드, 신고 처리(가리기 / 기각), 배치 즉시 실행, 오늘의 사건 후보 승인 | S14 · [AdminController](back/src/main/java/com/ssafy/court/controller/AdminController.java) | ✅ |
| ⑤ 랭킹 | | 인기 사건(Wilson score), 배심원 논리력(Elo) · 티어 · 선고 화면 성적표, 분야별 AI vs 민심 일치율 | S10 · [algorithm/](back/src/main/java/com/ssafy/court/algorithm) | ✅ |
| ⑥ 파일 | | 주간 판례집 PDF 생성 · 다운로드, 판결문 카드 이미지 저장 | S09 · S08 · [batch/pdf](back/src/main/java/com/ssafy/court/batch/pdf) | ✅ |
| ⑦ 일정 (자동 실행) | | Spring Batch 스케줄러 6종 (오늘의 사건 · 국선변호인 · 판결 · 랭킹 · 주간 판례집 · 법령 근거 자료) | [batch/](back/src/main/java/com/ssafy/court/batch) · [배치 고찰 보고서](docs/BATCH_REPORT.md) | ✅ |

### 4. 심화 기능 - 외부 API · 생성형 AI (명세서 1.4 - 3)

| 번호 | 요구사항 | 탕탕 구현 | 근거 | |
|---|---|---|---|:---:|
| F1313 | 외부 API 연동 | 날씨 대신 주제에 맞는 외부 API 4종: **언론사 RSS 6곳**(매일 "오늘의 사건" 생성), **통계청 KOSIS**(판사의 공공 통계 근거), **NAVER 검색**(판사의 사실 확인), **국가법령정보 Open API(법제처)**(판결 · 변론의 법령 근거 - 법령 9종의 조문 59개를 배치 수집 대상으로 설정). JSON / XML 응답을 서버에서 받아 가공 | [external/](back/src/main/java/com/ssafy/court/external) · [AI 활용 정리 5장](docs/AI_USAGE.md#5-외부-api) · [RAG 3장](docs/RAG.md#3-자료-수집---legalcorpusjob) | ✅ |
| F1314 | AI 데이터 분석 | **저장된 도메인 데이터(사건 · 진술서 · 변론 · 과거 판결 · 배심원 통계)를 AI 입력으로** 사용해, AI 판사가 쟁점을 나누고 판례 · 통계를 근거로 **판결문을 자연어로 출력**. 상담 → 진술서 구조화, 주간 판례집 총평도 AI 가 작성. **법령 근거 검색(RAG)**: 현행 조문을 AI 상황 설명과 함께 임베딩하고 키워드 + 의미 하이브리드로 찾아 판결 이유에 인용, 검색되지 않은 조문 번호는 서버가 지움. 실제 SSAFY GMS(`gpt-4o-mini`, `text-embedding-3-large`) 연동 | S08 선고 · [JudgeAgent](back/src/main/java/com/ssafy/court/agent/JudgeAgent.java) · [AI 활용 정리 4장 · 8.1](docs/AI_USAGE.md#4-ai-기능별-설명) · [RAG](docs/RAG.md) | ✅ |

### 5. 비기능 요구사항 (명세서 1.4)

| 번호 | 요구사항 | 탕탕 구현 | |
|---|---|---|:---:|
| NF1301 | 사용자 편의성 | 재판 진행 단계 표시, 접수 후 "다음에 할 일" 안내, AI 상담의 사실 체크리스트, 라운드별 3줄 요약, 필수 · 선택 항목 표시 | ✅ |
| NF1302 | 가용성 (다양한 디바이스) | 반응형(PC · 모바일 390px 확인, [모바일 화면](docs/screenshots/08-verdict-mobile.png)), AI 장애 시 대체 응답 · 휴정 후 배치 재처리 | ✅ |
| NF1303 | 응답성 | 상담 스트리밍(첫 글자 1.5 ~ 5.6초 실측), 목록 인덱스, 정렬 값(Wilson · Elo) 미리 저장, 알고리즘 성능 테스트([보고서](docs/ALGORITHM_REPORT.md)) | ✅ |
| NF1304 | 정확성 | 판결은 Tool 결과(판례 번호 · 통계 출처 · 검색된 법령 조문)만 인용 - 검색되지 않은 "OO법 제N조"는 서버가 "관련 법령"으로 바꾸고 근거 법령에는 국가법령정보센터 원문 링크를 붙임, 당사자 A/B 익명화로 위치 편향 제거, 키가 없으면 통계를 지어내지 않음. 실호출 검증 결과 [AI 활용 정리 8.1](docs/AI_USAGE.md#81-gms-로-실제-호출해-확인한-것-2026-12-11) | ✅ |

### 6. 프로젝트 구조 · 기술 요건 (명세서 1.2)

| 요건 | 탕탕 구현 | 위치 | |
|---|---|---|:---:|
| Spring Boot REST API 서버 | Spring Boot 4.1, REST 컨트롤러, Swagger(OpenAPI) 문서 | [controller/](back/src/main/java/com/ssafy/court/controller) | ✅ |
| MyBatis 로 DB 연동 | MyBatis 4.0 `@Mapper` 인터페이스 | [dao/](back/src/main/java/com/ssafy/court/dao) | ✅ |
| Controller - Service - Mapper 계층 | `controller` → `service` → `dao`(Mapper) 로 분리 | [court/](back/src/main/java/com/ssafy/court) | ✅ |
| Spring Security · JWT 인증 / 인가 | JWT(jjwt) 발급 · 검증, BCrypt(`spring-security-crypto`) 비밀번호 암호화, `@Login` / `@Login(admin = true)` 로 권한 검사, 로그아웃 토큰 블랙리스트 | [auth/](back/src/main/java/com/ssafy/court/auth) | ✅ |
| 외부 API · 생성형 AI 를 서버에서 호출 | API 키는 서버 `config.properties` 에만, 프론트는 백엔드 엔드포인트만 호출 | [ai/](back/src/main/java/com/ssafy/court/ai) · [external/](back/src/main/java/com/ssafy/court/external) | ✅ |
| Vue.js SPA, REST API 호출 | Vue 3 + Axios, 재판·상담·관리 화면 | [front/src/](front/src) | ✅ |
| Vue Router 로 화면 전환 · 접근 흐름 | `meta.auth` / `meta.admin` / `meta.guest` 라우터 가드 | [router/index.js](front/src/router/index.js) | ✅ |
| Pinia 전역 상태 | 로그인 상태 · 사용자 정보(`auth` 스토어), 도메인 데이터(`cases` 스토어 - 사건 목록 · 상세 캐시, 접수 · 수정 · 취하 후 목록과 법정 화면에 즉시 반영, 로그아웃 시 초기화) | [stores/auth.js](front/src/stores/auth.js) · [stores/cases.js](front/src/stores/cases.js) | ✅ |
| MySQL, ERD · 정규화 기반 테이블 | MySQL 8, 28개 테이블, PK · FK · INDEX · UNIQUE | [schema.sql](back/db/schema.sql) · [ERD](docs/ERD.md) | ✅ |
| 사용 데이터 | 공공 · 외부 데이터(RSS · KOSIS · 국가법령정보 현행 조문), 합성 데이터(data.sql 생성기), 회원 · 기능별 관리 데이터 | [docs/batch/](docs/batch/RUN_LOG.md) | ✅ |
| Git 형상 관리 · 역할 분담 | 팀장 유현서 · 팀원 김보빈, WBS 로 역할 분담 | [WBS](planning/docs/WBS.md) | ✅ |

## 한눈에 보기

이메일 없이 사건을 접수하고 입장번호를 보관한 뒤, 상대방에게 초대 링크를 전달합니다. 상대도 자신만의 번호와 PIN을 발급받습니다. 양측은 각자의 AI 변호사와 상담해 진술서를 만들고, AI 변호사들이 3라운드(모두진술 · 반박 · 최종변론) 변론을 합니다. 변호사는 사건에 맞는 법령 · 판례를 미리 골라 근거로 쓰고, 라운드 사이 휴정 때 당사자는 **작전 회의**에서 내 변호사에게 무엇을 강조할지 정합니다. 양쪽이 공개에 동의했다면 변론이 끝난 뒤 다른 사용자들이 배심원으로 블라인드 투표를 하고, AI 판사가 당사자 이름을 가린 채 쟁점을 나누어 판결문을 씁니다. 선고 화면에서는 AI 판결과 배심원 민심을 나란히 보여 줍니다.

| 1 접수 · 초대 | 2 AI 변호사 상담 | 3 변론 3라운드 | 4 배심원 투표 | 5 AI 판사 판결 | 6 선고 |
|---|---|---|---|---|---|
| 상대에게 링크 전송 | 사실 5가지 정리 | AI 변호사끼리 | 블라인드 | 판례 · 통계 근거 | 민심 vs AI 공개 |

사건 상태: `FILED(접수) → CONSULTING(상담) → ARGUING(변론) → DELIBERATING(배심원 심리) → JUDGING(판결 작성) → SENTENCED(선고)`, 판결에 실패하면 `RECESS(휴정)` 후 재시도

- 재판 없이 상담만 시작하려면 **AI 상담**을 선택합니다. 상담 기록도 번호와 PIN으로 이어갈 수 있습니다.
- 상대가 들어오기 전에는 삭제, 들어온 뒤에는 상대 동의를 받아 종료할 수 있습니다.
- 새로 연 재판은 비공개입니다. 진술서를 낼 때 각자 "배심원도 부르기"와 "우리끼리만" 중에 고르고, **양쪽이 모두 동의한 재판만** 변론이 끝난 뒤 공개되어 배심원 투표(24시간)가 열립니다.
- 동의하지 않은 재판은 배심원을 기다리지 않고 변론이 끝나는 대로 AI 판사가 판결합니다. 공개된 재판도 당사자 한쪽이 언제든 비공개로 되돌릴 수 있습니다.
- 상대가 24시간 안에 응하지 않으면 **AI 국선변호인**이 대신 진술서를 씁니다. 기다리기 싫으면 원고가 대기실에서 **상대 없이 바로 시작**할 수도 있습니다.
- 배심원은 다수 의견과 같은 표를 던질수록 **논리력 점수(Elo)** 가 오릅니다. 선고되는 순간 정산되어 선고 화면에 **내 성적표**(점수 변화 · 티어 · 순위)가 뜨고, 랭킹에 오릅니다.
- 발표장 같은 오프라인에서는 **라이브 배심**으로 청중이 QR 을 찍어 배심원이 됩니다 ([라이브 배심](docs/LIVE_JURY.md)).
- **Spring Batch** 가 사람의 요청 없이 돌아야 하는 일을 맡습니다: 매일 아침 뉴스로 "오늘의 사건" 만들기, 매주 월요일 주간 판례집 PDF, 무응답 사건 국선변호인 배정, 투표 마감 사건 판결, 랭킹 보정, 매주 법령 조문 수집.

## 화면

실제 AI 로 진행한 시연 녹화(GIF)는 [최근 변경](#최근-변경--2026-12-22)에 있습니다. 아래 **22장**은 2026-12-18 화면 개편 버전을 직접 실행해 다시 촬영한 화면입니다([촬영 스크립트](front/scripts/capture-readme.mjs)). 데스크톱 1440×1000, 모바일 390×844 기준이며 긴 화면은 전체 길이를 담았습니다.

캡처에는 분리된 로컬 DB의 가상 사건 · 전용 계정을 사용했습니다. API 응답을 모킹하지 않았으며, 법령 검색은 공식 법령 조문 127개 조각을 적재해 확인했습니다. 촬영 환경은 AI 모델을 꺼 두어 상담 답은 규칙 기반 대체 응답이고, 재판 없는 상담은 첫 화면을 담았습니다. 실제 모델 호출 결과는 [AI 활용 정리](docs/AI_USAGE.md)에 따로 있습니다.

기존 페르소나 시나리오 44장과 설계 PDF는 **개편 전 기록**으로 [docs/SCENARIOS.md](docs/SCENARIOS.md)에 보존합니다.

| 메인 | 메인 (모바일) |
|---|---|
| ![메인](docs/screenshots/01-home.png) | <img src="docs/screenshots/01-home-mobile.png" width="260" alt="메인 모바일"> |

**사건 접수 → 상담 → 진술서**

| 사건 접수 | 접수 완료 · 초대 링크 |
|---|---|
| ![사건 접수](docs/screenshots/03-case-new.png) | ![접수 완료](docs/screenshots/03-case-filed.png) |
| **AI 변호사 상담 (SSE) · 사실 체크리스트** | **진술서** |
| ![상담](docs/screenshots/05-consult.png) | ![진술서](docs/screenshots/06-statement.png) |

**법정 → 선고**

| 법정 · 재판 진행 단계 | 배심원 투표 |
|---|---|
| ![법정](docs/screenshots/07-court.png) | ![투표](docs/screenshots/07-court-vote.png) |
| **투표 완료** | **선고 - AI 판사 vs 배심원 민심** |
| ![투표 완료](docs/screenshots/07-court-voted.png) | ![선고](docs/screenshots/08-verdict.png) |
| **판결문** | **선고 (모바일)** |
| ![판결문](docs/screenshots/08-verdict-document.png) | <img src="docs/screenshots/08-verdict-mobile.png" width="260" alt="선고 모바일"> |

**새 입장 흐름 · 상담 전용 · 법령 검색**

| 입장번호와 PIN으로 재입장 | 재판 없이 AI 상담 |
|---|---|
| ![번호 입장](docs/screenshots/04-enter.png) | ![상담 전용](docs/screenshots/05-consultation-only.png) |
| **사건 정보 수정** | **공식 법령 검색** |
| ![사건 수정](docs/screenshots/03-case-edit.png) | ![법령 검색](docs/screenshots/09-legal-search.png) |

**둘러보기 · 관리**

| 사건 목록 | 판례 검색 (TF-IDF) |
|---|---|
| ![사건 목록](docs/screenshots/02-cases.png) | ![판례](docs/screenshots/09-precedents.png) |
| **랭킹 (Wilson · Elo · 일치율)** | **마이페이지** |
| ![랭킹](docs/screenshots/10-rankings.png) | ![마이페이지](docs/screenshots/11-mypage.png) |
| **자유게시판** | **관리자 - 운영 현황** |
| ![게시판](docs/screenshots/13-boards.png) | ![관리자](docs/screenshots/14-admin-dashboard.png) |

기존 S01~S15 설계는 [화면 설계서](planning/docs/화면설계서.pdf), 현재 경로와 공통 컴포넌트는 [프런트 구현 안내](docs/upgrade/frontend-implementation.md)에 정리했습니다.

## 산출물

최종 제출 산출물(명세서 1.6) 목록은 [평가 항목 대응표 1](#평가-항목-대응표)에 있습니다. 아래는 단계별 관통 프로젝트 산출물입니다.

### 프로젝트 기획 (8회차)

기획 산출물은 [planning/](planning/) 폴더에 모았습니다. 자세한 안내는 [planning/README.md](planning/README.md)에 있습니다.

| 산출물 | 위치 |
|---|---|
| 기획서 (14장, 22쪽) | [planning/docs/기획서.pdf](planning/docs/기획서.pdf) |
| 요구사항 명세서 · 페르소나 · 시나리오 | [planning/docs/요구사항-명세서.md](planning/docs/요구사항-명세서.md) - 기능 29, 비기능 11 |
| WBS | [planning/docs/WBS.md](planning/docs/WBS.md) |
| 간트 차트 | [planning/docs/images/gantt.png](planning/docs/images/gantt.png) |
| 유스케이스 다이어그램 | [planning/docs/images/usecase.png](planning/docs/images/usecase.png) |
| 화면 설계 파일 | [planning/docs/화면설계서.pdf](planning/docs/화면설계서.pdf) - 화면 15개 (S01~S15) |
| 시나리오별 화면 (구현 결과) | [docs/SCENARIOS.md](docs/SCENARIOS.md) - 페르소나 3명 + 관리자 · 커뮤니티, 화면 44장 |

### 활용 데이터셋

탕탕은 뉴스에서 공개 재판 주제를 찾고, 법령과 사건 기록을 검색해 변론과 판결의 근거로 씁니다. 아래 수량은 저장소에 포함된 파일과 수집 설정을 기준으로 집계했습니다.

| 데이터 | 출처 · 규모 | 쓰는 곳 |
|---|---|---|
| 오늘의 사건 | 언론사 6곳의 RSS · [2026-12-11 기사 367건](docs/batch/news-dataset-20261211.csv) | 중복과 부적합 기사를 걸러낸 뒤 AI가 후보 4건을 논쟁으로 바꾸고 1건을 공개 재판으로 등록했습니다. [AI를 끈 실행 369건](docs/batch/news-dataset-20261209.csv)과 [처리 결과](docs/batch/RUN_LOG.md)를 비교할 수 있습니다. |
| 법령 검색 자료 | 법제처 국가법령정보 Open API · [현재 수집 대상](back/src/main/resources/legal/corpus.json)은 법령 9종의 조문 59개 | 상담 · 변론 · 판결에서 관련 조문을 찾아 원문 링크를 표시합니다. [2026-12-11 평가용 CSV](docs/rag/legal-corpus-20261211.csv)는 당시 조문 56개를 127개 검색 단위로 나누고 AI 상황 설명을 붙인 자료입니다. |
| 실제 판례와 조문 요지 | 국가법령정보센터 · [대법원 2010다5878 판결](https://law.go.kr/LSW/precInfoP.do?precSeq=144219) 1건과 [민법 조문 5개](back/src/main/java/com/ssafy/court/legal/GiftEvidence.java) | 선물 재판매 사건에서 양측 변호사와 판사가 증여에 별도 의무가 있었는지 검토합니다. 원래 사건은 증여 부동산의 상속세 부담을 다뤘으므로 유사 판례로 표시합니다. |
| 시연용 가상 재판 | [생성기](back/db/tools/generate-data.js)로 만든 [초기 데이터](back/db/data.sql) · 회원 41명, 재판 46건, 진술서 89건, 변론 260건, 판결문 37건 | 재판 진행 과정을 재생하고 서비스 안에서 선고된 유사 사건을 검색합니다. 판결문 수에는 항소심도 포함됩니다. |
| 시연용 배심원 활동 | 같은 초기 데이터에 포함된 투표 895표, 재판 댓글 201건, Elo 변동 이력 770건 | 배심원 토론, AI 판결과 배심원 다수 의견 비교, 개인별 논리력 점수와 순위 변화를 시연합니다. |

**검색 평가와 확장 실험**

- **검색 평가** · [개발 질의 17개](docs/rag/queries_dev.py)와 [보류 질의 11개](docs/rag/queries_holdout.py)로 정답 조문이 상위 3개 안에 드는지 확인했습니다. [상담 패널 평가](docs/rag/eval-strict-20261218.txt)에서는 무관한 질문 11개 중 조문이 표시된 경우가 11개에서 4개로 줄었습니다.
- **서버 법령 검색** · [생활 분쟁 법령 160종 · 조문 14,163개](docs/rag/legal-202508/README.md)는 2025년 8월 자료를 10개 분야로 분류한 검색 범위 확장용 자료입니다. 서버 시작 시 메모리에 색인을 구성합니다. 위 검색 평가에는 포함하지 않았습니다. 원본과 가공 범위, CC BY 4.0 출처는 링크에 정리했습니다.

### Spring Batch (F901 ~ F906)

| 산출물 | 위치 |
|---|---|
| Spring Batch 전체 소스 | [back/src/main/java/com/ssafy/court/batch](back/src/main/java/com/ssafy/court/batch) (config · tasklet · scheduler · pdf · ai · domain · dao) |
| 수집한 데이터셋 | [docs/batch/news-dataset-20261211.csv](docs/batch/news-dataset-20261211.csv) - 2026-12-11 사회면 기사 367건과 가공 · AI 변환 결과 (AI 없이 만든 [2026-12-09 369건](docs/batch/news-dataset-20261209.csv)도 비교용으로 둠) |
| 생성된 PDF 문서 | [docs/batch/weekly-precedents-20261130.pdf](docs/batch/weekly-precedents-20261130.pdf) - 주간 판례집 (중간 데이터: [JSON](docs/batch/weekly-precedents-20261130.json)) |
| 배치 실행 기록 | [docs/batch/RUN_LOG.md](docs/batch/RUN_LOG.md) - Job · Step 별 read/write 수, 걸린 시간, 가공 결과 분포 |
| 법령 근거 자료 (legalCorpusJob) | [docs/rag/legal-corpus-20261211.csv](docs/rag/legal-corpus-20261211.csv) - 현행 조문 127개 덩어리 + AI 상황 설명, 검색 평가 [결과](docs/rag/eval-result-20261211.txt) · [설명](docs/RAG.md) |
| 고찰 보고서 | [docs/BATCH_REPORT.md](docs/BATCH_REPORT.md) - 배치 처리 흐름, 데이터 수집 방식, 장점 · 한계, F906 데이터 품질과 AI 결과, 운영 개선 |
| README | 이 문서 - 프로젝트 개요, 실행 방법, 전체 기능 |

### 알고리즘

| 산출물 | 위치 |
|---|---|
| 알고리즘 적용 기획서 (4건) | [planning/docs/기획서.pdf](planning/docs/기획서.pdf) 9장 |
| 구현 소스 | [back/src/main/java/com/ssafy/court/algorithm](back/src/main/java/com/ssafy/court/algorithm) |
| 성능 테스트 · 결과 보고서 | [docs/ALGORITHM_REPORT.md](docs/ALGORITHM_REPORT.md) - 더미 1천 ~ 10만 건으로 Big-O 확인, 정확도 · 순위 비교 |

## 관통 프로젝트 요구사항 대응

최종 명세서(자율 도메인, F1301 ~ F1314)의 항목별 대응은 [요구사항 명세서 6장](planning/docs/요구사항-명세서.md#6-명세서-요구사항-대응표)에 있습니다. 아래는 지난 관통 프로젝트 명세서들의 요구사항을 이 프로젝트에서 어떻게 채웠는지 정리한 것입니다. 관광지 · 날씨 · 충전소처럼 EnjoyTrip 주제에만 해당하는 기능은 주제를 "생활 · 커뮤니티"로 정해 제외하고, 주제와 무관한 공통 필수 기능은 모두 구현했습니다.

| 관통 단계 | 요구사항 | 탕탕에서 |
|---|---|---|
| 프론트 · 백엔드 · DB · Spring · Vue | 회원 관리 (가입 · 수정 · 조회 · 탈퇴) | 회원가입(필수 · 선택 구분), 마이페이지 정보 수정, 탈퇴(비밀번호 확인 · 비활성화 · 익명화) |
| 〃 | 로그인 관리 (로그인 · 로그아웃 · 비밀번호 찾기) | JWT 로그인(5번 틀리면 5분 잠금), 로그아웃(토큰 블랙리스트), 관리자가 본인 확인 후 임시 비밀번호 발급 |
| 〃 | 공지사항 · 공유게시판 CRUD | 공지(관리자 작성 · 고정), 자유게시판(글 · 댓글 CRUD · 검색 · 신고), QnA |
| 자율 도메인 | 도메인 데이터 CRUD (F1301 ~ F1304) | 사건 접수 · 조회 · 수정(진술서 확정 전) · 취하(변론 시작 전) |
| 〃 | 뉴스 정보 크롤링 후 DB 저장 | todayCaseJob 이 언론사 RSS 6곳을 수집 · 정제해 `news_source` 에 저장 |
| DB | ERD, PK · FK · INDEX 를 갖춘 DDL, 더미 데이터 | [ERD](docs/ERD.md), [schema.sql](back/db/schema.sql), [data.sql](back/db/data.sql) · 생성기 |
| Spring | Spring REST API, MyBatis 연동 | Spring Boot 4.1 + MyBatis 4.0, [API 명세](docs/API.md) · Swagger UI |
| Vue | Vue SPA | Vue 3 + Vue Router + Pinia, 화면 15개 |
| 알고리즘 | 알고리즘 2개 이상 적용, 적용 기획서, Big-O · 성능 테스트 | 4개 적용, 기획서 9장, [알고리즘 결과 보고서](docs/ALGORITHM_REPORT.md) |
| ChatBot | 생성형 AI 챗봇, 채팅 UI, 서버 통신 | AI 변호사 상담실 (SSE 스트리밍) |
| Spring AI | 구조 분리, 단일 · 다중 Tool 호출, Tool 결과 기반 응답, Planner | Tool 9종, AI 판사 Planner ([AI 구성](#ai-구성)) |
| Spring Batch | 수집 · 저장 · AI 요약 · PDF · 스케줄러 · 고찰 보고서 | Job 6종, [고찰 보고서](docs/BATCH_REPORT.md) |
| 기획 | README · WBS · 간트 차트 · 유스케이스 · 화면 설계 | [planning/](planning/) |

## 기술 스택

| 구분 | 사용 |
|---|---|
| Backend | Java 17, Spring Boot 4.1, Spring Batch 6.0 (`spring-boot-starter-batch-jdbc`), Spring Scheduler, MyBatis 4.0, MySQL 8 |
| AI | Spring AI 2.0 (OpenAI 호환, SSAFY GMS `gpt-4o-mini` · `text-embedding-3-large`), `@Tool` 10종, 판사 Planner, 법령 RAG (TF-IDF + 임베딩 하이브리드, RRF) |
| 배치 라이브러리 | Jsoup 1.18 (RSS · 본문 수집), Openhtmltopdf 1.0.10 (PDF), 나눔고딕(OFL) 임베드 |
| 인증 | JWT (jjwt 0.13), BCrypt |
| Frontend | Vue 3.5, Vite 8, Vue Router 5, Pinia 4, Axios |
| 외부 API | 언론사 RSS 6곳, 통계청 KOSIS Open API, NAVER 검색 API (판사 사실 확인 Tool), 국가법령정보 공동활용 Open API (법제처) |

## 폴더 구조

```
.
├─ back/                         Spring Boot (포트 8080)
│  ├─ db/schema.sql              DDL - 28개 테이블 (Spring Batch 메타 테이블은 서버 시작 때 자동 생성)
│  ├─ db/data.sql                시연 데이터 (회원 41, 사건 46, 투표 895) - db/tools/generate-data.js 로 생성
│  └─ src/main/java/com/ssafy/court
│     ├─ batch/                  ★ Spring Batch
│     │  ├─ config/              Job 6종 정의 (BatchJobsConfig), Job 실행 기록 리스너 (BatchLogListener)
│     │  ├─ tasklet/             Step 21개의 Tasklet, 뉴스 수집기(NewsCrawler), 가공 규칙(NewsRules)
│     │  ├─ scheduler/           @Scheduled 실행 (BatchScheduler), 중복 실행 방지 실행기 (BatchLauncher)
│     │  ├─ ai/                  뉴스 → 논쟁 후보 변환 (IssueConverter), 판례집 요약 (WeeklyReportWriter), 조문 상황 설명 (LawGlossWriter)
│     │  ├─ pdf/                 판례집 PDF (WeeklyReportPdfRenderer), 데이터셋 CSV (DatasetExporter)
│     │  ├─ domain/ · dao/       NewsSource, WeeklyReport ... / MyBatis 매퍼
│     │  └─ service/             후보 → 공개 사건 등록 (TodayCaseRegistrar)
│     ├─ agent/ · tool/ · planner/   AI 변호사 · 판사 에이전트, Tool 10종, 판사 Planner
│     ├─ legal/                  ★ 법령 RAG - 조문 나누기, 하이브리드 검색, 인용 검증
│     ├─ algorithm/              Wilson score, Elo, TF-IDF + 최소 힙 top-k, 층화 무작위 추출, 임베딩 코사인 top-k, RRF
│     ├─ controller/ · service/ · dao/ · domain/
│     └─ external/               KOSIS, NAVER 검색, 국가법령정보(법제처)
├─ front/                        Vue 3 (포트 5173, /api → 8080 프록시)
├─ planning/                     프로젝트 기획 산출물 (기획서, 요구사항, WBS, 간트 차트, 유스케이스, 화면 설계서)
└─ docs/
   ├─ FINAL_REPORT.md            최종 보고서
   ├─ API.md                     REST API 명세
   ├─ ERD.md                     ER Diagram · 정규화 결과
   ├─ AI_USAGE.md                외부 API 및 생성형 AI 활용 정리
   ├─ RAG.md                     법령 근거 검색 (RAG) - 수집 · 검색 · 평가 · 인용 검증
   ├─ rag/                       법령 데이터셋 CSV, 평가 질의 · 스크립트 · 결과
   ├─ presentation/              발표 자료 (PDF · HTML 원본)
   ├─ BATCH_REPORT.md            Spring Batch 고찰 보고서
   ├─ ALGORITHM_REPORT.md        알고리즘 성능 테스트 결과 보고서
   ├─ SCENARIOS.md               시나리오별 화면 (원고 · 피고 · 배심원 · 관리자 · 커뮤니티)
   ├─ scenarios/                 시나리오 캡처 44장
   ├─ batch/                     데이터셋 CSV, 판례집 PDF · JSON, 실행 기록
   └─ screenshots/
```

## 실행 방법

필요한 것: JDK 17 이상, MySQL 8 이상, Node.js 20.19 이상

### 1. DB

```bash
mysql -u root -p < back/db/schema.sql        # court DB 와 테이블
mysql -u root -p < back/db/create-user.sql   # ssafy / ssafy 계정
mysql -u root -p court < back/db/data.sql    # 시연 데이터 (선택)
```

위 `schema.sql`은 **새 DB 초기화용**입니다. 기존 데이터가 있으면 초기화 대신 아래 마이그레이션을 순서대로 적용하세요.

```bash
mysql -u root -p court < back/db/migrations/20261211_case_access.sql
mysql -u root -p court < back/db/migrations/20261211_case_lifecycle.sql
mysql -u root -p court < back/db/migrations/20261211_master_integration.sql
mysql -u root -p court < back/db/migrations/20261215_jury_consent.sql
mysql -u root -p court < back/db/migrations/20261215_debate_evidence.sql
mysql -u root -p court < back/db/migrations/20261218_live_jury.sql
```

이미 적용한 단계는 건너뜁니다. 스키마·배포 조건은 [통합 기록](docs/upgrade/master-integration.md#데이터베이스)에 있습니다.

시연 데이터의 날짜는 적재한 날 기준 상대값입니다. 지난주(월~일)에 선고된 사건이 들어가므로, 적재 직후 주간 판례집 Job 을 바로 돌려 볼 수 있습니다.

### 2. 설정 (API 키)

```bash
cp back/src/main/resources/config.properties.example back/src/main/resources/config.properties
```

`config.properties` 는 `.gitignore` 에 있어 커밋되지 않습니다. 넣을 값:

- `spring.ai.openai.api-key` - SSAFY GMS 키. **키가 없으면 `spring.ai.model.chat=none` 으로 두세요.** 이때 AI 변호사 · 판사 · 배치 요약은 규칙 기반 대체 응답으로 동작합니다 (화면과 PDF 에 "AI 미사용"으로 표시).
- `law.oc` - 선택. 국가법령정보 공동활용(open.law.go.kr) OC, 무료 · 호출 서버 IP 등록 필요. 없으면 법령 수집을 건너뛰고 DB 에 있는 조문만 씁니다.
- `spring.ai.model.embedding=openai`, `spring.ai.openai.embedding.model=text-embedding-3-large` - 법령 의미 검색. 끄면(`none`) 키워드 검색만 씁니다.
- `kosis.api-key`, `naver.client-id/secret` - 선택. 없으면 판사의 통계 · 검색 Tool 이 "설정되지 않음"을 돌려주고, 통계를 지어내지 않습니다.
- DB 접속 정보가 다르면 `db.url / db.username / db.password`

### 3. 백엔드

```bash
cd back
bash ./mvnw spring-boot:run          # Windows: mvnw.cmd spring-boot:run
```

스케줄 실행을 끄고 싶으면 `--batch.schedule-enabled=false` 를 붙입니다 (관리자 수동 실행만 가능).

### 4. 프론트엔드

```bash
cd front
npm install
npm run dev                     # http://localhost:5173
```

프런트를 Vercel에 먼저 배포할 수 있습니다. [Vercel 배포·GitLab CI/CD 설정](docs/upgrade/frontend-deployment.md)에 최초 배포, Runner와 배포 변수, 이후 백엔드 연결 방법을 정리했습니다. 공개 백엔드 연결 전에는 재판·상담 API 대신 연결 준비 안내를 표시합니다.

### 5. 시연 계정

| 역할 | 이메일 | 비밀번호 |
|---|---|---|
| 관리자 | admin@court.kr | admin1234 |
| 배심원 | user01@court.kr ~ user40@court.kr | pass1234 |

### 6. 배치 바로 실행하기

관리자로 로그인 → 관리자 → **배치 실행** 탭에서 Job 별 "지금 실행". 또는 API 로:

```bash
TOKEN=$(curl -s -X POST localhost:8080/api/auth/login -H 'Content-Type: application/json' \
  -d '{"email":"admin@court.kr","password":"admin1234"}' | jq -r .accessToken)
curl -X POST "localhost:8080/api/admin/batch/todayCaseJob/run" -H "Authorization: Bearer $TOKEN"
curl -X POST "localhost:8080/api/admin/batch/weeklyReportJob/run?date=2026-11-30" -H "Authorization: Bearer $TOKEN"
curl -X POST "localhost:8080/api/admin/batch/legalCorpusJob/run" -H "Authorization: Bearer $TOKEN"   # 법령 수집 · 상황 설명 · 임베딩
```

결과 파일은 `back/report-output/` (설정 `batch.output-dir`) 에 생깁니다. 판례집 PDF 는 판례 메뉴 → 주간 판례집에서도 열 수 있습니다.

### 7. 테스트

```bash
# 저장소 루트에서
bash back/mvnw -f back/pom.xml test                # 백엔드 154개
npm --prefix front run build
npm --prefix front run format:check
cd front
npm run test:e2e                                 # 브라우저 계약 테스트 35개 (실제 API 5개는 건너뜀)
LIVE_API=1 PREVIEW_URL=http://127.0.0.1:5175 npm run test:e2e  # 실제 API 5개 포함 총 40개
```

실제 API 테스트는 새 가상 사건을 생성하므로 별도 DB·API에서 실행합니다. 프런트가 5175에서 실행되면 백엔드 `CORS_ORIGINS`에도 `http://127.0.0.1:5175`를 넣어야 합니다. 캡처 재현 방법은 [통합 기록](docs/upgrade/master-integration.md#화면-캡처)에 있습니다.

## Spring Batch 구현

### 요구사항 대응

| 요구사항 | 구현 | 위치 |
|---|---|---|
| F901 Batch 데이터 수집 | 언론사 사회면 RSS 6곳을 Jsoup 으로 읽어 `news_source` 에 저장. URL SHA-256 유니크 키로 중복 없이 적재 | `tasklet/CollectNewsTasklet`, `tasklet/NewsCrawler` |
| F902 가공 후 DB 저장 | 광고 · 정치 · 사건사고 · 민감 사안 제외, 생활 장면 + 논쟁 신호 키워드 검사, 제목 2-gram 중복 제거, 본문 정제(사진 설명 · 바이라인 · 이메일 · 저작권 문구 제거), 적합도 정렬. 제외한 기사도 사유와 함께 저장 | `tasklet/RefineNewsTasklet`, `tasklet/NewsRules` |
| F903 AI 요약 · 변환 + 실패 처리 | 기사 → "양쪽 입장이 갈리는 생활 논쟁" JSON 변환, 판례집 요지 · 총평 요약. 3회 재시도 후 실패한 항목만 skip 하고 `batch_log` · `llm_call_log` 에 기록. 판례집은 규칙 기반 요약으로 대체 | `ai/IssueConverter`, `ai/WeeklyReportWriter`, `tasklet/ConvertIssueTasklet`, `tasklet/StepSupport.skip` |
| F904 PDF 자동 생성 | HTML/CSS → Openhtmltopdf. 표지, 이번 주 민심, 사건 일람표, 사건별 판결문(주문 · 이유 · 형량 · 배심원 평결 막대 · 판결 요지 · 인용 판례). PDF 구성은 생성형 AI 로 초안을 잡고 법원 판결문 양식에 맞춰 다듬음 | `pdf/WeeklyReportPdfRenderer`, `tasklet/RenderWeeklyPdfTasklet` |
| F905 스케줄러 | `@Scheduled` cron 6개 (Asia/Seoul). 기준일을 identifying JobParameter 로 넣어 같은 날 중복 실행 방지 | `scheduler/BatchScheduler`, `scheduler/BatchLauncher` |
| F906 결과 분석 | 데이터 품질 문제와 AI 결과에 미친 영향, 규칙 버전별 후보 비교 | [docs/BATCH_REPORT.md](docs/BATCH_REPORT.md) 4장 |

### Job 6종

| Job | 주기 (cron) | Step | 하는 일 |
|---|---|---|---|
| todayCaseJob | 매일 07:00 `0 0 7 * * *` | collectNews → refineNews → convertIssue → registerCase → exportDataset | 뉴스 수집 · 가공 → AI 논쟁 후보 → 공개 사건 등록 → 데이터셋 CSV |
| weeklyReportJob | 매주 월 06:00 `0 0 6 * * MON` | selectWeeklyCases → summarizeWeekly → renderWeeklyPdf → saveWeeklyReport | 지난주 화제 판결 5건 → AI 요지 · 총평 → PDF |
| publicDefenderJob | 10분마다 `0 */10 * * * *` | assignDefender → advanceDebate | 24시간 무응답 사건에 AI 국선변호인 진술서 배정, 멈춘 변론 다음 라운드 진행 |
| verdictJob | 매시 정각 `0 0 * * * *` | findVerdictTargets → judgeCases | 투표 마감 사건 판결 · 선고, 실패하면 휴정 후 재시도 |
| rankingJob | 매일 04:00 `0 0 4 * * *` | eloSettle → wilsonRecalc → matchRate → precedentVector | 배심원 Elo(선고 때 정산이 빠진 사건만 보정), 인기 순위, AI vs 민심 일치율, 판례 TF-IDF 벡터 |
| legalCorpusJob | 매주 일 05:30 `0 30 5 * * SUN` | collectLaw → describeLaw → embedLaw → exportLaw | 국가법령정보 현행 조문 수집 · 나누기 → AI 상황 설명 → 임베딩(바뀐 것만) → 데이터셋 CSV · 검색 색인 교체 ([RAG](docs/RAG.md)) |

Step 사이에는 id 목록 · 파일 이름만 `ExecutionContextPromotionListener` 로 넘기고, 큰 데이터는 DB · 파일에 둡니다. AI 호출이 긴 Step 이 DB 트랜잭션을 오래 잡지 않도록 Tasklet 은 `ResourcelessTransactionManager` 로 돌고 항목 단위로 저장합니다. 자세한 흐름과 이유는 [고찰 보고서](docs/BATCH_REPORT.md) 1장에 있습니다.

### 안전장치 - 규칙 후보는 사람 검토 후 공개

AI 를 쓸 수 없는 환경에서 키워드 규칙만으로 고른 후보는 자동 공개하지 않고 `REVIEW` 상태로 둡니다. 관리자 → **오늘의 사건 후보** 탭에서 원문을 보고 등록하거나 반려합니다. 실행 중 규칙이 실제 유족이 있는 법원 기사를 1위 후보로 고른 일이 있어서 넣은 단계입니다 (보고서 4.2).

## 전체 기능

| 화면 | 기능 |
|---|---|
| S01 메인 | 법정 배경·저울 모션, 재판 열기·AI 상담·번호 재입장, 내 사건 이어가기, 최근 공개 재판 카드 |
| S02 로그인 · 회원가입 | JWT 로그인(5번 틀리면 5분 잠금) / 로그아웃(토큰 블랙리스트), 회원가입 |
| S03 사건 접수 | 제목 · 분야 · 한 줄 요약(필수), 상대와의 관계(선택), 초대 링크 발급, 개인정보(실명 · 연락처) 자동 가림. 원고는 진술서 확정 전까지 수정. 상대 참여 전 삭제, 참여 후 합의 종료 |
| S04 초대 수락 | 초대장·사건 요약, 가입 없이 PIN 4자리 한 번 입력, 별도 입장번호 발급, 재판 대기실로 이동. 이미 시작된 재판이면 구경하기로 안내 |
| S05 상담실 | AI 변호사와 실시간 상담(SSE 스트리밍). 언제 · 누가 · 무엇을 · 한 말 · 원하는 것 사실 체크리스트를 Tool 로 채움, 참고 조문 패널(엄격 검색) |
| S06 진술서 | 상담 내용으로 AI 초안 작성, 사실 · 주장 · 증거 항목 편집, 확정 (양측 확정 시 변론 시작) |
| S07 법정 | 진술서 · 3라운드 변론(라운드별 3줄 요약 + 전문), 당사자 보충 지시 1회, 배심원 블라인드 투표 + 한 줄 의견(Wilson 정렬), 흥미 추천, 방청석 댓글, 신고 |
| S08 선고 | 판결문(주문 · 이유 · 형량), AI 판결 vs 배심원 민심, 인용 판례 · 공공 통계 · **근거 법령**(국가법령정보센터 원문 링크), 판사 Planner 단계, 패소 측 항소(2심), 판결문 카드 이미지 · 공유 링크 |
| S09 사건 목록 · 판례 | 상태 · 분야 · 오늘의 사건 필터, 최신 / 인기순, 판례 검색(TF-IDF 코사인), 법령 검색(하이브리드), 주간 판례집 PDF 목록 |
| S10 랭킹 | 인기 사건(Wilson score), 배심원 논리력(Elo), 분야별 AI vs 민심 일치율 |
| S11 마이페이지 | 내 사건, 재판 전적, 배심원 적중률, Elo 변화 그래프, 정보 수정(수정 가능 · 불가 항목 구분) · 탈퇴 |
| S12 공지 | 공지 목록 · 상세, 관리자 작성 · 고정 |
| S13 자유게시판 | 글 · 댓글 CRUD, 검색, 신고 |
| S14 관리자 | 대시보드(사건 현황, LLM 호출 · 실패율, 배치 실행 기록), 배치 즉시 실행, 오늘의 사건 후보 승인, 신고 처리(가리기 / 기각) |
| S15 QnA | 질문 작성, 관리자 답변 |

### AI 구성

- **AI 변호사** (상담 · 진술서 · 변론) - 원고 · 피고가 같은 모델 · 같은 프롬프트 · 같은 토큰 한도를 씁니다. 유해 표현이 나오면 한 번 다시 씁니다.
- **AI 국선변호인** - 응답이 없는 쪽의 진술서를 상대 진술서와 사건 요약만으로 씁니다.
- **AI 판사** - Planner 가 정한 순서로 Tool 을 부릅니다: 사건 요약 · 진술서(당사자를 A/B 로 익명화) · 변론 → 쟁점 추출(사실 / 취향 / 약속 + 법령 검색어) → 쟁점별 유사 판례 검색 → 법령 근거 검색 → 사실 쟁점만 웹 검색 · KOSIS 공공 통계 → 분야 통계 → 판결. 원고 / 피고와 A / B 의 대응은 무작위로 섞어 위치 편향을 줄입니다.
- **법령 근거 (RAG)** - 판사 · 변호사는 국가법령정보센터 현행 조문 검색 결과만 인용할 수 있습니다. 검색되지 않은 조문 번호는 서버가 "관련 법령"으로 바꾸고, 판결문의 근거 법령에는 이유에 실제로 쓴 조문만 원문 링크와 함께 나옵니다 ([RAG](docs/RAG.md)).
- 모든 호출은 3회 재시도, 사건당 호출 상한, `llm_call_log` 기록. 키가 없으면 규칙 기반 대체 응답.

### 알고리즘

| 알고리즘 | 쓰는 곳 |
|---|---|
| Wilson score 하한 | 인기 사건 순위, 한 줄 의견 정렬 - 표가 적은 항목이 우연히 1위가 되지 않게 |
| Elo (K=32, 사건 난이도 = 1500 + 400(1 - \|2p - 1\|)) | 배심원 논리력 - 배심원 다수 의견과 같은 표를 던지면 오르고 다르면 내려감. 의견이 팽팽했던 사건일수록 난이도가 높게 잡힘. 선고 즉시 정산하고 `elo_history` 로 같은 사건을 두 번 정산하지 않음 |
| TF-IDF + 코사인 유사도 + 최소 힙 top-k | 판례 검색, 판사 searchPrecedents Tool |
| 층화 무작위 추출 (5:3:2, Fisher-Yates) | 메인의 "배심원을 기다리는 사건" - 투표가 적은 사건도 노출 |
| 임베딩 코사인 top-k + RRF(k=60) | 법령 하이브리드 검색 - 키워드(TF-IDF) 순위와 의미(임베딩) 순위를 합침, 판사 Planner 는 질의별 순위를 다시 RRF 로 합침 |

더미 데이터로 잰 성능과 효과(예: Wilson 상위 20건에 표 10개 미만 사건 0건, 새 사건이 첫 10표까지 걸리는 시간)는 [알고리즘 결과 보고서](docs/ALGORITHM_REPORT.md)에 있습니다.

## UI · UX

- **디자인** — 짙은 초록과 브러시드 실버를 공통 색·표면으로 사용합니다. 법정 배경과 중앙 문장 장식, 은색 저울을 메인에 배치하고 버튼·배지·진행 단계도 같은 디자인 체계로 맞췄습니다.
- **글꼴과 정보** — Pretendard로 통일하고 사건 제목·상담 본문·핵심 행동의 크기와 굵기를 높였습니다. 문서에서는 반복 로고와 장식 문구를 줄였습니다.
- **모션** — 저울은 축을 중심으로 좌우로 기울고 받침은 유지됩니다. 공개 재판 영역의 슬라이드, 로고·버튼 반사광, 의사봉·VS, 페이지 전환과 순차 등장 효과를 적용했습니다. 운영체제의 움직임 줄이기 설정을 따릅니다.
- **흐름** — 재판 시작·상담만 시작·번호로 이어가기를 구분합니다. 원고와 피고의 상담을 분리하고 삭제·합의 종료는 확인 창과 상대 응답 상태를 표시합니다.
- **반응형** — 데스크톱·모바일에서 가로 넘침, 메뉴와 주요 입력·투표·상담 동작을 확인했습니다. [모션 구현](docs/upgrade/interface-motion.md) · [통합 검증](docs/upgrade/master-integration.md)

## 진행 상황과 남은 일

| 구분 | 상태 |
|---|---|
| 기획 산출물 (README, WBS, 간트, 유스케이스, 화면 설계) | 완료 |
| 재판·상담·계정·관리 화면 · 백엔드 API · DB | 구현·통합 검증 완료 |
| Spring Batch Job 6종 · 고찰 보고서 | 완료 |
| 법령 근거 검색 (RAG) - 국가법령정보 수집 · 임베딩 · 하이브리드 검색 · 인용 검증 · 평가 | 완료 (2026-12-11, [RAG](docs/RAG.md)) |
| 알고리즘 4종 · 성능 테스트 보고서 | 완료 |
| 프런트 전면 개편 · 모션 · 상담 전용 · 재판 관리 API | 통합 완료 (2026-12-11) |
| 화면 전면 개편 · 변론 근거 · 작전 회의 · 상대 없이 시작 · 배심원 공개 동의 | 완료 (2026-12-15) |
| README 최신 화면 22장 · 기능 변경 기록 | 갱신 (2026-12-18) |
| 배심원 성적표 · 티어 · 랭킹 개편 · 시연 재판 24건 · 발표 시나리오 실호출 점검 · 발표 자료 GIF | 완료 (2026-12-22) |
| 명세서 필수 보완 (사건 수정 · 취하, 탈퇴 정책, 필수 · 선택 항목) | 완료 |
| 최종 산출물 (API 명세 · ERD · AI 활용 정리 · 최종 보고서 · 발표 자료) | 완료 |
| AI 키(SSAFY GMS) 적용 후 E2E · 배치 결과물 다시 생성 | 완료 (2026-12-11, [실행 기록](docs/batch/RUN_LOG.md)) |
| 알림 (국선변호인 배정 · 선고 때 당사자에게 알림, 기획서 NF07) | 미구현 - 지금은 내 재판 · 법정 화면에 들어오면 상태와 결과가 바로 보임 |
| Spring AI 고찰 (단일 vs 다중 Tool 비교, 판결 일관성, AI 서버 분리 설계) | 일부 - 판결 일관성 문제와 수정은 [AI 활용 정리 8.1](docs/AI_USAGE.md#81-gms-로-실제-호출해-확인한-것-2026-12-11). 단일 vs 다중 Tool 비교 · AI 서버 분리는 남음 (심화) |

## 알려 둘 점

- 제출한 데이터셋 · 주간 판례집은 AI 를 켜고(SSAFY GMS `gpt-4o-mini`) 만든 결과이고, 비교를 위해 AI 없이 만든 결과도 함께 두었습니다 ([docs/batch/](docs/batch/RUN_LOG.md)). AI 를 켜고 측정한 결과와 발견한 문제는 [보고서 4.5](docs/BATCH_REPORT.md#45-ai-를-켜고-측정한-결과-2026-12-11) 에 있습니다.
- 시연 데이터의 회원 · 사건은 생성기로 만든 가상 데이터입니다. 실제 인물 · 사건과 관계없습니다.
- 판결은 재미를 위한 시뮬레이션이며 법적 효력이 없습니다.

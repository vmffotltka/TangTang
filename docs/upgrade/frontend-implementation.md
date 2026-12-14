# 프런트 개편 구현 안내

> 2026-12-15: 화면 구조를 다시 바꿨습니다. 은색 질감 · 법정 사진 · 저울은 더 이상 쓰지 않으며, 이 문서는 2026-12-11 당시 기록입니다.

2026-12-11. 기존 Vue 프런트의 화면 구조와 시각 체계를 교체했다. 이 문서는 현재 코드로 구현된 범위를 정리한다. 향후 서버 설계는 [전체 서비스 흐름](frontend-experience-flow.md), [재판방과 법률 에이전트](room-and-legal-agents.md)를 참고한다.

## 화면 방향

밝은 배경, 짙은 녹색, 브러시드 실버와 Pretendard 고딕체를 사용한다. 첫 화면은 생성한 법정 사진과 실제로 움직이는 은색 저울로 구성했다. 사진의 벽 중앙에는 다섯 꽃잎 형태의 금색 법정 문양을 반영했다. 사진 속 중앙 작은 원에는 저울 부조를 사용한다. 최근 추가한 상담 전용·재판 관리 API와 검증은 [상담과 재판 관리](consultation-and-lifecycle.md)를 참고한다.

저울은 `AnimatedScales.vue`에서 같은 투명 PNG를 기둥·받침, 가로대, 왼쪽 접시, 오른쪽 접시로 나누어 표시한다. CSS `clip-path`로 영역을 나누며 원본 이미지는 변형하지 않았다. 가로대는 중심축을 기준으로 8초 동안 0° → +3° → 0° → −3° → 0° 움직인다. 접시는 각 매달림점을 기준으로 반대 방향으로 회전해 수평을 유지한다. 기둥과 받침은 고정된다. 화면의 일시정지 버튼은 제거했고 기기의 모션 감소 설정은 지원한다. 데스크톱 저울은 최대 650px, 모바일에서는 화면 너비 안에서 크게 표시한다.

## 메인 화면

1. 법정 사진 위에 **AI가 여는 법정, 근거로 내리는 판결.** 헤드라인과 **재판 열기 / AI 변호사 상담**. 아래에는 **이미 진행 중인 재판이 있으신가요?** 재입장 링크를 둔다.
2. 로그인했고 진행 중인 재판 또는 상담이 있으면 해당 기록을 이어가는 카드를 표시한다.
3. **최근 공개 재판**: 제목·분야·요약을 담은 최신 카드 3개와 **더보기**. 배지는 **진행 중 / 재판 종료**로 표시하고 선고된 사건은 판결문으로 연결한다.
4. 사건 접수 → 각자 변호사와 준비 → 변론과 판단 안내.
5. 반복 접수 섹션 없이 공통 푸터.

공개 재판은 `PUBLIC` 유형의 최신 사건을 상태와 관계없이 조회한다. 비공개 재판과 상담은 제외한다. 제품 코드에 예시 응답을 삽입하지 않는다. 로컬 미리보기 전용 DB에는 사용자가 요청한 가상 사건 4개를 `back/db/preview-data.sql`로 넣었다. 예시 사건번호와 상세 안내로 구분하며 실제 법률 분석 결과가 아니다. 연결 실패, 빈 목록, 로딩을 각각 표시한다.

## 페이지 구성

화면 컴포넌트와 Vue Router로 접수·상담·법정·관리 경로를 구성한다. 게시판 계열은 종류를 주입해 같은 목록·상세·작성 화면을 재사용한다.

| 화면 | 경로 | 구성과 주요 동작 |
|---|---|---|
| 홈 | `/` | 법정·저울 모션, 공개 카드, 내 사건 이어가기 |
| 공개 법정 | `/cases` | 상태 탭, 검색·분야·정렬, 카드 목록, 페이지 이동 |
| 내 사건 | `/my-cases` | 진행 중/완료 구분, 준비·재판·판결로 재진입 |
| 사건 접수 | `/cases/new` | 이메일 없이 제목·분야·상황·4자리 PIN 입력, 입장번호 발급 |
| 사건 수정 | `/cases/:id/edit` | 진술서 확정 전 정보·상대 관계 수정, 번호·초대 링크 유지 |
| 상담 접수 | `/consultations/new` | 재판 없이 비공개 상담 생성, 본인 입장번호 발급 |
| 상담 전용 | `/consultations/:id` | 초대·진술서 없이 SSE 상담, 번호 재입장, 상담 종료 후 기록 열람 |
| 재판 입장 | `/enter` | 내 입장번호 10자리와 PIN 4자리, 기기에 저장된 번호 선택 |
| 사건 대기실 | `/cases/:id/room` | 진행 단계, 양측 준비 상태, 실제 초대 링크, 상담·재판 연결 |
| 초대장 | `/invite/:code` | 사건 소개, 피고 PIN 설정·전용 번호 발급, 참여 완료 시 번호 입장 |
| 변호사 상담 | `/cases/:id/consult` | 담당 변호사 패널, SSE 대화, 사실 메모, 진술서 초안 생성 |
| 진술서 | `/cases/:id/statement` | 문서형 사실·주장·참고 자료 편집, 임시 저장, 확인 후 제출 |
| 법정 | `/cases/:id` | 양측 진술, 순차 변론, 보충 의견, 배심원 판단, 방청석 댓글 |
| 판결문 | `/cases/:id/verdict` | 주문·이유·권고, 배심원 의견, 근거 법령·참고 기록, 항소, 카드 저장·링크 공유 |
| 로그인 | `/login` | 실제 인증 요청, 초대/보호 경로 복귀 |
| 회원가입 | `/signup` | 입력 검증, 가입·로그인 후 원래 경로 복귀 |
| 내 기록·계정 | `/me` | 참여 기록, 점수 변화, 계정 정보 수정·탈퇴 |
| 판결 기록 | `/precedents` | 서비스 내 유사 모의재판 검색, 공식 법령 검색, 주간 PDF |
| 참여 기록 | `/rankings` | 관심받은 사건, 배심원 참여 점수, 의견 일치율 |
| 공지·게시판·문의 목록 | `/notices`, `/boards`, `/qna` | 검색·필터·목록·페이지 이동 |
| 글 상세 | 각 목록의 `/:id` | 본문, 수정·삭제, 신고, 댓글, 관리자 답변 |
| 글 작성·수정 | 각 목록의 `/new`, `/:id/edit` | 공통 입력 폼, 저장·취소 |
| 관리자 | `/admin` | 대시보드, 배치 실행, 뉴스 후보, 신고 처리 |
| 없는 주소 | 나머지 경로 | 안내와 홈·내 사건 링크 |

## 공통 컴포넌트

| 구분 | 파일 | 사용 목적 |
|---|---|---|
| 페이지 틀 | `layouts/PageLayout.vue`, `AuthLayout.vue` | 기본·넓은·좁은 페이지, 법정 이미지와 인증 폼 |
| 공통 탐색 | `AppHeader.vue`, `CaseNavigation.vue`, `Pagination.vue` | 데스크톱·모바일 메뉴, 사건 단계 이동, 페이지 이동 |
| 기본 UI | `ui/AppButton.vue`, `AppIcon.vue` | 링크/버튼, 크기·색·로딩·비활성, 공통 아이콘 |
| 제목 | `ui/PageHeading.vue`, `SectionHeading.vue` | 페이지 설명·주요 행동, 섹션·더보기 |
| 데이터 상태 | `ui/AsyncState.vue` | 로딩, 오류/재시도, 빈 목록 |
| 확인·신고 | `ui/AppDialog.vue`, `ReportDialog.vue` | 접근 가능한 기본 dialog, 제출·삭제 확인, 신고 사유 |
| 사건 | `CaseCard.vue`, `StatusBadge.vue`, `TrialStepper.vue` | 방청/내 사건 카드, 단계 표시 |
| 기록 관리 | `CaseLifecycleControls.vue` | 삭제 확인, 종료 요청·동의·거절·취소, 상담 종료 |
| 참여 | `CommentSection.vue`, `JuryBar.vue` | 댓글 작성·수정·삭제·신고, 배심원 의견 분포 |
| 법령 | `CounselBasis.vue`, `LegalReferences.vue`, `LawList.vue` | 자료 상태, 관련 조문, 국가법령정보 원문 링크 |
| 재판 인증 | `PinField.vue`, `AccessReceipt.vue` | 숫자 4자리 입력, 내 입장번호 확인·복사 |
| 홈 모션 | `AnimatedScales.vue` | 분리한 가로대·접시의 좌우 모션 |

`assets/main.css`에서 색·폰트·간격·반응형·포커스·모션 감소 설정을 정의한다. 화면 전용 스타일은 각 Vue 파일에 둔다. 원본 코드를 읽기 쉽도록 Prettier를 적용했다.

## 연결한 기존 API

프런트는 `/api`를 통해 실제 서버 계약을 호출한다. 개발 중에는 Vite가 `http://localhost:8080`으로 전달한다. 다른 서버를 쓰려면 `API_TARGET`을 지정한다. 애플리케이션에 예시 응답을 대신 반환하는 코드는 없다.

| 목적 | API |
|---|---|
| 인증·계정 | `/auth/login`, `/auth/logout`, `/members`, `/members/me` |
| 목록·상세 | `/cases`, `/cases/:id` |
| 이메일 없는 재판 | `POST /access/cases`, `POST /access/invites/:code`, `POST /access/login`, `GET /access/me` |
| 상담 전용 | `POST /access/consultations`, `POST /cases/:id/consult/complete` |
| 삭제·종료 | `/cases/:id/lifecycle`, `DELETE /cases/:id`, `/cases/:id/closure-requests` 및 요청 응답·취소 |
| 초대 | `/invites/:code`, `/invites/:code/accept` |
| 상담 | `GET/POST /cases/:id/consult` (POST SSE) |
| 진술서 | `GET/POST/PUT /cases/:id/statement`, `/statement/confirm` |
| 재판 참여 | `/arguments/next`, `/arguments/instruction`, `/votes`, `/like` |
| 판결·항소 | `/cases/:id/verdict`, `/cases/:id/appeal` |
| 법령 | `GET /legal/status`, `GET /legal/search` |
| 커뮤니티·운영 | 기존 comments/reports/posts/rankings/admin API 유지 |

홈과 전체 공개 목록은 한 번 조회한다. 상태 필터에서는 `api/cases.js`가 진행 상태 6개 또는 종료 상태 2개를 각각 조회한 뒤 합쳐 정렬·페이지 처리한다. 서버 공개 목록은 `PUBLIC`으로 제한한다.

상담은 한글 조합 중 Enter가 전송되지 않게 처리했고, Shift+Enter로 줄바꿈한다. SSE가 중단되면 미완료 상태를 표시하며 재조회할 수 있다. 인증 만료 시 일반 HTTP와 SSE 모두 입장 유형에 맞는 화면으로 이동한다. PIN 검증 실패는 현재 다른 재판의 세션을 지우지 않는다. 법정은 배심원 심리·휴정을 포함해 진행 중 상태를 주기적으로 갱신한다.

## 서버 작업이 필요한 경계

- **공개/비공개 재판방**: `PRIVATE` 사건은 당사자·관리자만 상세·변론·판결·댓글·의견을 열람한다. 공개 목록·랭킹·유사 판례·새 주간 자료는 `PUBLIC`으로 제한했다. 진술서를 낼 때 양쪽이 모두 공개에 동의한 사건만 변론 뒤 `PUBLIC`으로 바뀌어 배심원 투표가 열리고, 한쪽이 언제든 되돌릴 수 있다(`JuryConsent.vue`, `PUT /cases/:id/jury`, 2026-12-15 추가).
- **독립 법률 에이전트**: 기존 상담·변론·판결 API를 연결했다. 독립 메모리, 양측 제출 전 기록 격리, 판사의 제출된 증거만 열람하는 구조 등은 서버 확장 작업이다.
- **공식 법률 자료**: 최신 마스터의 현행 법령 수집·하이브리드 검색·판결 인용 검증을 통합했다. 상담 프롬프트와 관련 법령 패널, 판결문 근거, 별도 법령 검색 탭에 연결했다. `/precedents`의 모의재판 기록은 공식 법령·실제 판례와 구분한다. 공식 판례 수집·과거 시점 법령은 후속 범위다.
- **계정 복구**: 기존 이메일·닉네임만으로 임시 비밀번호를 보여주던 UI는 제거했다. 서버 엔드포인트도 2026-12-15 에 없애고, 관리자가 본인을 확인한 뒤 관리자 화면에서 임시 비밀번호를 발급하게 했다.
- **실제 환경 검증**: 별도 MySQL에서 생성·초대·재입장·역할 격리·시도 제한과 법령 CSV 127개 조각 검색을 확인했다. 통합 버전의 실제 모델 호출·법령 API 신규 수집은 이번에 재실행하지 않았다. 로컬 모델 설정은 `none`이다. [통합 검증](master-integration.md) 참조.

## 실행과 검증

```sh
cd front
npm install
npm run dev
npm run build
npm run test:e2e
npm run format:check
```

[김앤장 메인](https://www.kimchang.com/ko/main.kc)의 큰 배경 이미지와 적은 문구를 참고했다. 사진·로고·문구를 복제하지 않았다.

E2E는 설치된 Chrome의 별도 임시 프로필을 사용한다. Chrome이 없는 환경에서는 Playwright 브라우저 설치 후 `playwright.config.js`의 channel 설정을 조정한다. 테스트 전용 응답은 `tests/api-fixture.js`에만 있으며 제품 코드에서 참조하지 않는다. `*-fixture.png` 스크린샷에 나온 사건·대화·판결은 테스트 자료다.

검증 결과와 화면은 [프런트 검증 기록](frontend-verification.md)에 정리한다. 생성 이미지와 생성 지침은 [이미지 자산 기록](generated-assets.md)에 정리했다.

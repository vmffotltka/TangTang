# 기능별 브랜치와 커밋

2026-12-11. 기능별 44개 브랜치를 GitLab에 전달했고, 이후 최신 마스터와 통합했다. 현재 결과는 `master`, 병합 전 개편 결과는 `feat/frontend-integration`에서 확인한다. [마스터 통합 기록](master-integration.md)을 함께 참고한다.

## GitLab 기준 이력

- 기준 커밋: `c8fc4833fb3b47b3e8a3c7e4c43ad814ee873086`. 전달받은 ZIP과 동일한 GitLab 원본 이력을 가져와 모든 기능 커밋을 그 위에 연결했다.
- 마스터 미리보기 실행 커밋: `0c1876c19067f46789fea312927e3984e403a72e`. 이후 원격에 사건 스토어 커밋 `3a1b773`이 추가된 것도 확인했다. 미리보기는 실행 시점의 원본 커밋을 유지한다.
- 이 기능 브랜치들은 `c8fc483`에서 시작한다. 최신 마스터 `deac2dd`와의 삭제 API·접수 메서드·화면 충돌을 해결해 원본 기능과 함께 통합했다.
- 사용자의 마스터 반영 요청에 따라 전체 기능 이력을 병합한다. 초기 로컬 스냅샷 `main`은 백업으로만 두고 푸시하지 않는다.
- 요청한 GitLab 토큰은 발급했으며 만료는 **2026-12-18 09:00 KST**다. 인증 정보는 macOS 키체인에 보관하고 코드·문서·Git 이력에 넣지 않는다.

## 브랜치 구조

공통 기능에서 개별 기능으로 순서대로 이어지는 브랜치들이다. 각 브랜치의 마지막 커밋이 해당 기능이며, 앞선 기능에 의존한다. 모두 원본에서 독립적으로 갈라진 브랜치가 아니므로 전체 적용 시 `feat/frontend-integration`을 검토한다.

| 브랜치 | 커밋 | 내용 |
|---|---|---|
| `feat/case-access-api` | `f9712b9` | feat : 이메일 없는 재판 입장번호와 4자리 비밀번호 인증 구현 |
| `feat/private-case-access` | `7ae9725` | feat : 비공개 재판 기록의 당사자 권한과 공개 검색 범위 적용 |
| `feat/courtroom-assets` | `bd57b2e` | feat : 법정 배경과 투명 은색 저울 이미지 추가 |
| `feat/design-system` | `9a159d0` | feat : 공통 버튼과 페이지 틀 및 고딕체 디자인 체계 구성 |
| `feat/auth-session` | `d85c069` | feat : 재판 입장 세션과 번호 보관 및 인증 오류 처리 구현 |
| `feat/navbar` | `3f01f62` | feat : 상단 내비게이션과 모바일 메뉴 및 공통 푸터 개편 |
| `feat/public-cases` | `bd511be` | feat : 공개 재판 카드와 검색 및 진행 상태별 목록 구현 |
| `feat/member-account` | `3b0e554` | feat : 기존 회원 로그인과 계정 관리 화면 개편 |
| `feat/case-intake` | `e3c1709` | feat : 회원가입 없는 재판 접수와 PIN 입력 폼 구성 |
| `feat/case-invite` | `8e38d54` | feat : 초대 링크의 피고 참여와 전용 입장번호 발급 연결 |
| `feat/trial-room` | `f6861f7` | feat : 재판 대기실과 입장번호 확인 및 내 사건 목록 구성 |
| `feat/case-entry` | `07a7a60` | feat : 입장번호와 비밀번호로 재입장하는 화면 및 경로 보호 구현 |
| `feat/lawyer-consult` | `18f7623` | feat : 개별 변호사 상담 화면과 SSE 대화 흐름 개편 |
| `feat/statement` | `148d82a` | feat : 진술서 편집과 사실 확인 및 제출 흐름 구성 |
| `feat/courtroom` | `8f45779` | feat : 양측 진술과 변론 및 배심원 방청 화면 구성 |
| `feat/verdict` | `9859c6f` | feat : 판결 주문과 쟁점별 판단 및 항소 화면 개편 |
| `feat/court-records` | `1a3f952` | feat : 판결 기록 검색과 배심원 참여 순위 화면 개편 |
| `feat/community` | `719ece1` | feat : 공지와 게시판 및 문의 공통 화면 개편 |
| `feat/admin` | `064edfc` | feat : 관리자 운영 대시보드와 배치 관리 화면 개편 |
| `feat/sample-trials` | `56f09e6` | feat : 공개 재판과 변론 및 판결 미리보기용 가상 데이터 추가 |
| `feat/home` | `9d98a18` | feat : 큰 저울 모션과 금은빛 문구 및 실버 버튼으로 메인 개편 |
| `feat/frontend-verification` | `4ab4b02` | feat : 화면 회귀와 실제 재판 입장 통합 검증 및 미리보기 기록 추가 |
| `feat/project-docs` | `5fe4441` | feat : 구현 범위와 입장 흐름 및 기능별 커밋 안내 정리 |
| `feat/metal-design` | `aee5dfb` | feat : 녹색과 브러시드 실버 공통 디자인 및 진행 단계 통일 |
| `feat/brand-reflection` | `d4f1382` | feat : 탕탕 로고의 은은한 금속 반사와 공통 내비게이션 개선 |
| `feat/grounded-home` | `15a859a` | feat : 저울 받침을 메인 하단에 고정하고 재판 재입장 안내 개선 |
| `feat/ai-counsel-design` | `980ff82` | feat : AI 변호사 선임 동선과 법률 데이터 준비 상태 및 상담실 디자인 정리 |
| `feat/case-surface-consistency` | `d97c59c` | feat : 공개 법정과 진술서 및 판결 화면의 금속 색상 체계 통일 |
| `feat/case-status-polish` | `0d5a43d` | feat : 사건 제목을 확대하고 재판 단계별 컬러 배지 및 안내 문구 개선 |
| `feat/home-section-slide` | `25530d7` | feat : 법정 배경 위로 공개 재판이 올라오는 섹션 슬라이드와 저울 그림자 구현 |
| `feat/design-verification` | `ff6cfd2` | feat : 금속 디자인과 섹션 슬라이드 화면 검증 기록 정리 |
| `feat/document-simplify` | `fcdfaa5` | feat : 진술서와 판결문의 반복 로고 및 장식 문구 제거 |
| `feat/case-lifecycle-api` | `5764c14` | feat : 상대방 참여 전 재판 삭제와 상호 동의 종료 및 기록 보호 구현 |
| `feat/standalone-consult-api` | `1971452` | feat : 재판 없이 비공개 AI 상담과 입장번호 재접속 및 상담 종료 구현 |
| `feat/case-lifecycle-controls` | `f7b983f` | feat : 재판 삭제와 종료 요청 및 상대방 동의 관리 버튼 연결 |
| `feat/standalone-consult-ui` | `dbfe9bb` | feat : 재판 없는 AI 상담 화면과 상담 기록 재입장 및 종료 흐름 추가 |
| `feat/recent-public-cases` | `994f9a3` | feat : 최근 공개 재판에 종료된 판결을 함께 표시하고 상태 배지를 단순화 |
| `feat/case-readability` | `59530e9` | feat : 상담실과 사건 상세 및 문서의 글자 크기와 강조 체계 개선 |
| `feat/feature-flow-verification` | `74389c9` | feat : 상담과 재판 관리의 실제 API 및 브라우저 검증과 마스터 모션 분석 기록 |
| `feat/gitlab-delivery` | `20b80b0` | 원본 이력 복원과 기능별 브랜치 전달 안내 |
| `feat/interface-motion` | `01a1163` | feat : 금속 의사봉 로고와 버튼 반사광 및 공통 화면 등장 모션 적용 |
| `feat/courtroom-motion` | `cd6257b` | feat : 양측 VS 대립 구도와 법정 상담 및 판결 화면의 순차 모션 연결 |
| `feat/motion-verification` | 이 기록이 포함된 커밋 | 모션의 브라우저·모바일 검증과 화면 기록 |
| `feat/frontend-integration` | 최종 HEAD | 전체 기능을 포함한 통합 확인 브랜치 |
| `feat/frontend-vercel-cicd` | 배포 준비 브랜치 HEAD | feat : 프런트 Vercel 배포와 GitLab 검증·자동 배포 파이프라인 구성 |
| `feat/frontend-deployment-release` | 이 기록이 포함된 커밋 | feat : Vercel 프런트 공개 주소와 프로덕션 배포 검증 기록 |

## 미리보기와 검증

- [개편 프런트](http://127.0.0.1:5173/), [예시 법정](http://127.0.0.1:5173/cases/900004), [예시 판결문](http://127.0.0.1:5173/cases/900001/verdict)
- [마스터 원본 프런트](http://127.0.0.1:5174/) — 별도 worktree에서 원본 코드를 실행한다. 두 프런트는 로컬 미리보기 백엔드를 공유한다.
- [현재 구현](frontend-implementation.md), [상담·재판 관리 API와 검증](consultation-and-lifecycle.md), [마스터 모션 분석](master-motion-review.md), [개편 UI에 적용한 모션](interface-motion.md)

로컬 서버가 실행 중이어야 한다. 최신 통합 미리보기는 5175 포트에서 별도 API·DB로 확인했다. 공식 법령 검색·문서 인용은 마스터 RAG와 통합했으며, 공식 판례 수집과 에이전트 확장은 후속 범위다. 현재 검증 환경의 AI 모델은 꺼져 있다.

```sh
git switch feat/frontend-integration
git log --oneline --decorate
git show feat/case-lifecycle-api --stat
git show feat/standalone-consult-api --stat
```

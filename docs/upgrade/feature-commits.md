# 기능별 브랜치와 커밋

2026-12-11. 현재 작업물은 `feat/frontend-integration`에 모두 포함된다. 기능 구현·데이터·검증·문서를 **23개의 `feat : 한글 설명` 커밋**으로 나누고 각 커밋을 가리키는 `feat/…` 브랜치를 만들었다. 통합 브랜치는 마지막 문서 커밋과 같은 위치다.

## 기준 이력

전달받은 폴더에는 `.git`이 없었다. 다운로드한 원본 ZIP을 별도 임시 폴더에 풀어 기준 스냅샷을 커밋했고, 작업 폴더의 파일을 덮어쓰지 않고 변경분만 기능별로 추가했다.

- 로컬 `main`: `eefa079` — `chore : 제공된 프로젝트 원본 기준점 저장`
- ZIP 주석의 원본 리비전: `c8fc4833fb3b47b3e8a3c7e4c43ad814ee873086`
- **원격 GitLab의 전체 이력을 복원한 저장소는 아니다.** 원격 인증 후 실제 이력을 가져와야 원격 기준으로 리베이스·통합할 수 있다. 이 상태로 원격 기본 브랜치를 강제 푸시하지 않는다.
- 로컬 변경만 커밋했으며 원격 추가·푸시와 토큰 발급은 하지 않았다. GitLab 방문이 `project.ssafy.com` 로그인으로 이동할 때 브라우저 자동 승인 검토가 해당 origin 접근을 거절했다. 로컬 커밋은 인증 없이 완료했다.

## 브랜치 구조

의존하는 공통 기능이 먼저 오도록 이전 브랜치를 순서대로 이어받았다. 각 브랜치의 **마지막 한 커밋**이 그 기능에 해당한다. 모든 브랜치가 원본에서 각각 갈라져 있는 구성은 아니다.

| 브랜치 | 부모 브랜치 | 커밋 | 내용 |
|---|---|---|---|
| `feat/case-access-api` | `main` | `24bc0f9` | feat : 이메일 없는 재판 입장번호와 4자리 비밀번호 인증 구현 |
| `feat/private-case-access` | `feat/case-access-api` | `18b5234` | feat : 비공개 재판 기록의 당사자 권한과 공개 검색 범위 적용 |
| `feat/courtroom-assets` | `feat/private-case-access` | `af7e287` | feat : 법정 배경과 투명 은색 저울 이미지 추가 |
| `feat/design-system` | `feat/courtroom-assets` | `a9b88b4` | feat : 공통 버튼과 페이지 틀 및 고딕체 디자인 체계 구성 |
| `feat/auth-session` | `feat/design-system` | `d06719e` | feat : 재판 입장 세션과 번호 보관 및 인증 오류 처리 구현 |
| `feat/navbar` | `feat/auth-session` | `3bf137e` | feat : 상단 내비게이션과 모바일 메뉴 및 공통 푸터 개편 |
| `feat/public-cases` | `feat/navbar` | `46a0e3c` | feat : 공개 재판 카드와 검색 및 진행 상태별 목록 구현 |
| `feat/member-account` | `feat/public-cases` | `7f718fa` | feat : 기존 회원 로그인과 계정 관리 화면 개편 |
| `feat/case-intake` | `feat/member-account` | `83a770f` | feat : 회원가입 없는 재판 접수와 PIN 입력 폼 구성 |
| `feat/case-invite` | `feat/case-intake` | `63b5431` | feat : 초대 링크의 피고 참여와 전용 입장번호 발급 연결 |
| `feat/trial-room` | `feat/case-invite` | `99ce342` | feat : 재판 대기실과 입장번호 확인 및 내 사건 목록 구성 |
| `feat/case-entry` | `feat/trial-room` | `cee81cc` | feat : 입장번호와 비밀번호로 재입장하는 화면 및 경로 보호 구현 |
| `feat/lawyer-consult` | `feat/case-entry` | `b039e02` | feat : 개별 변호사 상담 화면과 SSE 대화 흐름 개편 |
| `feat/statement` | `feat/lawyer-consult` | `f5fbde9` | feat : 진술서 편집과 사실 확인 및 제출 흐름 구성 |
| `feat/courtroom` | `feat/statement` | `2c4ebf3` | feat : 양측 진술과 변론 및 배심원 방청 화면 구성 |
| `feat/verdict` | `feat/courtroom` | `77a800a` | feat : 판결 주문과 쟁점별 판단 및 항소 화면 개편 |
| `feat/court-records` | `feat/verdict` | `fae9be7` | feat : 판결 기록 검색과 배심원 참여 순위 화면 개편 |
| `feat/community` | `feat/court-records` | `5f54e5c` | feat : 공지와 게시판 및 문의 공통 화면 개편 |
| `feat/admin` | `feat/community` | `d9b8873` | feat : 관리자 운영 대시보드와 배치 관리 화면 개편 |
| `feat/sample-trials` | `feat/admin` | `5d30a49` | feat : 공개 재판과 변론 및 판결 미리보기용 가상 데이터 추가 |
| `feat/home` | `feat/sample-trials` | `2d7f3ee` | feat : 큰 저울 모션과 금은빛 문구 및 실버 버튼으로 메인 개편 |
| `feat/frontend-verification` | `feat/home` | `2ec2c9d` | feat : 화면 회귀와 실제 재판 입장 통합 검증 및 미리보기 기록 추가 |
| `feat/project-docs` | `feat/frontend-verification` | 이 문서가 포함된 커밋 | feat : 구현 범위와 입장 흐름 및 기능별 커밋 안내 정리 |
| `feat/frontend-integration` | `feat/project-docs`와 같은 위치 | 최종 HEAD | 모든 작업이 포함된 확인용 브랜치 |

## 확인

```sh
git switch feat/frontend-integration
git log --oneline --decorate
git show feat/navbar --stat
git diff feat/navbar^ feat/navbar -- front/src/components/AppHeader.vue
```

화면은 [메인](http://127.0.0.1:5173/), [예시 법정 내부](http://127.0.0.1:5173/cases/900004), [예시 판결문](http://127.0.0.1:5173/cases/900001/verdict)에서 확인한다. 로컬 서버가 실행 중이어야 한다. 실제 사용자 데이터가 아닌 별도 미리보기 DB다.

[현재 구현](frontend-implementation.md), [입장 API와 마이그레이션](case-access.md), [검증 결과](frontend-verification.md)를 함께 참고한다. 공식 법률 검색·인용, 독립 에이전트 확장, 양측 공개 동의는 후속 구현 범위로 남아 있다.

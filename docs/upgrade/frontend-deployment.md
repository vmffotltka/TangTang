# 프런트 Vercel 배포와 GitLab CI/CD

## 현재 배포

- 공개 주소: **[https://tangtang-court.vercel.app](https://tangtang-court.vercel.app)**
- Vercel 프로젝트: `vvineey / tangtang-court` (Hobby)
- 최초 배포: 2026-12-11, 프런트 코드 커밋 `34954e4`
- 최초 배포 URL: [tangtang-court-l73556clm-vvineey.vercel.app](https://tangtang-court-l73556clm-vvineey.vercel.app)
- 로컬에서 빌드 후 `--prebuilt --prod`로 프로덕션에 배포 완료.
- GitLab 자동 배포는 아직 활성화하지 않았습니다. Runner와 CI/CD 변수 연결이 필요합니다.

## 배포 범위

Vue/Vite 프런트만 Vercel에 배포합니다. Spring Boot, MySQL, GMS 호출은 백엔드에 남습니다. SSAFY의 자체 GitLab 저장소를 그대로 사용하며 GitHub 미러는 필요하지 않습니다.

프런트만 배포된 상태에서는 화면과 경로 이동을 확인할 수 있습니다. 재판 생성·입장, 상담, 공개 사건 조회는 공개 백엔드 연결 이후 사용할 수 있습니다. Vercel의 `/api` 경로는 HTML 대신 503과 연결 준비 안내를 반환합니다. 예시 사건을 실제 사건으로 노출하지 않습니다.

## Vercel 프로젝트 설정

`front` 디렉터리에서 CLI로 프로젝트를 연결합니다. 이 방식의 Vercel Root Directory는 `.`으로 두고, 저장소 루트 기준 `front`를 다시 지정하지 않습니다.

| 항목 | 값 |
| --- | --- |
| Framework | Vite |
| Node.js | 24.x |
| Install | `npm ci` |
| Build | `npm run build` |
| Output | `dist` |
| 배포 설정 | `front/vercel.json` |

```bash
cd front
npx vercel@69.0.0 login
npx vercel@69.0.0 link --yes --project tangtang-court --scope vvineey
npx vercel@69.0.0 pull --yes --environment=production
npx vercel@69.0.0 build --prod
npx vercel@69.0.0 deploy --prebuilt --prod
```

`.vercel/project.json`에는 연결된 프로젝트 ID와 조직 ID가 생성됩니다. `.vercel`과 환경 파일은 Git에서 제외합니다. `--prebuilt`로 빌드 결과만 업로드하며 백엔드 소스나 로컬 GMS 설정은 프런트 배포 대상이 아닙니다.

## GitLab 자동 배포

저장소 루트 `.gitlab-ci.yml`에 두 작업이 있습니다.

1. 프런트 변경이 있는 브랜치·MR: 의존성 설치 → 포맷 확인 → 프로덕션 빌드 → 브라우저 계약 테스트.
2. `master` 반영: 검증 성공 후 Vercel 설정 조회 → 프로덕션 빌드 → 결과 업로드.

실제 DB를 변경하는 API 테스트는 이 프런트 파이프라인에서 실행하지 않습니다. 프런트와 CI 파일이 변경되지 않은 푸시에서는 두 작업을 생략합니다. GitLab의 Run pipeline으로 수동 재배포할 수도 있습니다.

Vercel Git 연동 자동 배포는 `git.deploymentEnabled: false`로 꺼 두어 파이프라인과 중복 배포되지 않도록 합니다. 여러 배포가 동시에 실행되지 않도록 `resource_group`을 사용합니다.

GitLab **Settings → CI/CD → Variables**에 다음 값을 등록해야 배포 작업이 생성됩니다.

| 변수 | 값 | 설정 |
| --- | --- | --- |
| `VERCEL_TOKEN` | 배포 계정의 Vercel 액세스 토큰 | Masked, Protected |
| `VERCEL_ORG_ID` | `.vercel/project.json`의 `orgId` | Protected |
| `VERCEL_PROJECT_ID` | 같은 파일의 `projectId` | Protected |

변수가 없으면 검증만 수행합니다. 배포 토큰은 보호된 `master`에서만 사용하며, 기능 브랜치에는 전달하지 않습니다. 토큰이 만료되면 이 변수의 값을 갱신해야 합니다.

### Runner 연결

2026-12-11 확인 시 프로젝트 CI/CD는 활성화되어 있으나 사용 가능한 Runner 목록은 비어 있었습니다. 설정 파일만으로 자동 배포가 실행되지는 않습니다.

학교·팀의 Linux Docker Runner를 이 프로젝트에 연결하고 태그 없는 작업 실행을 허용해야 합니다. `node:24-bookworm` 이미지를 받을 수 있고 GitLab, npm, Playwright 다운로드 서버와 Vercel에 접근할 수 있어야 합니다. Runner가 없으면 작업은 대기 상태로 남습니다. 최초 프런트 배포는 로컬 Vercel CLI로 먼저 진행할 수 있습니다.

## 백엔드를 배포한 뒤

1. Vercel 프로젝트의 Production 환경 변수에 `VITE_API_BASE_URL=https://실제-백엔드-호스트/api`를 설정합니다. `/api`까지 포함하며 HTTPS 주소를 사용합니다.
2. Spring Boot의 `CORS_ORIGINS`에 실제 Vercel 프런트 주소를 등록합니다.
3. 위 CLI 명령의 `pull` → `build --prod` → `deploy --prebuilt --prod`로 다시 배포합니다. CI 연결 이후에는 GitLab `master` 파이프라인으로 실행할 수 있습니다. Vite 환경 변수는 빌드할 때 적용됩니다.
4. 재판 생성·번호/PIN 재입장·상담 SSE를 실제 배포 주소에서 확인합니다.

REST와 상담 SSE는 동일한 `VITE_API_BASE_URL`을 사용합니다. 변수를 생략하면 로컬 개발과 같이 `/api`를 사용합니다. Vercel의 준비 안내 경로는 별도 백엔드 주소로 나가는 요청에는 영향을 주지 않습니다.

`VITE_` 값은 브라우저에서 볼 수 있습니다. GMS 키, DB 비밀번호와 Vercel 토큰을 이 변수에 넣지 않습니다.

## 검증 (2026-12-11)

- 프로덕션 빌드와 Prettier 확인 통과.
- 기존 브라우저 계약 테스트 15개 통과. 실제 DB 변경 없이 테스트 응답으로 확인.
- 별도 API 도메인을 설정한 브라우저에서 REST 4건과 상담 SSE 1건이 같은 API 주소를 사용하고 응답을 표시하는 것 확인. 주소 끝의 `/`도 정상 처리.
- GitLab CI Lint: `valid: true`, 오류·경고 없음.
- Vercel 공식 JSON 스키마의 설정 값 검증 통과.
- Vercel 프로덕션 배포 완료. 로그인하지 않은 요청으로 `/`, `/cases`, `/cases/new`, `/consultations/new`, `/enter`에서 HTTP 200과 SPA 진입 파일 확인.
- `/api/cases` GET과 `/api/access/cases` POST 모두 HTTP 503, JSON 준비 안내, `Cache-Control: no-store` 확인.
- 공개 배포 주소를 Chrome에서 열어 법정 배경·저울·글꼴 표시, 상담 페이지 이동과 새로고침 후 입력 화면 표시 확인.
- GitLab Runner 작업과 자동 배포는 실행하지 않았습니다.

## 공식 문서

- [Vercel의 Self-Managed GitLab Pipeline 안내](https://vercel.com/kb/guide/how-can-i-use-gitlab-pipelines-with-vercel)
- [Vite on Vercel](https://vercel.com/docs/frameworks/frontend/vite)
- [GitLab Runner](https://docs.gitlab.com/ci/runners/)

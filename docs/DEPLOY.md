# CI/CD 와 배포

GitLab 에는 GitHub Actions 와 같은 기능(GitLab CI/CD)이 들어 있습니다. 저장소를 옮길 필요 없이 [.gitlab-ci.yml](../.gitlab-ci.yml) 이 그 설정입니다.

## 무엇이 자동으로 되나

| 작업 | 언제 | 하는 일 | 지금 상태 |
| --- | --- | --- | --- |
| `frontend_verify` | `front/` 가 바뀐 push · MR | 형식 검사, 빌드, 화면 테스트 | Runner 대기 |
| `backend_verify` | `back/` 가 바뀐 push · MR | 단위 테스트 (DB · AI 키 불필요) | Runner 대기 |
| `frontend_deploy` | `master` 에 합쳐질 때 | Vercel 에 배포 | Runner 와 `VERCEL_*` 변수 대기 |

설정은 되어 있지만 **실제로 실행해 줄 컴퓨터(Runner)가 연결되지 않아** 파이프라인이 돌지 않습니다. 그래서 push 해도 아직 Vercel 에 자동 반영되지 않습니다.

## 켜는 방법

1. GitLab 프로젝트 → Settings → CI/CD → Runners 에서 프로젝트 Runner 를 만들고 토큰을 받습니다. 만들 때 "Run untagged jobs" 를 켭니다.
2. Docker 가 있는 컴퓨터에 GitLab Runner 를 설치하고 그 토큰으로 [등록](https://docs.gitlab.com/runner/register)합니다. 실행 방식은 `docker` 를 고릅니다.
3. Settings → CI/CD → Variables 에 `VERCEL_TOKEN`, `VERCEL_ORG_ID`, `VERCEL_PROJECT_ID` 를 Protected 로 넣고, 토큰은 Masked 로 둡니다.

Runner 는 저장소에 올라온 코드를 그 컴퓨터에서 실행합니다. 개인 PC 보다 배포 서버나 공용 장비가 낫습니다.

## 백엔드 배포

서버 한 대에 [deploy/compose.yml](../deploy/compose.yml) 로 백엔드 · MySQL · HTTPS 를 함께 띄웁니다. 이 구성은 아직 실제 서버에서 실행해 보지 않았습니다.

```sh
cd deploy
cp .env.example .env    # 값 채우기 (.env 는 커밋되지 않습니다)
docker compose up -d --build
```

- `API_DOMAIN` 은 서버 IP 를 가리키는 도메인입니다. 인증서는 Caddy 가 자동으로 받습니다.
- 서버가 뜨면 Vercel 환경 변수 `VITE_API_BASE_URL=https://<API_DOMAIN>/api` 를 넣고 프런트를 다시 배포합니다.
- DB 는 빈 상태로 시작합니다. 데모 계정이 든 `data.sql` 은 비밀번호가 공개되어 있으니 공개 서버에 넣지 않습니다.
- GMS 와 국가법령정보 API 를 그 서버 IP 에서 호출할 수 있는지 먼저 확인합니다.

## 비용 (2026-12 조사)

| 방법 | 비용 | 주의 |
| --- | --- | --- |
| SSAFY 에서 받은 서버가 있으면 그 서버 | 0원 | 가장 간단합니다. 지급 여부와 기간을 먼저 확인하세요 |
| [Oracle Cloud Always Free](https://docs.oracle.com/en-us/iaas/Content/FreeTier/resourceref.htm) | 0원 | [2026년에 무료 한도가 줄었고](https://infoq.com/news/2026/07/oracle-cloud-free-tier-limits/) 자리가 없어 생성이 안 될 때가 많으며, 오래 쉬는 서버는 회수될 수 있습니다 |
| [Render 무료](https://render.com/articles/platforms-with-a-real-free-tier-for-developers-in-2026) | 0원 | 약 15분 쉬면 잠들고 MySQL 이 없습니다. 상시 서비스에는 맞지 않습니다 |
| 발표 때만 내 PC + [Cloudflare Quick Tunnel](https://developers.cloudflare.com/tunnel/get-started/quick-tunnels/) | 0원 | 시험용이고 SSE 를 지원하지 않아 AI 상담의 실시간 답변이 안 됩니다 |

## 동시에 여러 재판

재판은 사건마다 따로 진행됩니다. 동시에 처리하는 수는 `application.properties` 의 `court.async.*` 로 정합니다.

같은 PC 에서 AI 응답을 3초로 고정한 가짜 서버로 재판 20건을 한꺼번에 진행해 비교했습니다.

| 항목 | 이전 | 이후 |
| --- | --- | --- |
| 3라운드까지 끝난 재판 | 16 / 20 | 20 / 20 |
| 끝날 때까지 (중앙값) | 73.7초 | 38.7초 |
| 변론이 도는 동안 AI 상담 응답 (중앙값) | 39.1초 | 3.5초 |
| 진술서 생성 중 다른 사용자의 목록 열기 (최대) | 15.8초 | 0.1초 |
| 서버 오류 로그 | 462줄 | 0줄 |

실제 운영에서는 GMS 의 호출 한도가 먼저 걸릴 수 있습니다. 이때는 `court.async.debate-threads` 를 줄입니다. 서버는 한 대 기준입니다. 여러 대로 늘리려면 로그아웃 토큰과 "변론 생성 중" 표시를 공용 저장소로 옮겨야 합니다.

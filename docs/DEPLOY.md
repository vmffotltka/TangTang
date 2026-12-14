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

## 서버 없이 최소 비용으로 (2026-12 조사)

화면은 지금처럼 Vercel 에 두고, 백엔드와 DB 를 어디에서 돌릴지만 정하면 됩니다.

| 상황 | 방법 | 비용 | 알아둘 점 |
| --- | --- | --- | --- |
| **시연 · 발표할 때만** (추천) | 내 PC + [Tailscale Funnel](https://tailscale.com/kb/1223/funnel) | 0원 | PC 가 켜져 있는 동안만 열립니다. 주소가 고정되고 HTTPS 가 자동입니다. 베타 기능이고 속도 제한이 있습니다 |
| **약 3개월 계속 켜 두기** | [Google Cloud 체험](https://docs.cloud.google.com/free/docs/free-cloud-features) + `deploy/compose.yml` | $300 크레딧 안에서 0원 | 90일입니다. 카드 등록이 필요하지만 직접 유료로 바꾸지 않으면 청구되지 않습니다. 끝나면 서버가 꺼지고 30일 뒤 삭제됩니다 |
| **기간 제한 없이 켜 두기** | [Oracle Cloud Always Free](https://docs.oracle.com/en-us/iaas/Content/FreeTier/resourceref.htm) + `deploy/compose.yml` | 0원 | 2 OCPU · 12GB 로 충분합니다. 자리가 없어 서버 생성이 안 될 수 있고, 7일 동안 거의 쓰지 않으면 회수될 수 있습니다 |

맞지 않았던 방법:

- [Cloudflare Quick Tunnel](https://developers.cloudflare.com/cloudflare-one/connections/connect-networks/do-more-with-tunnels/trycloudflare/): SSE 를 지원하지 않아 AI 상담의 실시간 답변이 안 되고, 켤 때마다 주소가 바뀝니다.
- Cloud Run 처럼 요청이 없으면 꺼지는 서비스: 변론은 요청이 끝난 뒤에도 뒤에서 만들어지므로 [최소 한 대를 계속 켜 두어야](https://docs.cloud.google.com/run/docs/about-instance-autoscaling) 해서 무료 한도를 넘습니다.
- [Aiven 무료 MySQL](https://aiven.io/docs/products/mysql/concepts/mysql-free-tier): 2026-12-21 에 종료됩니다.

### 내 PC 로 시연하기

아직 실제로 연결해 보지 않은 절차입니다. 발표 전에 한 번 끝까지 해 보세요.

1. [Tailscale](https://tailscale.com/download) 을 설치하고 로그인합니다. (무료, 비상업용)
2. 시연용 설정으로 백엔드를 켭니다. 주소가 인터넷에 공개되므로 **아래 두 값은 꼭 지정합니다.** `JWT_SECRET` 을 빼면 저장소에 공개된 개발용 기본값이 쓰여 누구나 관리자인 척할 수 있습니다.

   ```powershell
   $env:JWT_SECRET = "32자 이상의 임의 문자열"
   $env:CORS_ORIGINS = "https://tangtang-court.vercel.app"
   java -jar target/court.jar
   ```

3. 다른 창에서 `tailscale funnel 8080` 을 실행하면 `https://<PC이름>.<tailnet>.ts.net` 주소가 나옵니다.
4. Vercel 환경 변수 `VITE_API_BASE_URL` 에 `https://<그 주소>/api` 를 넣고 한 번 다시 배포합니다. 주소가 고정이라 다음부터는 2 · 3 번만 하면 됩니다.
5. 시연이 끝나면 3 번 창을 닫습니다.

데모 계정의 비밀번호는 저장소에 공개되어 있습니다. 공개하기 전에 관리자 계정 비밀번호를 바꾸거나 빈 DB 를 쓰세요.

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

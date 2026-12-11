# 이메일 없는 재판 입장

재판을 만들 때 원고, 초대 링크를 수락할 때 피고에게 **서로 다른 입장번호 10자리**를 발급한다. 각자가 설정한 **숫자 4자리 PIN**과 함께 `/enter`에서 자기 역할로 돌아온다. 공동 사건번호(`2026가소…`)와 개인 입장번호는 서로 다른 값이다. 이메일은 수집하지 않는다.

## 저장과 인증

- `member.account_type=GUEST`, `email=NULL`. 재판·역할별 회원 식별자를 두어 기존 상담·진술서 권한 검사를 재사용한다.
- `case_access`에 무작위 입장번호, 사건·역할·회원 연결, PIN 해시와 실패 횟수·잠금 시각을 저장한다. 역할별 유일 제약을 둔다.
- PIN은 입장번호와 서버 pepper를 HMAC-SHA256으로 결합한 다음 BCrypt로 저장한다. pepper 기본값은 `jwt.secret`; 운영에서는 `court.access.pin-pepper`를 별도 비밀값으로 공급한다. 바꾸면 기존 PIN 검증이 불가능해지므로 지속 보관한다.
- 로그인 시 행 잠금으로 동시 시도를 직렬화한다. 5회 실패하면 5분 잠금. 인증 실패도 실패 횟수가 커밋되도록 처리한다. 성공하거나 잠금이 만료되면 새 시도 구간이 시작된다.
- 게스트 닉네임에 개인 입장번호를 포함하지 않는다. JWT·입장번호만 브라우저에 보관하며 PIN은 저장하지 않는다.
- 초대 경쟁은 한 피고만 수락하게 하고, 실패한 참여의 회원·자격 생성은 같은 트랜잭션에서 롤백한다.

## API

| API | 입력 | 결과 |
|---|---|---|
| `POST /api/access/cases` | title, category, summary, pin | 원고 토큰·회원·사건·입장번호 |
| `POST /api/access/invites/:code` | pin | 피고 토큰·회원·사건·입장번호 |
| `POST /api/access/login` | entryNumber, pin | 해당 당사자 세션 |
| `GET /api/access/me` | Bearer token | 본인의 번호·사건 ID·역할 |

## 기존 DB 적용

신규 DB는 `back/db/schema.sql`, 기존 DB는 선택한 데이터베이스에 `back/db/migrations/20261211_case_access.sql`을 **한 번** 적용한다. 신규 스키마 파일은 DROP을 포함하므로 기존 DB에 실행하지 않는다. 이 작업에서는 기존 로컬 DB를 변경하지 않고 별도 데이터 디렉터리와 포트 33317에 MySQL을 띄워 검증했다.

## 범위

`PRIVATE` 기록은 당사자·관리자만 읽으며, 공개 목록·랭킹·유사 판례·새 주간 자료에서 제외한다. 개인 상담은 원고·피고 각각의 기존 side 검사를 사용한다. 이미 만들어진 주간 PDF를 소급해서 수정하지는 않는다. 양측 공개 동의와 PIN 분실 복구는 별도 기능이다. 기존 이메일 회원과 관리자 인증은 유지한다.

## 검증 실행

```sh
cd back
JAVA_HOME=/path/to/jdk17 sh ./mvnw test
python3 scripts/verify-case-access.py http://127.0.0.1:8080
cd ../front
LIVE_API=1 npm run test:e2e
```

통합 스크립트는 로컬 주소만 허용하고 검증용 비공개 사건을 생성한다. 새로 만든 전용 DB에서 실행한다. 예시 공개 사건 4개는 `back/db/preview-data.sql`이며 양측 진술, 변론, 예시 판결문을 포함한다. 실제 법률 자료를 인용하거나 모델이 생성한 판결로 표시하지 않는다.

-- =====================================================================
-- EnjoyTrip DB PJT - 스키마 (DDL)
--
-- 실행 순서: schema.sql → data-init.sql → data-dummy.sql  (한 번에: db/enjoytrip.sql)
-- enjoytrip 데이터베이스를 새로 만듭니다. 기존 enjoytrip DB 는 지워집니다.
-- 앱이 접속할 ssafy 계정이 없거나 enjoytrip 권한이 없으면 먼저 root 로 db/create-user.sql 을 실행하세요.
--
-- 이름 규칙
--   PK: PRIMARY KEY / FK: fk_{테이블}_{참조} / UNIQUE: uk_{테이블}_{컬럼} / INDEX: idx_{테이블}_{용도} / CHECK: ck_{테이블}_{규칙}
-- 지역 코드는 TourAPI KorService2 의 법정동 코드(lDongRegnCd 2자리 / lDongSignguCd 3자리)를 그대로 씁니다.
-- 좌표 CHECK 범위(위도 33~39, 경도 124~132)는 GeoUtil.inKorea() 와 같습니다.
-- =====================================================================

SET NAMES utf8mb4;

DROP DATABASE IF EXISTS enjoytrip;
CREATE DATABASE enjoytrip DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci;

USE enjoytrip;

-- =====================================================================
-- 1. 코드 (참조) 테이블
-- =====================================================================

CREATE TABLE sido (
  sido_code  VARCHAR(2)       NOT NULL COMMENT '법정동 시도 코드',
  sido_name  VARCHAR(20)      NOT NULL COMMENT '시도 이름 (서울, 부산 …)',
  sort_order TINYINT UNSIGNED NOT NULL COMMENT '화면 표시 순서',
  PRIMARY KEY (sido_code),
  UNIQUE KEY uk_sido_name (sido_name)
) COMMENT '시도';

CREATE TABLE gugun (
  sido_code  VARCHAR(2)  NOT NULL,
  gugun_code VARCHAR(3)  NOT NULL COMMENT '법정동 시군구 코드 (시도 안에서만 유일)',
  gugun_name VARCHAR(30) NOT NULL,
  PRIMARY KEY (sido_code, gugun_code),
  CONSTRAINT fk_gugun_sido FOREIGN KEY (sido_code) REFERENCES sido (sido_code) ON UPDATE CASCADE
) COMMENT '구군 (시도 + 구군 코드가 함께 식별자)';

CREATE TABLE content_type (
  content_type_id   INT         NOT NULL COMMENT 'TourAPI contenttypeid',
  content_type_name VARCHAR(20) NOT NULL,
  PRIMARY KEY (content_type_id),
  UNIQUE KEY uk_content_type_name (content_type_name)
) COMMENT '관광지 콘텐츠 유형 (F102, F103)';

CREATE TABLE ev_charger_type (
  chger_type VARCHAR(2)  NOT NULL COMMENT '환경공단 충전기 타입 코드',
  type_name  VARCHAR(30) NOT NULL,
  PRIMARY KEY (chger_type)
) COMMENT '전기차 충전기 타입 (F114)';

CREATE TABLE ev_charger_status (
  stat      VARCHAR(1)  NOT NULL COMMENT '환경공단 충전기 상태 코드',
  stat_name VARCHAR(10) NOT NULL,
  PRIMARY KEY (stat)
) COMMENT '전기차 충전기 상태 (F114) - 2 = 충전대기(사용 가능)';

-- =====================================================================
-- 2. 회원 (F107, F108)
-- =====================================================================

CREATE TABLE members (
  member_id       VARCHAR(20)  NOT NULL,
  member_name     VARCHAR(30)  NOT NULL,
  member_password VARCHAR(200) NOT NULL COMMENT 'PBKDF2 해시 (pbkdf2$반복횟수$salt$hash) - 평문 저장 안 함',
  email_id        VARCHAR(50)  NOT NULL,
  email_domain    VARCHAR(30)  NOT NULL,
  sido_code       VARCHAR(2)   NOT NULL,
  gugun_code      VARCHAR(3)   NULL     COMMENT '선택 입력',
  role            ENUM('user', 'admin') NOT NULL DEFAULT 'user',
  join_date       DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (member_id),
  CONSTRAINT fk_members_sido  FOREIGN KEY (sido_code) REFERENCES sido (sido_code),
  -- gugun_code 가 NULL 이면 검사하지 않음 (복합 FK)
  CONSTRAINT fk_members_gugun FOREIGN KEY (sido_code, gugun_code) REFERENCES gugun (sido_code, gugun_code),
  CONSTRAINT ck_members_id CHECK (REGEXP_LIKE(member_id, '^[a-z0-9]{4,12}$', 'c'))
) COMMENT '회원';

-- 로그인 유지용 Refresh Token (JWT 인증, F108) - 토큰 원문은 저장하지 않고 SHA-256 해시만 저장
CREATE TABLE refresh_token (
  token_hash   CHAR(64)     NOT NULL COMMENT 'SHA-256(토큰) 16진수',
  member_id    VARCHAR(20)  NOT NULL,
  expires_at   DATETIME     NOT NULL,
  created_at   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (token_hash),
  KEY idx_refresh_token_member (member_id),
  CONSTRAINT fk_refresh_token_member FOREIGN KEY (member_id) REFERENCES members (member_id) ON DELETE CASCADE
) COMMENT 'Refresh Token (기기별 로그인 유지)';

-- =====================================================================
-- 3. 커뮤니티 - 여행정보공유(board, F110) · 공지사항(notice, F109) · QnA(qna) · 댓글 · QnA 답변
-- =====================================================================

CREATE TABLE board (
  article_no    INT          NOT NULL AUTO_INCREMENT,
  board_type    ENUM('board', 'notice', 'qna') NOT NULL DEFAULT 'board' COMMENT 'board = 여행정보공유, notice = 공지사항, qna = QnA',
  member_id     VARCHAR(20)  NOT NULL,
  subject       VARCHAR(100) NOT NULL,
  content       TEXT         NOT NULL,
  hit           INT          NOT NULL DEFAULT 0,
  secret        TINYINT(1)   NOT NULL DEFAULT 0 COMMENT 'QnA 비밀글 (작성자 · 관리자만 열람)',
  register_time DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (article_no),
  KEY idx_board_type (board_type, article_no) COMMENT '게시판별 최신순 목록',
  KEY idx_board_member (member_id),
  CONSTRAINT fk_board_member FOREIGN KEY (member_id) REFERENCES members (member_id) ON DELETE CASCADE,
  CONSTRAINT ck_board_hit  CHECK (hit >= 0),
  CONSTRAINT ck_board_time CHECK (update_time >= register_time)
) COMMENT '게시글 (공유게시판 + 공지사항 + QnA)';

CREATE TABLE board_comment (
  comment_id    INT          NOT NULL AUTO_INCREMENT,
  article_no    INT          NOT NULL,
  member_id     VARCHAR(20)  NOT NULL,
  content       VARCHAR(500) NOT NULL,
  register_time DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (comment_id),
  KEY idx_comment_article (article_no, comment_id) COMMENT '글별 댓글 (작성순)',
  KEY idx_comment_member (member_id),
  CONSTRAINT fk_comment_board  FOREIGN KEY (article_no) REFERENCES board (article_no) ON DELETE CASCADE,
  CONSTRAINT fk_comment_member FOREIGN KEY (member_id) REFERENCES members (member_id) ON DELETE CASCADE
) COMMENT '게시글 댓글';

-- QnA 질문 하나에 관리자 답변 하나 (답변이 있으면 '답변 완료')
CREATE TABLE qna_answer (
  article_no    INT          NOT NULL,
  member_id     VARCHAR(20)  NOT NULL COMMENT '답변한 관리자',
  content       TEXT         NOT NULL,
  register_time DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  update_time   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (article_no),
  KEY idx_qna_answer_member (member_id),
  CONSTRAINT fk_qna_answer_board  FOREIGN KEY (article_no) REFERENCES board (article_no) ON DELETE CASCADE,
  CONSTRAINT fk_qna_answer_member FOREIGN KEY (member_id) REFERENCES members (member_id) ON DELETE CASCADE
) COMMENT 'QnA 답변';

-- =====================================================================
-- 4. 관광지 (F101 ~ F103, F112)
-- TourAPI 로 수집한 관광지(source = TOUR_API)와 관리자가 직접 등록한 관광지(source = ADMIN)
-- =====================================================================

CREATE TABLE attraction (
  content_id        VARCHAR(20)    NOT NULL COMMENT 'TourAPI contentid, 관리자 등록은 A + 번호',
  content_type_id   INT            NOT NULL,
  title             VARCHAR(200)   NOT NULL,
  addr              VARCHAR(300)   NOT NULL DEFAULT '',
  zipcode           VARCHAR(10)    NOT NULL DEFAULT '',
  tel               VARCHAR(100)   NOT NULL DEFAULT '',
  first_image       VARCHAR(500)   NOT NULL DEFAULT '' COMMENT '대표 사진 URL',
  latitude          DECIMAL(13,10) NOT NULL,
  longitude         DECIMAL(13,10) NOT NULL,
  sido_code         VARCHAR(2)     NULL     COMMENT '여행코스 등 지역 코드가 없는 관광지는 NULL',
  gugun_code        VARCHAR(3)     NULL,
  overview          TEXT           NULL     COMMENT '소개 (상세 조회 때 TourAPI 에서 채움, 관리자 등록은 직접 입력)',
  homepage          VARCHAR(500)   NOT NULL DEFAULT '',
  source            ENUM('TOUR_API', 'ADMIN') NOT NULL DEFAULT 'TOUR_API',
  member_id         VARCHAR(20)    NULL     COMMENT '등록한 관리자 (source = ADMIN)',
  detail_updated_at DATETIME       NULL     COMMENT '소개·사진을 TourAPI 에서 마지막으로 받은 시각 (NULL = 아직 안 받음)',
  created_at        DATETIME       NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at        DATETIME       NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (content_id),
  KEY idx_attraction_region   (sido_code, gugun_code, content_type_id, title) COMMENT '지역·유형별 이름순 조회 (F101~F103)',
  KEY idx_attraction_type     (content_type_id),
  KEY idx_attraction_location (latitude, longitude) COMMENT '좌표 범위(사각형) 조회',
  KEY idx_attraction_source   (source, created_at),
  CONSTRAINT fk_attraction_type   FOREIGN KEY (content_type_id) REFERENCES content_type (content_type_id),
  CONSTRAINT fk_attraction_sido   FOREIGN KEY (sido_code) REFERENCES sido (sido_code),
  CONSTRAINT fk_attraction_gugun  FOREIGN KEY (sido_code, gugun_code) REFERENCES gugun (sido_code, gugun_code),
  CONSTRAINT fk_attraction_member FOREIGN KEY (member_id) REFERENCES members (member_id) ON DELETE SET NULL,
  CONSTRAINT ck_attraction_location CHECK (latitude BETWEEN 33 AND 39 AND longitude BETWEEN 124 AND 132),
  CONSTRAINT ck_attraction_admin_id CHECK (source = 'TOUR_API' OR content_id LIKE 'A%')
) COMMENT '관광지';

CREATE TABLE attraction_image (
  content_id VARCHAR(20)      NOT NULL,
  seq        TINYINT UNSIGNED NOT NULL COMMENT '표시 순서 (1 = 대표 사진)',
  image_url  VARCHAR(500)     NOT NULL,
  PRIMARY KEY (content_id, seq),
  CONSTRAINT fk_image_attraction FOREIGN KEY (content_id) REFERENCES attraction (content_id) ON DELETE CASCADE,
  CONSTRAINT ck_image_seq CHECK (seq >= 1)
) COMMENT '관광지 사진 (F112) - TourAPI detailImage2';

CREATE TABLE attraction_collect_log (
  sido_code       VARCHAR(2) NOT NULL,
  gugun_code      VARCHAR(3) NOT NULL DEFAULT '' COMMENT '빈 값 = 시도 전체',
  content_type_id INT        NOT NULL DEFAULT 0  COMMENT '0 = 전체 유형',
  total_count     INT        NOT NULL COMMENT 'TourAPI 가 알려준 전체 건수',
  collected_at    DATETIME   NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (sido_code, gugun_code, content_type_id),
  CONSTRAINT fk_collect_log_sido FOREIGN KEY (sido_code) REFERENCES sido (sido_code),
  CONSTRAINT ck_collect_log_count CHECK (total_count >= 0)
) COMMENT '관광지 수집 기록 - 같은 조건은 7일 동안 다시 수집하지 않음';

-- =====================================================================
-- 5. 여행계획 (F104)
-- =====================================================================

CREATE TABLE trip_plan (
  plan_id        INT           NOT NULL AUTO_INCREMENT,
  member_id      VARCHAR(20)   NOT NULL,
  title          VARCHAR(50)   NOT NULL,
  start_date     DATE          NOT NULL,
  end_date       DATE          NOT NULL,
  budget         INT           NOT NULL DEFAULT 0 COMMENT '예상 경비 (원)',
  memo           VARCHAR(1000) NOT NULL DEFAULT '' COMMENT '상세 계획',
  total_distance INT           NOT NULL DEFAULT 0 COMMENT '여행지 순서대로 직선거리 합 (m, 서버 계산)',
  created_at     DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at     DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (plan_id),
  KEY idx_plan_member (member_id, updated_at) COMMENT '내 계획 최근 수정순',
  CONSTRAINT fk_plan_member FOREIGN KEY (member_id) REFERENCES members (member_id) ON DELETE CASCADE,
  CONSTRAINT ck_plan_period   CHECK (end_date >= start_date AND DATEDIFF(end_date, start_date) < 30),
  CONSTRAINT ck_plan_budget   CHECK (budget >= 0),
  CONSTRAINT ck_plan_distance CHECK (total_distance >= 0)
) COMMENT '여행계획';

-- 관광지 정보(이름·주소·좌표)는 attraction 에만 두고 여기서는 참조만 합니다. (3정규형)
CREATE TABLE trip_plan_place (
  plan_id    INT         NOT NULL,
  seq        INT         NOT NULL COMMENT '동선 순서 (1부터)',
  content_id VARCHAR(20) NOT NULL,
  day        INT         NOT NULL DEFAULT 1 COMMENT '방문 일차',
  PRIMARY KEY (plan_id, seq),
  UNIQUE KEY uk_place_plan_attraction (plan_id, content_id) COMMENT '한 계획에 같은 관광지는 한 번만',
  KEY idx_place_attraction (content_id),
  CONSTRAINT fk_place_plan       FOREIGN KEY (plan_id) REFERENCES trip_plan (plan_id) ON DELETE CASCADE,
  CONSTRAINT fk_place_attraction FOREIGN KEY (content_id) REFERENCES attraction (content_id),
  CONSTRAINT ck_place_seq CHECK (seq >= 1),
  CONSTRAINT ck_place_day CHECK (day BETWEEN 1 AND 30)
) COMMENT '여행계획의 여행지 (동선)';

-- =====================================================================
-- 6. 핫플레이스 (F105) - 사진 파일은 upload.dir 에 두고 파일 이름만 저장
-- =====================================================================

CREATE TABLE hotplace (
  hotplace_id INT            NOT NULL AUTO_INCREMENT,
  member_id   VARCHAR(20)    NOT NULL,
  name        VARCHAR(50)    NOT NULL,
  visit_date  DATE           NOT NULL,
  place_type  VARCHAR(20)    NOT NULL,
  description VARCHAR(500)   NOT NULL,
  image_file  VARCHAR(100)   NOT NULL COMMENT 'UUID.확장자 (서버 폴더의 파일 이름)',
  latitude    DECIMAL(13,10) NOT NULL,
  longitude   DECIMAL(13,10) NOT NULL,
  road_addr   VARCHAR(300)   NOT NULL DEFAULT '',
  jibun_addr  VARCHAR(300)   NOT NULL DEFAULT '',
  created_at  DATETIME       NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (hotplace_id),
  UNIQUE KEY uk_hotplace_image (image_file),
  KEY idx_hotplace_member (member_id),
  KEY idx_hotplace_created (created_at),
  CONSTRAINT fk_hotplace_member FOREIGN KEY (member_id) REFERENCES members (member_id) ON DELETE CASCADE,
  CONSTRAINT ck_hotplace_type CHECK (place_type IN ('관광지', '문화시설', '행사/공연/축제', '레포츠', '숙박', '쇼핑', '음식점', '기타')),
  CONSTRAINT ck_hotplace_location CHECK (latitude BETWEEN 33 AND 39 AND longitude BETWEEN 124 AND 132)
) COMMENT '회원 핫플레이스';

-- =====================================================================
-- 7. 관광지 뉴스 (F106) - 크롤링 결과
-- =====================================================================

CREATE TABLE news (
  news_id      INT           NOT NULL AUTO_INCREMENT,
  title        VARCHAR(300)  NOT NULL,
  summary      VARCHAR(1000) NOT NULL DEFAULT '',
  source       VARCHAR(100)  NOT NULL DEFAULT '' COMMENT '언론사 도메인',
  url          VARCHAR(500)  NOT NULL,
  sido_code    VARCHAR(2)    NOT NULL COMMENT '기사 지역',
  publish_date DATE          NULL,
  collected_at DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (news_id),
  UNIQUE KEY uk_news_url (url) COMMENT '같은 기사는 한 번만 저장',
  KEY idx_news_region  (sido_code, publish_date),
  KEY idx_news_publish (publish_date),
  CONSTRAINT fk_news_sido FOREIGN KEY (sido_code) REFERENCES sido (sido_code)
) COMMENT '관광지 뉴스';

-- =====================================================================
-- 8. 전기차 충전소 (F114) - 한국환경공단 충전소 정보
-- 충전소 위치는 거의 바뀌지 않고 충전 상태만 자주 바뀌므로, 구군 단위로 3분이 지나면 다시 받아 갱신합니다.
-- =====================================================================

CREATE TABLE ev_charger_station (
  stat_id      VARCHAR(20)    NOT NULL COMMENT '충전소 ID',
  stat_nm      VARCHAR(100)   NOT NULL,
  addr         VARCHAR(300)   NOT NULL DEFAULT '',
  location     VARCHAR(300)   NOT NULL DEFAULT '' COMMENT '상세 위치',
  latitude     DECIMAL(13,10) NOT NULL,
  longitude    DECIMAL(13,10) NOT NULL,
  use_time     VARCHAR(100)   NOT NULL DEFAULT '',
  busi_nm      VARCHAR(100)   NOT NULL DEFAULT '' COMMENT '운영기관',
  busi_call    VARCHAR(30)    NOT NULL DEFAULT '',
  parking_free BOOLEAN        NOT NULL DEFAULT FALSE,
  limit_detail VARCHAR(300)   NOT NULL DEFAULT '' COMMENT '이용 제한 (빈 값 = 제한 없음)',
  sido_code    VARCHAR(2)     NOT NULL,
  gugun_code   VARCHAR(3)     NOT NULL,
  PRIMARY KEY (stat_id),
  KEY idx_station_region   (sido_code, gugun_code),
  KEY idx_station_location (latitude, longitude) COMMENT '여행지 주변 충전소 (좌표 범위)',
  CONSTRAINT fk_station_gugun FOREIGN KEY (sido_code, gugun_code) REFERENCES gugun (sido_code, gugun_code),
  CONSTRAINT ck_station_location CHECK (latitude BETWEEN 33 AND 39 AND longitude BETWEEN 124 AND 132)
) COMMENT '전기차 충전소';

CREATE TABLE ev_charger (
  stat_id     VARCHAR(20)       NOT NULL,
  chger_id    VARCHAR(10)       NOT NULL COMMENT '충전소 안에서의 충전기 번호',
  chger_type  VARCHAR(2)        NOT NULL,
  output_kw   SMALLINT UNSIGNED NULL     COMMENT '충전 용량 (kW)',
  stat        VARCHAR(1)        NOT NULL,
  stat_upd_dt DATETIME          NULL     COMMENT '상태 갱신 시각 (환경공단 기준)',
  PRIMARY KEY (stat_id, chger_id),
  KEY idx_charger_type (chger_type),
  KEY idx_charger_stat (stat),
  CONSTRAINT fk_charger_station FOREIGN KEY (stat_id) REFERENCES ev_charger_station (stat_id) ON DELETE CASCADE,
  CONSTRAINT fk_charger_type    FOREIGN KEY (chger_type) REFERENCES ev_charger_type (chger_type),
  CONSTRAINT fk_charger_status  FOREIGN KEY (stat) REFERENCES ev_charger_status (stat)
) COMMENT '전기차 충전기 (충전소 1 : N 충전기)';

CREATE TABLE charger_collect_log (
  sido_code     VARCHAR(2) NOT NULL,
  gugun_code    VARCHAR(3) NOT NULL,
  station_count INT        NOT NULL,
  collected_at  DATETIME   NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (sido_code, gugun_code),
  CONSTRAINT fk_charger_log_gugun FOREIGN KEY (sido_code, gugun_code) REFERENCES gugun (sido_code, gugun_code),
  CONSTRAINT ck_charger_log_count CHECK (station_count >= 0)
) COMMENT '구군별 충전소 마지막 수집 시각';

-- =====================================================================
-- 9. 날씨 (F111) · 일출/일몰 (F113)
-- 기상청 예보는 격자(nx, ny) 단위로, 출몰시각은 좌표(소수 둘째 자리) + 날짜 단위로 저장합니다.
-- =====================================================================

CREATE TABLE weather_forecast (
  nx           SMALLINT     NOT NULL COMMENT '기상청 격자 X',
  ny           SMALLINT     NOT NULL COMMENT '기상청 격자 Y',
  fcst_date    DATE         NOT NULL COMMENT '예보 날짜',
  base_time    DATETIME     NOT NULL COMMENT '단기예보 발표 시각',
  tmn          DECIMAL(4,1) NULL     COMMENT '최저기온 (℃)',
  tmx          DECIMAL(4,1) NULL     COMMENT '최고기온 (℃)',
  sky          TINYINT      NULL     COMMENT '대표 하늘상태 1 맑음 / 3 구름많음 / 4 흐림',
  pty          TINYINT      NOT NULL DEFAULT 0 COMMENT '대표 강수형태 0 없음 / 1 비 / 2 비·눈 / 3 눈 / 4 소나기 …',
  pop          TINYINT      NOT NULL DEFAULT 0 COMMENT '최대 강수확률 (%)',
  collected_at DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (nx, ny, fcst_date),
  CONSTRAINT ck_forecast_sky CHECK (sky IS NULL OR sky IN (1, 3, 4)),
  CONSTRAINT ck_forecast_pty CHECK (pty BETWEEN 0 AND 7),
  CONSTRAINT ck_forecast_pop CHECK (pop BETWEEN 0 AND 100)
) COMMENT '일별 날씨 예보 (기상청 단기예보 요약)';

CREATE TABLE weather_nowcast (
  nx           SMALLINT     NOT NULL,
  ny           SMALLINT     NOT NULL,
  base_time    DATETIME     NOT NULL COMMENT '초단기실황 기준 시각 (매시 정각)',
  temp         DECIMAL(4,1) NULL     COMMENT '기온 (℃)',
  humidity     TINYINT      NULL     COMMENT '습도 (%)',
  wind         DECIMAL(4,1) NULL     COMMENT '풍속 (m/s)',
  pty          TINYINT      NOT NULL DEFAULT 0,
  sky          TINYINT      NULL     COMMENT '초단기예보의 가장 가까운 시각 하늘상태',
  collected_at DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (nx, ny),
  CONSTRAINT ck_nowcast_sky CHECK (sky IS NULL OR sky IN (1, 3, 4)),
  CONSTRAINT ck_nowcast_pty CHECK (pty BETWEEN 0 AND 7)
) COMMENT '격자별 현재 날씨 (기상청 초단기실황, 최신 1건)';

CREATE TABLE sun_time (
  lat_key      DECIMAL(4,2) NOT NULL COMMENT '위도 소수 둘째 자리',
  lng_key      DECIMAL(5,2) NOT NULL COMMENT '경도 소수 둘째 자리',
  locdate      DATE         NOT NULL,
  location     VARCHAR(30)  NOT NULL DEFAULT '' COMMENT '가장 가까운 관측 지점 (예: 부산)',
  sunrise      TIME         NULL,
  sunset       TIME         NULL,
  collected_at DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (lat_key, lng_key, locdate)
) COMMENT '일출·일몰 시각 (한국천문연구원) - 날짜별 값이 바뀌지 않으므로 한 번 받으면 계속 사용';

-- =====================================================================
-- 10. 여행 뉴스 데일리 리포트 (Spring Batch PJT, F901 ~ F905)
-- Job 실행 기록(BATCH_* 테이블)은 Spring Batch 가 서버 시작 때 만듭니다. (spring.batch.jdbc.initialize-schema)
-- =====================================================================

CREATE TABLE news_report (
  report_id        INT           NOT NULL AUTO_INCREMENT,
  report_date      DATE          NOT NULL COMMENT '리포트 기준일',
  job_execution_id BIGINT        NULL     COMMENT 'BATCH_JOB_EXECUTION.JOB_EXECUTION_ID',
  trigger_type     VARCHAR(10)   NOT NULL DEFAULT 'schedule' COMMENT 'schedule = 스케줄러, manual = 관리자 실행',
  status           VARCHAR(12)   NOT NULL DEFAULT 'COLLECTED' COMMENT 'COLLECTED → SUMMARIZED → COMPLETED, 실패 시 FAILED',
  source_name      VARCHAR(50)   NOT NULL DEFAULT '' COMMENT '수집처 (Google 뉴스 RSS 등)',
  collect_message  VARCHAR(300)  NOT NULL DEFAULT '' COMMENT '수집 실패 사유 (실패해도 저장된 기사로 리포트를 만듦)',
  found_count      INT           NOT NULL DEFAULT 0 COMMENT '거르고 고른 기사 수',
  inserted_count   INT           NOT NULL DEFAULT 0 COMMENT '새로 저장한 기사 수',
  article_count    INT           NOT NULL DEFAULT 0 COMMENT '리포트에 담은 기사 수',
  headline         VARCHAR(200)  NOT NULL DEFAULT '',
  overview         VARCHAR(2000) NOT NULL DEFAULT '' COMMENT '전체 요약 (한국어)',
  overview_en      VARCHAR(2000) NOT NULL DEFAULT '' COMMENT '전체 요약 영어 번역 (AI 를 쓸 때만)',
  ai_used          TINYINT(1)    NOT NULL DEFAULT 0 COMMENT '1 = AI 요약, 0 = 규칙 기반 요약으로 대체',
  ai_message       VARCHAR(300)  NOT NULL DEFAULT '' COMMENT 'AI 를 쓰지 못한 이유',
  pdf_file         VARCHAR(200)  NULL     COMMENT 'report.dir 안의 파일 이름',
  error_message    VARCHAR(300)  NOT NULL DEFAULT '' COMMENT 'Job 이 실패한 이유 (status = FAILED)',
  created_at       DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at       DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (report_id),
  KEY idx_news_report_date (report_date),
  CONSTRAINT ck_news_report_status CHECK (status IN ('COLLECTED', 'SUMMARIZED', 'COMPLETED', 'FAILED')),
  CONSTRAINT ck_news_report_trigger CHECK (trigger_type IN ('schedule', 'manual'))
) COMMENT '여행 뉴스 데일리 리포트 (배치 실행 1회 = 1건)';

CREATE TABLE news_report_region (
  report_id     INT           NOT NULL,
  sido_code     VARCHAR(2)    NOT NULL,
  article_count INT           NOT NULL DEFAULT 0,
  summary       VARCHAR(1000) NOT NULL DEFAULT '',
  keywords      VARCHAR(200)  NOT NULL DEFAULT '' COMMENT '쉼표로 구분',
  PRIMARY KEY (report_id, sido_code),
  CONSTRAINT fk_news_report_region_report FOREIGN KEY (report_id) REFERENCES news_report (report_id) ON DELETE CASCADE,
  CONSTRAINT fk_news_report_region_sido   FOREIGN KEY (sido_code) REFERENCES sido (sido_code)
) COMMENT '리포트의 지역별 요약';

CREATE TABLE news_report_item (
  report_id INT          NOT NULL,
  news_id   INT          NOT NULL,
  one_line  VARCHAR(300) NOT NULL DEFAULT '' COMMENT '기사 한 줄 요약',
  PRIMARY KEY (report_id, news_id),
  KEY idx_news_report_item_news (news_id),
  CONSTRAINT fk_news_report_item_report FOREIGN KEY (report_id) REFERENCES news_report (report_id) ON DELETE CASCADE,
  CONSTRAINT fk_news_report_item_news   FOREIGN KEY (news_id) REFERENCES news (news_id) ON DELETE CASCADE
) COMMENT '리포트에 담은 기사';

-- =====================================================================
-- 11. 뷰 (DAO 가 사용)
-- =====================================================================

-- 게시글 + 작성자 이름 + 댓글 수 (목록·상세)
CREATE VIEW v_board AS
SELECT b.article_no, b.board_type, b.member_id, m.member_name, b.subject, b.content, b.hit, b.secret,
       b.register_time, b.update_time,
       (SELECT COUNT(*) FROM board_comment c WHERE c.article_no = b.article_no) AS comment_count,
       EXISTS (SELECT 1 FROM qna_answer a WHERE a.article_no = b.article_no) AS answered
FROM board b
JOIN members m ON m.member_id = b.member_id;

-- 여행계획의 여행지 + 관광지 정보 (동선 순서)
CREATE VIEW v_trip_plan_place AS
SELECT pp.plan_id, pp.seq, pp.day, a.content_id, a.content_type_id, a.title, a.addr, a.first_image,
       a.latitude, a.longitude, a.sido_code, a.gugun_code
FROM trip_plan_place pp
JOIN attraction a ON a.content_id = pp.content_id;

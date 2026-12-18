-- =====================================================================
-- 사소한 분쟁 재판소 - DDL (기획서 10장 ERD)
--   사건 테이블은 MySQL 예약어 CASE 를 피해 trial_case 로 둡니다.
--   Spring Batch 의 BATCH_* 메타 테이블은 서버 시작 때 자동 생성됩니다.
-- 실행: mysql -u root -p < db/schema.sql
-- =====================================================================
CREATE DATABASE IF NOT EXISTS court DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci;
USE court;

SET FOREIGN_KEY_CHECKS = 0;
DROP TABLE IF EXISTS legal_doc, llm_call_log, batch_log, report, qna, comment, board, notice,
  weekly_report, news_source, elo_history, precedent_idf, precedent_vector, match_stats,
  appeal, verdict, reaction, jury_vote, argument, statement_item, statement,
  consult_message, case_access, trial_case, member;
SET FOREIGN_KEY_CHECKS = 1;

-- 회원 (F01, F02, F03)
CREATE TABLE member (
  member_id   BIGINT       NOT NULL AUTO_INCREMENT,
  email       VARCHAR(100) NULL,
  account_type VARCHAR(10) NOT NULL DEFAULT 'EMAIL',
  password    VARCHAR(100) NOT NULL COMMENT 'BCrypt',
  nickname    VARCHAR(30)  NOT NULL,
  bio         VARCHAR(60)  NULL COMMENT '한 줄 소개 (선택 입력)',
  role        VARCHAR(10)  NOT NULL DEFAULT 'USER' COMMENT 'USER / ADMIN',
  elo         INT          NOT NULL DEFAULT 1500 COMMENT '배심원 논리력 점수 (Elo)',
  status      VARCHAR(10)  NOT NULL DEFAULT 'ACTIVE' COMMENT 'ACTIVE / WITHDRAWN (탈퇴 - 이메일 · 닉네임 익명화, 기록은 유지)',
  withdrawn_at DATETIME    NULL,
  created_at  DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (member_id),
  UNIQUE KEY uk_member_email (email),
  UNIQUE KEY uk_member_nickname (nickname),
  KEY idx_member_elo (elo DESC)
) ENGINE=InnoDB COMMENT='회원';

-- 사건 (F04 ~ F06, F14, F21, F23)
CREATE TABLE trial_case (
  case_id            BIGINT       NOT NULL AUTO_INCREMENT,
  case_no            VARCHAR(20)  NULL COMMENT '2026가소123',
  title              VARCHAR(100) NOT NULL,
  category           VARCHAR(10)  NOT NULL DEFAULT '생활',
  summary            VARCHAR(300) NOT NULL,
  relation           VARCHAR(20)  NULL COMMENT '상대와의 관계 (선택 입력, 예: 룸메이트)',
  type               VARCHAR(10)  NOT NULL DEFAULT 'PRIVATE' COMMENT 'PRIVATE(비공개 당사자 사건) / PUBLIC(오늘의 사건 · 양측이 공개에 동의한 사건) / CONSULT(비공개 상담)',
  status             VARCHAR(15)  NOT NULL DEFAULT 'FILED' COMMENT 'FILED, CONSULTING, ARGUING, DELIBERATING, JUDGING, SENTENCED, RECESS, CLOSED, DELETED',
  plaintiff_id       BIGINT       NULL,
  defendant_id       BIGINT       NULL,
  invite_code        VARCHAR(12)  NULL,
  response_deadline  DATETIME     NULL COMMENT '피고 응답 기한 (초대 후 24시간)',
  vote_deadline      DATETIME     NULL COMMENT '배심원 투표 마감',
  current_round      TINYINT      NOT NULL DEFAULT 0 COMMENT '진행된 변론 라운드 (0~3)',
  up_count           INT          NOT NULL DEFAULT 0 COMMENT '방청객 흥미로움',
  down_count         INT          NOT NULL DEFAULT 0,
  wilson_score       DOUBLE       NOT NULL DEFAULT 0 COMMENT '인기 사건 순위 (Wilson score 하한)',
  view_count         INT          NOT NULL DEFAULT 0,
  source_news_id     BIGINT       NULL COMMENT '오늘의 사건 원본 뉴스',
  recess_count       INT          NOT NULL DEFAULT 0 COMMENT '휴정(판결 실패) 횟수',
  blinded            TINYINT(1)   NOT NULL DEFAULT 0,
  sentenced_at       DATETIME     NULL,
  deleted_at         DATETIME     NULL,
  closed_at          DATETIME     NULL,
  closure_request_id CHAR(36)     NULL,
  closure_requested_by BIGINT     NULL,
  closure_requested_at DATETIME   NULL,
  evidence           JSON         NULL COMMENT '양측 변호사에게 똑같이 주는 법령 · 판례 (검색 뒤 이 사건에 맞는 것만)',
  created_at         DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (case_id),
  UNIQUE KEY uk_case_no (case_no),
  UNIQUE KEY uk_case_invite (invite_code),
  KEY idx_case_status (status, vote_deadline),
  KEY idx_case_category (category, status),
  KEY idx_case_wilson (wilson_score DESC),
  KEY idx_case_sentenced (sentenced_at),
  CONSTRAINT fk_case_plaintiff FOREIGN KEY (plaintiff_id) REFERENCES member (member_id) ON DELETE SET NULL,
  CONSTRAINT fk_case_defendant FOREIGN KEY (defendant_id) REFERENCES member (member_id) ON DELETE SET NULL
) ENGINE=InnoDB COMMENT='사건';

-- Participant-specific entry numbers, independently hashed PINs, persistent attempt lock.
CREATE TABLE case_access (
  entry_number CHAR(10) NOT NULL,
  case_id BIGINT NOT NULL,
  member_id BIGINT NOT NULL,
  side CHAR(1) NOT NULL,
  pin_hash VARCHAR(100) NOT NULL,
  failed_attempts INT NOT NULL DEFAULT 0,
  locked_until DATETIME NULL,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (entry_number),
  UNIQUE KEY uk_access_member (member_id),
  UNIQUE KEY uk_access_side (case_id, side),
  CONSTRAINT fk_access_case FOREIGN KEY (case_id) REFERENCES trial_case (case_id) ON DELETE CASCADE,
  CONSTRAINT fk_access_member FOREIGN KEY (member_id) REFERENCES member (member_id) ON DELETE CASCADE,
  CONSTRAINT chk_access_side CHECK (side IN ('P', 'D'))
) ENGINE=InnoDB;

-- 상담 채팅 기록 (F07)
CREATE TABLE consult_message (
  message_id  BIGINT      NOT NULL AUTO_INCREMENT,
  case_id     BIGINT      NOT NULL,
  member_id   BIGINT      NULL,
  side        CHAR(1)     NOT NULL COMMENT 'P(원고) / D(피고)',
  role        VARCHAR(5)  NOT NULL COMMENT 'USER / AI',
  content     TEXT        NOT NULL,
  created_at  DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
  PRIMARY KEY (message_id),
  KEY idx_consult_case_side (case_id, side, created_at),
  CONSTRAINT fk_consult_case FOREIGN KEY (case_id) REFERENCES trial_case (case_id) ON DELETE CASCADE,
  CONSTRAINT fk_consult_member FOREIGN KEY (member_id) REFERENCES member (member_id) ON DELETE SET NULL
) ENGINE=InnoDB COMMENT='AI 변호사 상담 채팅';

-- 진술서 (F08, F10, F11)
CREATE TABLE statement (
  statement_id        BIGINT       NOT NULL AUTO_INCREMENT,
  case_id             BIGINT       NOT NULL,
  side                CHAR(1)      NOT NULL,
  is_public_defender  TINYINT(1)   NOT NULL DEFAULT 0 COMMENT 'AI 국선변호인이 작성',
  confirmed           TINYINT(1)   NOT NULL DEFAULT 0,
  confirmed_at        DATETIME     NULL,
  open_to_jury        TINYINT(1)   NOT NULL DEFAULT 0 COMMENT '공개하고 배심원을 받는 데 동의 (양측 모두 1이면 변론 뒤 공개)',
  instruction         VARCHAR(300) NULL COMMENT '휴정 때 의뢰인이 정한 작전 (다음 라운드에 반영)',
  instruction_used    TINYINT(1)   NOT NULL DEFAULT 0,
  huddle              JSON         NULL COMMENT '휴정 때 변호사가 제안한 작전 (가장 최근 라운드)',
  ready_round         TINYINT      NOT NULL DEFAULT 0 COMMENT '작전 회의를 마친 라운드',
  PRIMARY KEY (statement_id),
  UNIQUE KEY uk_statement_case_side (case_id, side),
  CONSTRAINT fk_statement_case FOREIGN KEY (case_id) REFERENCES trial_case (case_id) ON DELETE CASCADE
) ENGINE=InnoDB COMMENT='진술서';

CREATE TABLE statement_item (
  item_id       BIGINT       NOT NULL AUTO_INCREMENT,
  statement_id  BIGINT       NOT NULL,
  item_type     VARCHAR(10)  NOT NULL COMMENT 'FACT / CLAIM / EVIDENCE',
  slot          VARCHAR(10)  NULL COMMENT '상담 슬롯 WHEN, WHO, WHAT, QUOTE, WANT',
  content       VARCHAR(500) NOT NULL,
  order_no      INT          NOT NULL DEFAULT 0,
  PRIMARY KEY (item_id),
  KEY idx_item_statement (statement_id, order_no),
  CONSTRAINT fk_item_statement FOREIGN KEY (statement_id) REFERENCES statement (statement_id) ON DELETE CASCADE
) ENGINE=InnoDB COMMENT='진술서 항목';

-- 변론 (F09, F11) - 사건당 최대 6개 (3라운드 x 2)
CREATE TABLE argument (
  argument_id  BIGINT       NOT NULL AUTO_INCREMENT,
  case_id      BIGINT       NOT NULL,
  side         CHAR(1)      NOT NULL,
  round        TINYINT      NOT NULL COMMENT '1 모두진술, 2 반박, 3 최종변론',
  content      TEXT         NOT NULL,
  summary      VARCHAR(400) NULL COMMENT '법정에서 하는 말 (말풍선, 줄마다 하나)',
  grounds      JSON         NULL COMMENT '이 변론이 실제로 인용한 법령 · 판례',
  instruction  VARCHAR(300) NULL COMMENT '이 라운드에 반영된 작전',
  created_at   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (argument_id),
  UNIQUE KEY uk_argument (case_id, round, side),
  CONSTRAINT fk_argument_case FOREIGN KEY (case_id) REFERENCES trial_case (case_id) ON DELETE CASCADE
) ENGINE=InnoDB COMMENT='변론';

-- 배심원 투표 (F12) - 한 사건에 한 표
CREATE TABLE jury_vote (
  vote_id       BIGINT       NOT NULL AUTO_INCREMENT,
  case_id       BIGINT       NOT NULL,
  member_id     BIGINT       NOT NULL,
  choice        VARCHAR(10)  NOT NULL COMMENT 'P(원고 승) / D(피고 승) / SETTLE(화해 권고)',
  opinion       VARCHAR(100) NOT NULL,
  like_count    INT          NOT NULL DEFAULT 0,
  dislike_count INT          NOT NULL DEFAULT 0,
  wilson_score  DOUBLE       NOT NULL DEFAULT 0,
  created_at    DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (vote_id),
  UNIQUE KEY uk_vote_case_member (case_id, member_id),
  KEY idx_vote_wilson (case_id, wilson_score DESC),
  CONSTRAINT fk_vote_case FOREIGN KEY (case_id) REFERENCES trial_case (case_id) ON DELETE CASCADE,
  CONSTRAINT fk_vote_member FOREIGN KEY (member_id) REFERENCES member (member_id) ON DELETE CASCADE
) ENGINE=InnoDB COMMENT='배심원 투표';

-- 추천 / 비추천 (사건 흥미로움, 한 줄 의견) - Wilson score 의 p̂, n
CREATE TABLE reaction (
  target_type  VARCHAR(5)  NOT NULL COMMENT 'CASE / VOTE',
  target_id    BIGINT      NOT NULL,
  member_id    BIGINT      NOT NULL,
  up           TINYINT(1)  NOT NULL,
  created_at   DATETIME    NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (target_type, target_id, member_id),
  CONSTRAINT fk_reaction_member FOREIGN KEY (member_id) REFERENCES member (member_id) ON DELETE CASCADE
) ENGINE=InnoDB COMMENT='추천';

-- 판결문 (F13, F14, F17)
CREATE TABLE verdict (
  verdict_id         BIGINT       NOT NULL AUTO_INCREMENT,
  case_id            BIGINT       NOT NULL,
  instance           TINYINT      NOT NULL DEFAULT 1 COMMENT '1심 / 2심',
  ruling             VARCHAR(10)  NOT NULL COMMENT 'P / D / SETTLE',
  order_text         VARCHAR(300) NOT NULL COMMENT '주문',
  reason             TEXT         NOT NULL COMMENT '이유 (쟁점별 판단, JSON)',
  penalty            VARCHAR(200) NOT NULL COMMENT '형량 (가벼운 벌칙)',
  cited_precedents   VARCHAR(300) NULL COMMENT '인용 판례 사건번호 (JSON 배열)',
  public_stats       TEXT         NULL COMMENT '인용 공공 통계 (KOSIS, 출처 · 기준 시점)',
  cited_laws         TEXT         NULL COMMENT '근거 법령 조문 (국가법령정보, 검색 결과로 검증된 것만, JSON)',
  planner_trace      TEXT         NULL COMMENT 'Planner Tool 호출 기록',
  jury_result        VARCHAR(10)  NULL COMMENT '배심원 다수결',
  jury_p             INT          NOT NULL DEFAULT 0,
  jury_d             INT          NOT NULL DEFAULT 0,
  jury_settle        INT          NOT NULL DEFAULT 0,
  is_matched         TINYINT(1)   NULL COMMENT 'AI 판결과 민심 일치',
  created_at         DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (verdict_id),
  UNIQUE KEY uk_verdict_case_instance (case_id, instance),
  CONSTRAINT fk_verdict_case FOREIGN KEY (case_id) REFERENCES trial_case (case_id) ON DELETE CASCADE
) ENGINE=InnoDB COMMENT='판결문';

-- 항소 (F17, 심화)
CREATE TABLE appeal (
  appeal_id     BIGINT       NOT NULL AUTO_INCREMENT,
  case_id       BIGINT       NOT NULL,
  appellant_id  BIGINT       NULL,
  reason        VARCHAR(300) NOT NULL,
  created_at    DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (appeal_id),
  UNIQUE KEY uk_appeal_case (case_id),
  CONSTRAINT fk_appeal_case FOREIGN KEY (case_id) REFERENCES trial_case (case_id) ON DELETE CASCADE,
  CONSTRAINT fk_appeal_member FOREIGN KEY (appellant_id) REFERENCES member (member_id) ON DELETE SET NULL
) ENGINE=InnoDB COMMENT='항소';

-- 판례 벡터 (F15, 알고리즘 #3 TF-IDF) - 랭킹 정산 Job 이 갱신
CREATE TABLE precedent_vector (
  case_id     BIGINT      NOT NULL,
  category    VARCHAR(10) NOT NULL,
  tfidf_json  TEXT        NOT NULL COMMENT '{"단어": 가중치}',
  norm        DOUBLE      NOT NULL DEFAULT 0,
  updated_at  DATETIME    NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (case_id),
  KEY idx_precedent_category (category),
  CONSTRAINT fk_precedent_case FOREIGN KEY (case_id) REFERENCES trial_case (case_id) ON DELETE CASCADE
) ENGINE=InnoDB COMMENT='판례 벡터';

CREATE TABLE precedent_idf (
  term  VARCHAR(50) NOT NULL,
  idf   DOUBLE      NOT NULL,
  PRIMARY KEY (term)
) ENGINE=InnoDB COMMENT='판례 단어별 IDF';

-- 카테고리별 AI vs 민심 일치율 (F22) - 랭킹 정산 Job 이 갱신
CREATE TABLE match_stats (
  category    VARCHAR(10) NOT NULL,
  total       INT         NOT NULL DEFAULT 0,
  matched     INT         NOT NULL DEFAULT 0,
  rate        DOUBLE      NOT NULL DEFAULT 0,
  updated_at  DATETIME    NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (category)
) ENGINE=InnoDB COMMENT='AI vs 민심 일치율';

-- 논리력 변동 (알고리즘 #2 Elo)
CREATE TABLE elo_history (
  history_id  BIGINT   NOT NULL AUTO_INCREMENT,
  member_id   BIGINT   NOT NULL,
  case_id     BIGINT   NOT NULL,
  before_elo  INT      NOT NULL,
  after_elo   INT      NOT NULL,
  created_at  DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (history_id),
  UNIQUE KEY uk_elo_member_case (member_id, case_id),
  KEY idx_elo_case (case_id),
  CONSTRAINT fk_elo_member FOREIGN KEY (member_id) REFERENCES member (member_id) ON DELETE CASCADE,
  CONSTRAINT fk_elo_case FOREIGN KEY (case_id) REFERENCES trial_case (case_id) ON DELETE CASCADE
) ENGINE=InnoDB COMMENT='논리력 변동';

-- 수집 뉴스 (F23, Spring Batch F901 ~ F903)
CREATE TABLE news_source (
  news_id          BIGINT       NOT NULL AUTO_INCREMENT,
  run_date         DATE         NOT NULL COMMENT '수집한 배치 기준일',
  keyword          VARCHAR(30)  NOT NULL COMMENT '수집 검색어',
  title            VARCHAR(300) NOT NULL,
  url              VARCHAR(700) NOT NULL,
  url_hash         CHAR(64)     NOT NULL COMMENT 'SHA-256(url) - 중복 제거',
  press            VARCHAR(60)  NULL,
  summary          TEXT         NULL COMMENT '정제한 본문 (HTML 제거)',
  published_at     DATETIME     NULL,
  status           VARCHAR(12)  NOT NULL DEFAULT 'COLLECTED' COMMENT 'COLLECTED, FILTERED, REJECTED, CONVERTED(AI 적합), REVIEW(규칙 후보 - 관리자 검토), FAILED, REGISTERED',
  reject_reason    VARCHAR(50)  NULL COMMENT '중복 / 광고 / 정치 / 본문 부족',
  issue_candidate  TEXT         NULL COMMENT 'AI 가 만든 생활 논쟁 후보 (JSON)',
  debate_score     INT          NULL COMMENT '찬반이 갈리는 정도 (0~100)',
  collected_at     DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (news_id),
  UNIQUE KEY uk_news_url (url_hash),
  KEY idx_news_run (run_date, status)
) ENGINE=InnoDB COMMENT='수집 뉴스';

-- 주간 판례집 (F25, Spring Batch F904)
CREATE TABLE weekly_report (
  report_id   BIGINT       NOT NULL AUTO_INCREMENT,
  week_start  DATE         NOT NULL COMMENT '판례집 대상 주의 월요일',
  pdf_path    VARCHAR(200) NOT NULL,
  case_count  INT          NOT NULL DEFAULT 0,
  overview    TEXT         NULL COMMENT '이번 주 민심 총평 (AI)',
  ai_used     TINYINT(1)   NOT NULL DEFAULT 0,
  created_at  DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (report_id),
  UNIQUE KEY uk_weekly_week (week_start)
) ENGINE=InnoDB COMMENT='주간 판례집';

-- 공지사항 (F19)
CREATE TABLE notice (
  notice_id   BIGINT       NOT NULL AUTO_INCREMENT,
  member_id   BIGINT       NULL,
  title       VARCHAR(100) NOT NULL,
  content     TEXT         NOT NULL,
  pinned      TINYINT(1)   NOT NULL DEFAULT 0,
  view_count  INT          NOT NULL DEFAULT 0,
  created_at  DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at  DATETIME     NULL ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (notice_id),
  CONSTRAINT fk_notice_member FOREIGN KEY (member_id) REFERENCES member (member_id) ON DELETE SET NULL
) ENGINE=InnoDB COMMENT='공지사항';

-- 자유게시판 (F20)
CREATE TABLE board (
  board_id    BIGINT       NOT NULL AUTO_INCREMENT,
  member_id   BIGINT       NULL,
  title       VARCHAR(100) NOT NULL,
  content     TEXT         NOT NULL,
  view_count  INT          NOT NULL DEFAULT 0,
  blinded     TINYINT(1)   NOT NULL DEFAULT 0,
  created_at  DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at  DATETIME     NULL ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (board_id),
  KEY idx_board_created (created_at DESC),
  CONSTRAINT fk_board_member FOREIGN KEY (member_id) REFERENCES member (member_id) ON DELETE SET NULL
) ENGINE=InnoDB COMMENT='자유게시판';

-- 댓글 (F20) - 사건 방청석 / 자유게시판 겸용
CREATE TABLE comment (
  comment_id   BIGINT       NOT NULL AUTO_INCREMENT,
  target_type  VARCHAR(5)   NOT NULL COMMENT 'CASE / BOARD',
  target_id    BIGINT       NOT NULL,
  member_id    BIGINT       NULL,
  content      VARCHAR(500) NOT NULL,
  blinded      TINYINT(1)   NOT NULL DEFAULT 0,
  created_at   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (comment_id),
  KEY idx_comment_target (target_type, target_id, created_at),
  CONSTRAINT fk_comment_member FOREIGN KEY (member_id) REFERENCES member (member_id) ON DELETE SET NULL
) ENGINE=InnoDB COMMENT='댓글';

-- QnA (F28)
CREATE TABLE qna (
  qna_id       BIGINT       NOT NULL AUTO_INCREMENT,
  member_id    BIGINT       NULL,
  title        VARCHAR(100) NOT NULL,
  content      TEXT         NOT NULL,
  answer       TEXT         NULL,
  answered_by  BIGINT       NULL,
  status       VARCHAR(10)  NOT NULL DEFAULT 'WAITING' COMMENT 'WAITING / DONE',
  created_at   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  answered_at  DATETIME     NULL,
  PRIMARY KEY (qna_id),
  KEY idx_qna_status (status, created_at),
  CONSTRAINT fk_qna_member FOREIGN KEY (member_id) REFERENCES member (member_id) ON DELETE SET NULL,
  CONSTRAINT fk_qna_answerer FOREIGN KEY (answered_by) REFERENCES member (member_id) ON DELETE SET NULL
) ENGINE=InnoDB COMMENT='QnA';

-- 신고 (F26)
CREATE TABLE report (
  report_id    BIGINT       NOT NULL AUTO_INCREMENT,
  reporter_id  BIGINT       NULL,
  target_type  VARCHAR(10)  NOT NULL COMMENT 'CASE / COMMENT / BOARD',
  target_id    BIGINT       NOT NULL,
  reason       VARCHAR(200) NOT NULL,
  status       VARCHAR(10)  NOT NULL DEFAULT 'PENDING' COMMENT 'PENDING / BLINDED / REJECTED',
  created_at   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  handled_at   DATETIME     NULL,
  PRIMARY KEY (report_id),
  KEY idx_report_status (status),
  CONSTRAINT fk_report_member FOREIGN KEY (reporter_id) REFERENCES member (member_id) ON DELETE SET NULL
) ENGINE=InnoDB COMMENT='신고';

-- 배치 실행 기록 (F27, Spring Batch 예외 처리) - Job 단위 + skip 된 항목 단위
CREATE TABLE batch_log (
  log_id      BIGINT       NOT NULL AUTO_INCREMENT,
  job_name    VARCHAR(50)  NOT NULL,
  step_name   VARCHAR(50)  NULL,
  status      VARCHAR(15)  NOT NULL COMMENT 'COMPLETED / FAILED / SKIPPED(항목 skip)',
  read_count  INT          NOT NULL DEFAULT 0,
  write_count INT          NOT NULL DEFAULT 0,
  fail_count  INT          NOT NULL DEFAULT 0,
  message     VARCHAR(500) NULL,
  started_at  DATETIME     NOT NULL,
  ended_at    DATETIME     NULL,
  PRIMARY KEY (log_id),
  KEY idx_batch_log_job (job_name, started_at DESC)
) ENGINE=InnoDB COMMENT='배치 실행 기록';

-- LLM 호출 기록 (F27, NF08, NF09)
CREATE TABLE llm_call_log (
  log_id      BIGINT       NOT NULL AUTO_INCREMENT,
  agent       VARCHAR(30)  NOT NULL COMMENT 'CONSULT, STATEMENT, LAWYER, JUDGE_ISSUE, JUDGE, TODAY_CASE, WEEKLY ...',
  case_id     BIGINT       NULL,
  success     TINYINT(1)   NOT NULL,
  latency_ms  INT          NOT NULL DEFAULT 0,
  error       VARCHAR(300) NULL,
  created_at  DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (log_id),
  KEY idx_llm_case (case_id),
  KEY idx_llm_created (created_at)
) ENGINE=InnoDB COMMENT='LLM 호출 기록';

-- 법령 근거 자료 (RAG) - 국가법령정보 공동활용 Open API 로 모은 생활 분쟁 관련 조문.
-- legalCorpusJob 이 조문(긴 조문은 항 · 호)을 한 덩어리로 저장하고 임베딩을 붙입니다.
CREATE TABLE legal_doc (
  doc_id           BIGINT        NOT NULL AUTO_INCREMENT,
  source_key       VARCHAR(80)   NOT NULL COMMENT '법령ID:조문번호[:항[:호]] - 다시 수집해도 같은 행을 갱신',
  law_name         VARCHAR(100)  NOT NULL COMMENT '법령명 (민법)',
  ref              VARCHAR(120)  NOT NULL COMMENT '인용 표기 (민법 제759조, 경범죄 처벌법 제3조 제1항 제21호)',
  title            VARCHAR(200)  NULL COMMENT '조문 제목',
  content          TEXT          NOT NULL COMMENT '조문 본문 (개정 표시 제거)',
  url              VARCHAR(300)  NOT NULL COMMENT '국가법령정보센터 원문 링크',
  effective_date   CHAR(8)       NULL COMMENT '조문 시행일자 (yyyyMMdd)',
  gloss            TEXT          NULL COMMENT 'AI 가 쓴 일상 상황 설명 (검색 확장용, 법령 본문이 아님 - 화면에 법령으로 보이지 않음)',
  embedding        MEDIUMBLOB    NULL COMMENT 'float32 벡터 (little-endian). 내용이 바뀌면 NULL 로 돌려 다시 임베딩',
  embedding_model  VARCHAR(60)   NULL,
  collected_at     DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (doc_id),
  UNIQUE KEY uk_legal_source (source_key),
  KEY idx_legal_law (law_name)
) ENGINE=InnoDB COMMENT='법령 근거 자료 (RAG)';

-- 라이브 배심 (발표장 QR 투표) - 진행자가 심리 중인 공개 사건을 띄우면, 청중이 QR 로 들어와 투표하고
-- 마감 · 공개 때 AI 판결과 청중 다수결을 함께 공개합니다. 한 세션에서 여러 사건을 이어서 할 수 있습니다.
CREATE TABLE live_session (
  session_id      BIGINT      NOT NULL AUTO_INCREMENT,
  code            CHAR(6)     NOT NULL COMMENT '입장 코드 (QR 주소에 들어감)',
  host_id         BIGINT      NOT NULL COMMENT '진행자 (관리자)',
  case_id         BIGINT      NULL COMMENT '지금 띄운 사건',
  phase           VARCHAR(10) NOT NULL DEFAULT 'LOBBY' COMMENT 'LOBBY / VOTING / JUDGING / REVEALED / FAILED',
  created_at      DATETIME    NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (session_id),
  UNIQUE KEY uk_live_code (code),
  CONSTRAINT fk_live_host FOREIGN KEY (host_id) REFERENCES member (member_id) ON DELETE CASCADE,
  CONSTRAINT fk_live_case FOREIGN KEY (case_id) REFERENCES trial_case (case_id) ON DELETE SET NULL
) ENGINE=InnoDB COMMENT='라이브 배심 세션';

CREATE TABLE live_round (
  session_id  BIGINT   NOT NULL,
  case_id     BIGINT   NOT NULL,
  opened_at   DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  closed_at   DATETIME NULL,
  PRIMARY KEY (session_id, case_id),
  CONSTRAINT fk_round_session FOREIGN KEY (session_id) REFERENCES live_session (session_id) ON DELETE CASCADE,
  CONSTRAINT fk_round_case FOREIGN KEY (case_id) REFERENCES trial_case (case_id) ON DELETE CASCADE
) ENGINE=InnoDB COMMENT='라이브 배심에서 띄운 사건 (족집게 점수 = 마감된 사건마다 AI 판결과 같은 선택)';

CREATE TABLE live_juror (
  session_id   BIGINT      NOT NULL,
  member_id    BIGINT      NOT NULL,
  display_name VARCHAR(12) NOT NULL COMMENT '발표 화면에 보일 이름',
  joined_at    DATETIME    NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (session_id, member_id),
  CONSTRAINT fk_juror_session FOREIGN KEY (session_id) REFERENCES live_session (session_id) ON DELETE CASCADE,
  CONSTRAINT fk_juror_member FOREIGN KEY (member_id) REFERENCES member (member_id) ON DELETE CASCADE
) ENGINE=InnoDB COMMENT='라이브 배심 참가자';

-- =====================================================================
-- Spring Batch PJT 변경분 - 이미 만들어 둔 enjoytrip DB 에 적용 (데이터 유지)
--   mysql -u ssafy -p enjoytrip < db/migration-batch.sql
-- 새로 만들 때는 db/enjoytrip.sql 만 실행하면 됩니다. (schema.sql 에 반영되어 있음)
-- Spring Batch 의 Job 실행 기록(BATCH_* 테이블)은 서버가 시작할 때 만듭니다.
-- =====================================================================

SET NAMES utf8mb4;

CREATE TABLE IF NOT EXISTS news_report (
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

CREATE TABLE IF NOT EXISTS news_report_region (
  report_id     INT           NOT NULL,
  sido_code     VARCHAR(2)    NOT NULL,
  article_count INT           NOT NULL DEFAULT 0,
  summary       VARCHAR(1000) NOT NULL DEFAULT '',
  keywords      VARCHAR(200)  NOT NULL DEFAULT '' COMMENT '쉼표로 구분',
  PRIMARY KEY (report_id, sido_code),
  CONSTRAINT fk_news_report_region_report FOREIGN KEY (report_id) REFERENCES news_report (report_id) ON DELETE CASCADE,
  CONSTRAINT fk_news_report_region_sido   FOREIGN KEY (sido_code) REFERENCES sido (sido_code)
) COMMENT '리포트의 지역별 요약';

CREATE TABLE IF NOT EXISTS news_report_item (
  report_id INT          NOT NULL,
  news_id   INT          NOT NULL,
  one_line  VARCHAR(300) NOT NULL DEFAULT '' COMMENT '기사 한 줄 요약',
  PRIMARY KEY (report_id, news_id),
  KEY idx_news_report_item_news (news_id),
  CONSTRAINT fk_news_report_item_report FOREIGN KEY (report_id) REFERENCES news_report (report_id) ON DELETE CASCADE,
  CONSTRAINT fk_news_report_item_news   FOREIGN KEY (news_id) REFERENCES news (news_id) ON DELETE CASCADE
) COMMENT '리포트에 담은 기사';

-- =====================================================================
-- Web Vue PJT 변경분 - 이미 만들어 둔 enjoytrip DB 에 적용 (데이터 유지)
--   mysql -u ssafy -p enjoytrip < db/migration-vue.sql
-- 새로 만들 때는 db/enjoytrip.sql 만 실행하면 됩니다. (schema.sql 에 반영되어 있음)
-- =====================================================================

SET NAMES utf8mb4;

-- 1. QnA 게시판 (board_type = qna, 비밀글)
ALTER TABLE board
  MODIFY board_type ENUM('board', 'notice', 'qna') NOT NULL DEFAULT 'board' COMMENT 'board = 여행정보공유, notice = 공지사항, qna = QnA',
  ADD COLUMN secret TINYINT(1) NOT NULL DEFAULT 0 COMMENT 'QnA 비밀글 (작성자 · 관리자만 열람)' AFTER hit;

CREATE TABLE IF NOT EXISTS qna_answer (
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

CREATE OR REPLACE VIEW v_board AS
SELECT b.article_no, b.board_type, b.member_id, m.member_name, b.subject, b.content, b.hit, b.secret,
       b.register_time, b.update_time,
       (SELECT COUNT(*) FROM board_comment c WHERE c.article_no = b.article_no) AS comment_count,
       EXISTS (SELECT 1 FROM qna_answer a WHERE a.article_no = b.article_no) AS answered
FROM board b
JOIN members m ON m.member_id = b.member_id;

-- 2. JWT 로그인 유지 (Refresh Token)
CREATE TABLE IF NOT EXISTS refresh_token (
  token_hash   CHAR(64)     NOT NULL COMMENT 'SHA-256(토큰) 16진수',
  member_id    VARCHAR(20)  NOT NULL,
  expires_at   DATETIME     NOT NULL,
  created_at   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (token_hash),
  KEY idx_refresh_token_member (member_id),
  CONSTRAINT fk_refresh_token_member FOREIGN KEY (member_id) REFERENCES members (member_id) ON DELETE CASCADE
) COMMENT 'Refresh Token (기기별 로그인 유지)';

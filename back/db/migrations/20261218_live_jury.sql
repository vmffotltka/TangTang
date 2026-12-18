-- 라이브 배심 (발표장 QR 투표). 기존 데이터는 그대로 두고 표 3개만 추가합니다.
-- 대상 DB를 선택한 세션에서 새 서버를 켜기 전에 한 번 실행하세요.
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

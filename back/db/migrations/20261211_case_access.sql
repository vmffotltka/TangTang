-- Run once on the selected existing database; back up first. No table or record deletion.
ALTER TABLE member MODIFY email VARCHAR(100) NULL, ADD COLUMN account_type VARCHAR(10) NOT NULL DEFAULT 'EMAIL';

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

-- 기존 데이터 보존: 이메일 없는 입장·재판 관리 마이그레이션 후 적용합니다.
-- 대상 DB를 선택한 세션에서 실행하세요.
DELIMITER $$
CREATE PROCEDURE migrate_master_20261211()
BEGIN
  IF NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_schema = DATABASE() AND table_name = 'member' AND column_name = 'bio') THEN
    ALTER TABLE member ADD COLUMN bio VARCHAR(60) NULL;
  END IF;
  IF NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_schema = DATABASE() AND table_name = 'member' AND column_name = 'status') THEN
    ALTER TABLE member ADD COLUMN status VARCHAR(10) NOT NULL DEFAULT 'ACTIVE';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_schema = DATABASE() AND table_name = 'member' AND column_name = 'withdrawn_at') THEN
    ALTER TABLE member ADD COLUMN withdrawn_at DATETIME NULL;
  END IF;
  IF NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_schema = DATABASE() AND table_name = 'trial_case' AND column_name = 'relation') THEN
    ALTER TABLE trial_case ADD COLUMN relation VARCHAR(20) NULL;
  END IF;
  IF NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_schema = DATABASE() AND table_name = 'verdict' AND column_name = 'cited_laws') THEN
    ALTER TABLE verdict ADD COLUMN cited_laws TEXT NULL;
  END IF;
END$$
DELIMITER ;
CALL migrate_master_20261211();
DROP PROCEDURE migrate_master_20261211;

CREATE TABLE IF NOT EXISTS legal_doc (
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

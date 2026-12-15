-- 변론 근거 · 작전 회의: 재판마다 고른 법령 · 판례, 변론마다 실제로 쓴 근거, 휴정 때 변호사의 제안을 저장합니다.
-- 기존 데이터 보존. 20261215_jury_consent.sql 다음에, 새 서버를 켜기 전에 한 번 실행하세요.
ALTER TABLE trial_case
  ADD COLUMN evidence JSON NULL COMMENT '양측 변호사에게 똑같이 주는 법령 · 판례 (검색 뒤 이 사건에 맞는 것만)';
ALTER TABLE argument
  ADD COLUMN grounds JSON NULL COMMENT '이 변론이 실제로 인용한 법령 · 판례' AFTER summary;
ALTER TABLE statement
  ADD COLUMN huddle JSON NULL COMMENT '휴정 때 변호사가 제안한 작전 (가장 최근 라운드)',
  ADD COLUMN ready_round TINYINT NOT NULL DEFAULT 0 COMMENT '작전 회의를 마친 라운드',
  MODIFY COLUMN instruction VARCHAR(300) NULL COMMENT '휴정 때 의뢰인이 정한 작전 (다음 라운드에 반영)';
ALTER TABLE argument
  MODIFY COLUMN instruction VARCHAR(300) NULL COMMENT '이 라운드에 반영된 작전';

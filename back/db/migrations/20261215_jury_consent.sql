-- 배심원 공개 동의: 진술서마다 "모두에게 공개하고 배심원을 받을지"를 저장합니다.
-- 기존 데이터 보존. 대상 DB를 선택한 세션에서 새 서버를 켜기 전에 한 번 실행하세요.
-- 기존 당사자 사건은 동의를 받은 적이 없으므로 모두 비공개(0)로 둡니다.
ALTER TABLE statement
  ADD COLUMN open_to_jury TINYINT(1) NOT NULL DEFAULT 0 COMMENT '공개하고 배심원을 받는 데 동의 (양측 모두 1이면 변론 뒤 공개)' AFTER confirmed_at;

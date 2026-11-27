-- =====================================================================
-- 앱 접속 계정 (root 로 한 번만 실행)
--   mysql -u root -p < db/create-user.sql
-- ssafy@% 계정이 없으면 비밀번호 ssafy 로 만들고, enjoytrip DB 의 모든 권한을 줍니다.
-- 이미 ssafy 계정이 있으면 CREATE USER 는 건너뛰고 권한만 줍니다. (비밀번호·다른 권한은 그대로)
--   ※ 다른 DB 의 뷰·프로시저가 ssafy 를 DEFINER 로 쓰고 있으면 CREATE USER IF NOT EXISTS 가
--     오류(4006)를 낼 수 있습니다. 그때는 아래 GRANT 한 줄만 실행하세요.
-- ※ ssafy@localhost 처럼 호스트를 좁힌 계정을 따로 만들면 localhost 접속이 그 계정으로 잡혀
--   기존 ssafy@% 로 보이던 다른 DB 가 안 보이게 되므로 만들지 않습니다.
-- =====================================================================

CREATE USER IF NOT EXISTS 'ssafy'@'%' IDENTIFIED BY 'ssafy';
GRANT ALL PRIVILEGES ON enjoytrip.* TO 'ssafy'@'%';

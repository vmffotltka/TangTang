-- =====================================================================
-- EnjoyTrip DB 한 번에 만들기 (스키마 + 기본 데이터 + 더미 데이터)
--
--   프로젝트 루트(이 db 폴더의 상위)에서 실행합니다. SOURCE 경로가 실행 위치 기준입니다.
--   mysql -u ssafy -p < db/enjoytrip.sql
--
-- ssafy 계정이 없거나 enjoytrip 권한이 없으면 먼저: mysql -u root -p < db/create-user.sql
-- 전국 관광지까지 넣으려면 이어서: mvn -q compile exec:java   (AttractionBulkLoader, 약 5만 건)
-- =====================================================================

SOURCE db/schema.sql
SOURCE db/data-init.sql
SOURCE db/data-dummy.sql

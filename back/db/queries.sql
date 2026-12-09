-- =====================================================================
-- EnjoyTrip DB PJT - 주요 SQL (DAO 가 실행하는 쿼리 + 확인·통계용)
-- 실행: mysql -u ssafy -p enjoytrip < db/queries.sql   (더미 데이터 기준, ? 자리는 예시 값)
-- =====================================================================

SET NAMES utf8mb4;
USE enjoytrip;

-- ---------------------------------------------------------------------
-- 1. 지역별 관광지 (F101~F103) - AttractionDaoImpl.findByRegion
--    idx_attraction_region (sido_code, gugun_code, content_type_id, title) 로 조건 + 정렬을 인덱스에서 처리
-- ---------------------------------------------------------------------
SELECT content_id, content_type_id, title, addr, latitude, longitude
FROM attraction
WHERE sido_code = '26' AND gugun_code = '350' AND content_type_id = 12
ORDER BY title
LIMIT 5;

EXPLAIN SELECT content_id, title FROM attraction
WHERE sido_code = '26' AND gugun_code = '350' AND content_type_id = 12 ORDER BY title LIMIT 300;

-- ---------------------------------------------------------------------
-- 2. 관광지 상세 + 사진 (F112) - AttractionDaoImpl.findById / listImages
-- ---------------------------------------------------------------------
SELECT a.content_id, a.title, ct.content_type_name, s.sido_name, g.gugun_name, a.detail_updated_at,
       (SELECT COUNT(*) FROM attraction_image i WHERE i.content_id = a.content_id) AS image_count
FROM attraction a
JOIN content_type ct ON ct.content_type_id = a.content_type_id
LEFT JOIN sido s ON s.sido_code = a.sido_code
LEFT JOIN gugun g ON g.sido_code = a.sido_code AND g.gugun_code = a.gugun_code
WHERE a.content_id = '126081';

-- ---------------------------------------------------------------------
-- 3. 게시판 목록 (F110) - BoardDaoImpl.listArticle (v_board: 작성자 이름 + 댓글 수)
-- ---------------------------------------------------------------------
SELECT article_no, subject, member_name, comment_count, hit, register_time
FROM v_board
WHERE board_type = 'board' AND (member_id LIKE CONCAT('%', '김싸피', '%') OR member_name LIKE CONCAT('%', '김싸피', '%'))
ORDER BY article_no DESC
LIMIT 0, 10;

-- 댓글 (BoardCommentDaoImpl.listComment)
SELECT c.comment_id, m.member_name, c.content, c.register_time
FROM board_comment c JOIN members m ON m.member_id = c.member_id
WHERE c.article_no = 19
ORDER BY c.comment_id;

-- ---------------------------------------------------------------------
-- 4. 내 여행계획 + 여행지 (F104) - PlanDaoImpl.query (v_trip_plan_place: 여행지 + 관광지 정보)
-- ---------------------------------------------------------------------
SELECT p.plan_id, p.title, p.start_date, p.end_date, p.total_distance, pp.seq, pp.day, pp.title AS place
FROM trip_plan p
LEFT JOIN v_trip_plan_place pp ON pp.plan_id = p.plan_id
WHERE p.member_id = 'ssafy'
ORDER BY p.updated_at DESC, p.plan_id DESC, pp.seq;

-- 여행 거리 다시 계산 (LAG 윈도 함수 + ST_Distance_Sphere) - data-dummy.sql 에서 사용
SELECT plan_id, ROUND(SUM(dist)) AS total_distance_m
FROM (
  SELECT plan_id,
         ST_Distance_Sphere(POINT(longitude, latitude), POINT(LAG(longitude) OVER w, LAG(latitude) OVER w)) AS dist
  FROM v_trip_plan_place
  WINDOW w AS (PARTITION BY plan_id ORDER BY seq)
) d
GROUP BY plan_id;

-- ---------------------------------------------------------------------
-- 5. 여행지 주변 전기차 충전소 (F114 - 관광경로상의 충전소) - ChargerDaoImpl.findNearPlan
--    ① 좌표 사각형으로 후보를 좁히고(idx_station_location) ② 실제 거리 ③ 여행지마다 3곳 (ROW_NUMBER)
--    (충전소는 /plan/chargers 를 한 번 호출해 DB 에 받아 둔 뒤에 결과가 나옵니다)
-- ---------------------------------------------------------------------
WITH near AS (
  SELECT pp.seq, pp.title AS place_title, s.stat_id, s.stat_nm,
         ROUND(ST_Distance_Sphere(POINT(pp.longitude, pp.latitude), POINT(s.longitude, s.latitude))) AS distance,
         COUNT(*) AS total, SUM(c.stat = '2') AS available, MAX(c.output_kw) AS max_output
  FROM v_trip_plan_place pp
  JOIN ev_charger_station s
    ON s.latitude BETWEEN pp.latitude - 0.018 AND pp.latitude + 0.018
   AND s.longitude BETWEEN pp.longitude - 0.023 AND pp.longitude + 0.023
  JOIN ev_charger c ON c.stat_id = s.stat_id
  WHERE pp.plan_id = 1
  GROUP BY pp.seq, pp.title, pp.latitude, pp.longitude, s.stat_id, s.stat_nm, s.latitude, s.longitude
),
ranked AS (
  SELECT near.*, ROW_NUMBER() OVER (PARTITION BY seq ORDER BY available > 0 DESC, distance) AS rn
  FROM near
  WHERE distance <= 2000
)
SELECT seq, place_title, stat_nm, distance, available, total, max_output
FROM ranked WHERE rn <= 3 ORDER BY seq, rn;

-- 구군 충전소 + 충전기 + 코드표 (ChargerDaoImpl.listStations)
SELECT s.stat_nm, c.chger_id, t.type_name, c.output_kw, st.stat_name, c.stat_upd_dt
FROM ev_charger_station s
JOIN ev_charger c ON c.stat_id = s.stat_id
JOIN ev_charger_type t ON t.chger_type = c.chger_type
JOIN ev_charger_status st ON st.stat = c.stat
WHERE s.sido_code = '26' AND s.gugun_code = '350'
ORDER BY s.stat_id, c.chger_id
LIMIT 5;

-- ---------------------------------------------------------------------
-- 6. 날씨 · 일출일몰 (F111, F113) - WeatherDaoImpl
-- ---------------------------------------------------------------------
SELECT fcst_date, tmn, tmx, sky, pty, pop, base_time
FROM weather_forecast WHERE nx = 99 AND ny = 75 AND fcst_date >= CURDATE() ORDER BY fcst_date;

SELECT locdate, location, sunrise, sunset FROM sun_time ORDER BY locdate;

-- ---------------------------------------------------------------------
-- 7. 통계 · 확인
-- ---------------------------------------------------------------------
-- 시도별 · 유형별 관광지 수 (ROLLUP 으로 시도 합계)
SELECT COALESCE(s.sido_name, '(전체)') AS sido, COALESCE(ct.content_type_name, '(합계)') AS type, COUNT(*) AS cnt
FROM attraction a
JOIN sido s ON s.sido_code = a.sido_code
JOIN content_type ct ON ct.content_type_id = a.content_type_id
WHERE a.sido_code IN ('26', '50')
GROUP BY s.sido_name, ct.content_type_name WITH ROLLUP;

-- 회원별 활동 (글 · 댓글 · 여행계획 수)
SELECT m.member_id, m.member_name,
       (SELECT COUNT(*) FROM board b WHERE b.member_id = m.member_id) AS posts,
       (SELECT COUNT(*) FROM board_comment c WHERE c.member_id = m.member_id) AS comments,
       (SELECT COUNT(*) FROM trip_plan p WHERE p.member_id = m.member_id) AS plans
FROM members m
ORDER BY posts DESC;

-- 여러 여행계획에 담긴 인기 여행지
SELECT a.title, COUNT(*) AS plan_count
FROM trip_plan_place pp JOIN attraction a ON a.content_id = pp.content_id
GROUP BY a.content_id, a.title
ORDER BY plan_count DESC, a.title
LIMIT 5;

-- 지역별 뉴스 수 (sido FK)
SELECT s.sido_name, COUNT(n.news_id) AS news
FROM sido s LEFT JOIN news n ON n.sido_code = s.sido_code
GROUP BY s.sido_code, s.sido_name, s.sort_order
HAVING news > 0
ORDER BY s.sort_order;

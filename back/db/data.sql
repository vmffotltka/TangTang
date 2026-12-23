-- =====================================================================
-- 사소한 분쟁 재판소 - 시연용 초기 데이터
--   schema.sql 다음에 실행: mysql -u ssafy -p court < db/data.sql
--   계정: admin@court.kr / admin1234 (관리자), user01@court.kr ~ user40@court.kr / pass1234
--   날짜는 적재한 날 기준 상대값 - 지난주(월~일)에 선고된 사건이 있어 주간 판례집 Job 을 바로 돌려 볼 수 있습니다.
--   배심원 Elo 는 선고 순서대로 미리 정산해 두었습니다. 판례 벡터 · 일치율은 랭킹 정산 Job(rankingJob) 이 채웁니다.
-- 이 파일은 생성기로 만든 시연 데이터입니다. 실제 인물 · 사건과 관계없습니다.
-- =====================================================================
USE court;
SET NAMES utf8mb4;
SET FOREIGN_KEY_CHECKS = 0;
TRUNCATE TABLE llm_call_log; TRUNCATE TABLE batch_log; TRUNCATE TABLE report; TRUNCATE TABLE qna; TRUNCATE TABLE comment;
TRUNCATE TABLE board; TRUNCATE TABLE notice; TRUNCATE TABLE weekly_report; TRUNCATE TABLE news_source; TRUNCATE TABLE elo_history;
TRUNCATE TABLE precedent_idf; TRUNCATE TABLE precedent_vector; TRUNCATE TABLE match_stats; TRUNCATE TABLE appeal; TRUNCATE TABLE verdict;
TRUNCATE TABLE reaction; TRUNCATE TABLE jury_vote; TRUNCATE TABLE argument; TRUNCATE TABLE statement_item; TRUNCATE TABLE statement;
TRUNCATE TABLE live_juror; TRUNCATE TABLE live_round; TRUNCATE TABLE live_session; TRUNCATE TABLE case_access;
TRUNCATE TABLE consult_message; TRUNCATE TABLE trial_case; TRUNCATE TABLE member;
SET FOREIGN_KEY_CHECKS = 1;

-- 지난주 월요일 00:00
SET @lw = TIMESTAMP(DATE_SUB(CURDATE(), INTERVAL WEEKDAY(CURDATE()) + 7 DAY));

-- 회원 (관리자 1 + 배심원 40)
INSERT INTO member (member_id, email, password, nickname, role, created_at) VALUES
  (1, 'admin@court.kr', '$2a$10$Cj/fb0zHiEXF2C.M7RumCe7SV5IJpeXuk2RUCFa1yT9pjoq6GtuLi', '재판소관리자', 'ADMIN', DATE_SUB(@lw, INTERVAL 40 DAY)),
  (2, 'user01@court.kr', '$2a$10$GGd4.1lgYng5tfVGwE.NROrf9JnnJOXLGITAdeCsICV0dsi8Ys3ly', '깻잎논쟁러', 'USER', DATE_SUB(@lw, INTERVAL 60 DAY)),
  (3, 'user02@court.kr', '$2a$10$GGd4.1lgYng5tfVGwE.NROrf9JnnJOXLGITAdeCsICV0dsi8Ys3ly', '탕수육찍먹파', 'USER', DATE_SUB(@lw, INTERVAL 59 DAY)),
  (4, 'user03@court.kr', '$2a$10$GGd4.1lgYng5tfVGwE.NROrf9JnnJOXLGITAdeCsICV0dsi8Ys3ly', '민트초코수호자', 'USER', DATE_SUB(@lw, INTERVAL 58 DAY)),
  (5, 'user04@court.kr', '$2a$10$GGd4.1lgYng5tfVGwE.NROrf9JnnJOXLGITAdeCsICV0dsi8Ys3ly', '정시퇴근요정', 'USER', DATE_SUB(@lw, INTERVAL 57 DAY)),
  (6, 'user05@court.kr', '$2a$10$GGd4.1lgYng5tfVGwE.NROrf9JnnJOXLGITAdeCsICV0dsi8Ys3ly', '더치페이장인', 'USER', DATE_SUB(@lw, INTERVAL 56 DAY)),
  (7, 'user06@court.kr', '$2a$10$GGd4.1lgYng5tfVGwE.NROrf9JnnJOXLGITAdeCsICV0dsi8Ys3ly', '양말뒤집개', 'USER', DATE_SUB(@lw, INTERVAL 55 DAY)),
  (8, 'user07@court.kr', '$2a$10$GGd4.1lgYng5tfVGwE.NROrf9JnnJOXLGITAdeCsICV0dsi8Ys3ly', '카톡읽씹금지', 'USER', DATE_SUB(@lw, INTERVAL 54 DAY)),
  (9, 'user08@court.kr', '$2a$10$GGd4.1lgYng5tfVGwE.NROrf9JnnJOXLGITAdeCsICV0dsi8Ys3ly', '배달팁감별사', 'USER', DATE_SUB(@lw, INTERVAL 53 DAY)),
  (10, 'user09@court.kr', '$2a$10$GGd4.1lgYng5tfVGwE.NROrf9JnnJOXLGITAdeCsICV0dsi8Ys3ly', '층간소음연구가', 'USER', DATE_SUB(@lw, INTERVAL 52 DAY)),
  (11, 'user10@court.kr', '$2a$10$GGd4.1lgYng5tfVGwE.NROrf9JnnJOXLGITAdeCsICV0dsi8Ys3ly', '우산반납러', 'USER', DATE_SUB(@lw, INTERVAL 51 DAY)),
  (12, 'user11@court.kr', '$2a$10$GGd4.1lgYng5tfVGwE.NROrf9JnnJOXLGITAdeCsICV0dsi8Ys3ly', '냉장고정리왕', 'USER', DATE_SUB(@lw, INTERVAL 50 DAY)),
  (13, 'user12@court.kr', '$2a$10$GGd4.1lgYng5tfVGwE.NROrf9JnnJOXLGITAdeCsICV0dsi8Ys3ly', '주말늦잠러', 'USER', DATE_SUB(@lw, INTERVAL 49 DAY)),
  (14, 'user13@court.kr', '$2a$10$GGd4.1lgYng5tfVGwE.NROrf9JnnJOXLGITAdeCsICV0dsi8Ys3ly', '단톡방관찰자', 'USER', DATE_SUB(@lw, INTERVAL 48 DAY)),
  (15, 'user14@court.kr', '$2a$10$GGd4.1lgYng5tfVGwE.NROrf9JnnJOXLGITAdeCsICV0dsi8Ys3ly', '분리수거반장', 'USER', DATE_SUB(@lw, INTERVAL 47 DAY)),
  (16, 'user15@court.kr', '$2a$10$GGd4.1lgYng5tfVGwE.NROrf9JnnJOXLGITAdeCsICV0dsi8Ys3ly', '택배지킴이', 'USER', DATE_SUB(@lw, INTERVAL 46 DAY)),
  (17, 'user16@court.kr', '$2a$10$GGd4.1lgYng5tfVGwE.NROrf9JnnJOXLGITAdeCsICV0dsi8Ys3ly', '라면물조절사', 'USER', DATE_SUB(@lw, INTERVAL 45 DAY)),
  (18, 'user17@court.kr', '$2a$10$GGd4.1lgYng5tfVGwE.NROrf9JnnJOXLGITAdeCsICV0dsi8Ys3ly', '에어컨27도파', 'USER', DATE_SUB(@lw, INTERVAL 44 DAY)),
  (19, 'user18@court.kr', '$2a$10$GGd4.1lgYng5tfVGwE.NROrf9JnnJOXLGITAdeCsICV0dsi8Ys3ly', '엘리베이터매너', 'USER', DATE_SUB(@lw, INTERVAL 43 DAY)),
  (20, 'user19@court.kr', '$2a$10$GGd4.1lgYng5tfVGwE.NROrf9JnnJOXLGITAdeCsICV0dsi8Ys3ly', '생일챙김러', 'USER', DATE_SUB(@lw, INTERVAL 42 DAY)),
  (21, 'user20@court.kr', '$2a$10$GGd4.1lgYng5tfVGwE.NROrf9JnnJOXLGITAdeCsICV0dsi8Ys3ly', '소소한판사', 'USER', DATE_SUB(@lw, INTERVAL 41 DAY)),
  (22, 'user21@court.kr', '$2a$10$GGd4.1lgYng5tfVGwE.NROrf9JnnJOXLGITAdeCsICV0dsi8Ys3ly', '반반치킨러', 'USER', DATE_SUB(@lw, INTERVAL 40 DAY)),
  (23, 'user22@court.kr', '$2a$10$GGd4.1lgYng5tfVGwE.NROrf9JnnJOXLGITAdeCsICV0dsi8Ys3ly', '우유먼저파', 'USER', DATE_SUB(@lw, INTERVAL 39 DAY)),
  (24, 'user23@court.kr', '$2a$10$GGd4.1lgYng5tfVGwE.NROrf9JnnJOXLGITAdeCsICV0dsi8Ys3ly', '주차선수호', 'USER', DATE_SUB(@lw, INTERVAL 38 DAY)),
  (25, 'user24@court.kr', '$2a$10$GGd4.1lgYng5tfVGwE.NROrf9JnnJOXLGITAdeCsICV0dsi8Ys3ly', '조용한방청객', 'USER', DATE_SUB(@lw, INTERVAL 37 DAY)),
  (26, 'user25@court.kr', '$2a$10$GGd4.1lgYng5tfVGwE.NROrf9JnnJOXLGITAdeCsICV0dsi8Ys3ly', '공정한한표', 'USER', DATE_SUB(@lw, INTERVAL 36 DAY)),
  (27, 'user26@court.kr', '$2a$10$GGd4.1lgYng5tfVGwE.NROrf9JnnJOXLGITAdeCsICV0dsi8Ys3ly', '커피셔틀', 'USER', DATE_SUB(@lw, INTERVAL 35 DAY)),
  (28, 'user27@court.kr', '$2a$10$GGd4.1lgYng5tfVGwE.NROrf9JnnJOXLGITAdeCsICV0dsi8Ys3ly', '기차창가석', 'USER', DATE_SUB(@lw, INTERVAL 34 DAY)),
  (29, 'user28@court.kr', '$2a$10$GGd4.1lgYng5tfVGwE.NROrf9JnnJOXLGITAdeCsICV0dsi8Ys3ly', '답장빠른편', 'USER', DATE_SUB(@lw, INTERVAL 33 DAY)),
  (30, 'user29@court.kr', '$2a$10$GGd4.1lgYng5tfVGwE.NROrf9JnnJOXLGITAdeCsICV0dsi8Ys3ly', '회식불참러', 'USER', DATE_SUB(@lw, INTERVAL 32 DAY)),
  (31, 'user30@court.kr', '$2a$10$GGd4.1lgYng5tfVGwE.NROrf9JnnJOXLGITAdeCsICV0dsi8Ys3ly', '물티슈챙김', 'USER', DATE_SUB(@lw, INTERVAL 31 DAY)),
  (32, 'user31@court.kr', '$2a$10$GGd4.1lgYng5tfVGwE.NROrf9JnnJOXLGITAdeCsICV0dsi8Ys3ly', '신발정리왕', 'USER', DATE_SUB(@lw, INTERVAL 30 DAY)),
  (33, 'user32@court.kr', '$2a$10$GGd4.1lgYng5tfVGwE.NROrf9JnnJOXLGITAdeCsICV0dsi8Ys3ly', '휴지심교체', 'USER', DATE_SUB(@lw, INTERVAL 29 DAY)),
  (34, 'user33@court.kr', '$2a$10$GGd4.1lgYng5tfVGwE.NROrf9JnnJOXLGITAdeCsICV0dsi8Ys3ly', '장바구니파', 'USER', DATE_SUB(@lw, INTERVAL 28 DAY)),
  (35, 'user34@court.kr', '$2a$10$GGd4.1lgYng5tfVGwE.NROrf9JnnJOXLGITAdeCsICV0dsi8Ys3ly', '알람다섯개', 'USER', DATE_SUB(@lw, INTERVAL 27 DAY)),
  (36, 'user35@court.kr', '$2a$10$GGd4.1lgYng5tfVGwE.NROrf9JnnJOXLGITAdeCsICV0dsi8Ys3ly', '월요병환자', 'USER', DATE_SUB(@lw, INTERVAL 26 DAY)),
  (37, 'user36@court.kr', '$2a$10$GGd4.1lgYng5tfVGwE.NROrf9JnnJOXLGITAdeCsICV0dsi8Ys3ly', '동네고양이', 'USER', DATE_SUB(@lw, INTERVAL 25 DAY)),
  (38, 'user37@court.kr', '$2a$10$GGd4.1lgYng5tfVGwE.NROrf9JnnJOXLGITAdeCsICV0dsi8Ys3ly', '버스앞자리', 'USER', DATE_SUB(@lw, INTERVAL 24 DAY)),
  (39, 'user38@court.kr', '$2a$10$GGd4.1lgYng5tfVGwE.NROrf9JnnJOXLGITAdeCsICV0dsi8Ys3ly', '계란반숙파', 'USER', DATE_SUB(@lw, INTERVAL 23 DAY)),
  (40, 'user39@court.kr', '$2a$10$GGd4.1lgYng5tfVGwE.NROrf9JnnJOXLGITAdeCsICV0dsi8Ys3ly', '조별과제장', 'USER', DATE_SUB(@lw, INTERVAL 22 DAY)),
  (41, 'user40@court.kr', '$2a$10$GGd4.1lgYng5tfVGwE.NROrf9JnnJOXLGITAdeCsICV0dsi8Ys3ly', '평화주의자', 'USER', DATE_SUB(@lw, INTERVAL 21 DAY));

-- 사건 (선고 16 · 심리 중 3 · 변론 중 1 · 상담 중 1 · 접수 1 + 시연 재판 40건)
INSERT INTO trial_case (case_id, case_no, title, category, summary, type, status, plaintiff_id, defendant_id, invite_code, response_deadline, vote_deadline,
  current_round, up_count, down_count, wilson_score, view_count, source_news_id, recess_count, blinded, sentenced_at, created_at) VALUES
  (1, CONCAT(YEAR(DATE_SUB(DATE_ADD(@lw, INTERVAL 18 HOUR), INTERVAL 50 HOUR)), '가소', 1), '친구 생일 선물, 받은 만큼 돌려줘야 하나', '친구', '원고는 피고 생일에 5만 원 상당의 향수를 선물했으나 피고는 원고 생일에 1만 원 기프티콘을 보냈다.', 'PUBLIC', 'SENTENCED', 32, 29, NULL, NULL, DATE_SUB(DATE_ADD(@lw, INTERVAL 18 HOUR), INTERVAL 1 HOUR), 3, 41, 6, 0, 201, NULL, 0, 0, DATE_ADD(@lw, INTERVAL 18 HOUR), DATE_SUB(DATE_ADD(@lw, INTERVAL 18 HOUR), INTERVAL 50 HOUR)),
  (2, CONCAT(YEAR(DATE_SUB(DATE_ADD(@lw, INTERVAL 42 HOUR), INTERVAL 50 HOUR)), '가소', 2), '탕수육 소스, 묻지도 않고 부어 버린 동기', '음식', '회식 자리에서 피고가 원고에게 묻지 않고 탕수육 전체에 소스를 부어 원고가 먹지 못했다.', 'PUBLIC', 'SENTENCED', 38, 19, NULL, NULL, DATE_SUB(DATE_ADD(@lw, INTERVAL 42 HOUR), INTERVAL 1 HOUR), 3, 77, 9, 0, 345, NULL, 0, 0, DATE_ADD(@lw, INTERVAL 42 HOUR), DATE_SUB(DATE_ADD(@lw, INTERVAL 42 HOUR), INTERVAL 50 HOUR)),
  (3, CONCAT(YEAR(DATE_SUB(DATE_ADD(@lw, INTERVAL 42 HOUR), INTERVAL 50 HOUR)), '가소', 3), '퇴근 10분 전 업무 지시, 받아야 하나', '직장', '피고(팀장)가 퇴근 10분 전에 다음 날 오전까지의 보고서 수정을 지시해 원고가 1시간 늦게 퇴근했다.', 'PUBLIC', 'SENTENCED', 27, 15, NULL, NULL, DATE_SUB(DATE_ADD(@lw, INTERVAL 42 HOUR), INTERVAL 1 HOUR), 3, 63, 5, 0, 289, NULL, 0, 0, DATE_ADD(@lw, INTERVAL 42 HOUR), DATE_SUB(DATE_ADD(@lw, INTERVAL 42 HOUR), INTERVAL 50 HOUR)),
  (4, CONCAT(YEAR(DATE_SUB(DATE_ADD(@lw, INTERVAL 66 HOUR), INTERVAL 50 HOUR)), '가소', 4), '더치페이 계산, 술 안 마신 사람도 똑같이?', '돈', '모임 회비를 1/N로 나누자 술을 마시지 않은 원고가 술값을 빼 달라고 요구했다.', 'PUBLIC', 'SENTENCED', 3, 24, NULL, NULL, DATE_SUB(DATE_ADD(@lw, INTERVAL 66 HOUR), INTERVAL 1 HOUR), 3, 58, 7, 0, 269, NULL, 0, 0, DATE_ADD(@lw, INTERVAL 66 HOUR), DATE_SUB(DATE_ADD(@lw, INTERVAL 66 HOUR), INTERVAL 50 HOUR)),
  (5, CONCAT(YEAR(DATE_SUB(DATE_ADD(@lw, INTERVAL 66 HOUR), INTERVAL 50 HOUR)), '가소', 5), '층간소음, 밤 10시 세탁기는 괜찮나', '이웃', '아래층 원고가 위층 피고에게 밤 10시 이후 세탁기 사용을 자제해 달라고 요구했다.', 'PUBLIC', 'SENTENCED', 5, 26, NULL, NULL, DATE_SUB(DATE_ADD(@lw, INTERVAL 66 HOUR), INTERVAL 1 HOUR), 3, 49, 8, 0, 233, NULL, 0, 0, DATE_ADD(@lw, INTERVAL 66 HOUR), DATE_SUB(DATE_ADD(@lw, INTERVAL 66 HOUR), INTERVAL 50 HOUR)),
  (6, CONCAT(YEAR(DATE_SUB(DATE_ADD(@lw, INTERVAL 90 HOUR), INTERVAL 50 HOUR)), '가소', 6), '카톡 읽고 이틀 동안 답장 안 한 연인', '연애', '원고가 보낸 메시지를 피고가 읽고도 이틀간 답하지 않아 다툼이 생겼다.', 'PUBLIC', 'SENTENCED', 33, 23, NULL, NULL, DATE_SUB(DATE_ADD(@lw, INTERVAL 90 HOUR), INTERVAL 1 HOUR), 3, 88, 12, 0, 389, NULL, 0, 0, DATE_ADD(@lw, INTERVAL 90 HOUR), DATE_SUB(DATE_ADD(@lw, INTERVAL 90 HOUR), INTERVAL 50 HOUR)),
  (7, CONCAT(YEAR(DATE_SUB(DATE_ADD(@lw, INTERVAL 90 HOUR), INTERVAL 50 HOUR)), '가소', 7), '공용 냉장고 내 푸딩을 먹은 룸메이트', '생활', '피고가 공용 냉장고에 있던 원고의 푸딩을 이름표가 없다는 이유로 먹었다.', 'PUBLIC', 'SENTENCED', 35, 15, NULL, NULL, DATE_SUB(DATE_ADD(@lw, INTERVAL 90 HOUR), INTERVAL 1 HOUR), 3, 35, 3, 0, 177, NULL, 0, 0, DATE_ADD(@lw, INTERVAL 90 HOUR), DATE_SUB(DATE_ADD(@lw, INTERVAL 90 HOUR), INTERVAL 50 HOUR)),
  (8, CONCAT(YEAR(DATE_SUB(DATE_ADD(@lw, INTERVAL 114 HOUR), INTERVAL 50 HOUR)), '가소', 8), '부모님 용돈, 형제끼리 똑같이 내야 하나', '가족', '원고(형)는 매달 부모님 용돈을 똑같이 나누자고 하지만 피고(동생)는 소득 비율로 내자고 한다.', 'PUBLIC', 'SENTENCED', 16, 24, NULL, NULL, DATE_SUB(DATE_ADD(@lw, INTERVAL 114 HOUR), INTERVAL 1 HOUR), 3, 52, 4, 0, 245, NULL, 0, 0, DATE_ADD(@lw, INTERVAL 114 HOUR), DATE_SUB(DATE_ADD(@lw, INTERVAL 114 HOUR), INTERVAL 50 HOUR)),
  (9, CONCAT(YEAR(DATE_SUB(DATE_ADD(@lw, INTERVAL 114 HOUR), INTERVAL 50 HOUR)), '가소', 9), '빌려 간 우산, 비 그친 뒤 안 돌려준 동료', '직장', '피고가 원고의 장우산을 빌려 간 뒤 2주째 돌려주지 않고 있다.', 'PUBLIC', 'SENTENCED', 38, 23, NULL, NULL, DATE_SUB(DATE_ADD(@lw, INTERVAL 114 HOUR), INTERVAL 1 HOUR), 3, 66, 4, 0, 301, NULL, 0, 0, DATE_ADD(@lw, INTERVAL 114 HOUR), DATE_SUB(DATE_ADD(@lw, INTERVAL 114 HOUR), INTERVAL 50 HOUR)),
  (10, CONCAT(YEAR(DATE_SUB(DATE_ADD(@lw, INTERVAL 138 HOUR), INTERVAL 50 HOUR)), '가소', 10), '에어컨 온도, 18도 vs 27도', '생활', '사무실 에어컨 온도를 두고 더위를 타는 원고와 추위를 타는 피고가 다투었다.', 'PUBLIC', 'SENTENCED', 39, 33, NULL, NULL, DATE_SUB(DATE_ADD(@lw, INTERVAL 138 HOUR), INTERVAL 1 HOUR), 3, 92, 6, 0, 405, NULL, 0, 0, DATE_ADD(@lw, INTERVAL 138 HOUR), DATE_SUB(DATE_ADD(@lw, INTERVAL 138 HOUR), INTERVAL 50 HOUR)),
  (11, CONCAT(YEAR(DATE_SUB(DATE_ADD(@lw, INTERVAL 138 HOUR), INTERVAL 50 HOUR)), '가소', 11), '단톡방 투표 없이 정한 여행지', '친구', '피고가 단톡방에서 투표 없이 여행지를 정하고 숙소를 예약해 원고가 반발했다.', 'PUBLIC', 'SENTENCED', 22, 28, NULL, NULL, DATE_SUB(DATE_ADD(@lw, INTERVAL 138 HOUR), INTERVAL 1 HOUR), 3, 44, 7, 0, 213, NULL, 0, 0, DATE_ADD(@lw, INTERVAL 138 HOUR), DATE_SUB(DATE_ADD(@lw, INTERVAL 138 HOUR), INTERVAL 50 HOUR)),
  (12, CONCAT(YEAR(DATE_SUB(DATE_ADD(@lw, INTERVAL 162 HOUR), INTERVAL 50 HOUR)), '가소', 12), '배달 음식 마지막 한 조각의 주인', '음식', '함께 시킨 피자의 마지막 조각을 피고가 묻지 않고 먹어 다툼이 생겼다.', 'PUBLIC', 'SENTENCED', 33, 41, NULL, NULL, DATE_SUB(DATE_ADD(@lw, INTERVAL 162 HOUR), INTERVAL 1 HOUR), 3, 71, 10, 0, 321, NULL, 0, 0, DATE_ADD(@lw, INTERVAL 162 HOUR), DATE_SUB(DATE_ADD(@lw, INTERVAL 162 HOUR), INTERVAL 50 HOUR)),
  (13, CONCAT(YEAR(DATE_SUB(DATE_ADD(@lw, INTERVAL -102 HOUR), INTERVAL 50 HOUR)), '가소', 13), '중고 거래, 직거래 약속 30분 지각', '돈', '중고 거래 직거래에 피고가 30분 늦게 나타나 원고가 택시비를 요구했다.', 'PUBLIC', 'SENTENCED', 11, 39, NULL, NULL, DATE_SUB(DATE_ADD(@lw, INTERVAL -102 HOUR), INTERVAL 1 HOUR), 3, 33, 4, 0, 169, NULL, 0, 0, DATE_ADD(@lw, INTERVAL -102 HOUR), DATE_SUB(DATE_ADD(@lw, INTERVAL -102 HOUR), INTERVAL 50 HOUR)),
  (14, CONCAT(YEAR(DATE_SUB(DATE_ADD(@lw, INTERVAL -126 HOUR), INTERVAL 50 HOUR)), '가소', 14), '엘리베이터 잡아 두기, 몇 초까지 괜찮나', '이웃', '피고가 이삿짐을 옮기며 엘리베이터를 수시로 잡아 두어 원고가 출근에 늦었다.', 'PUBLIC', 'SENTENCED', 4, 31, NULL, NULL, DATE_SUB(DATE_ADD(@lw, INTERVAL -126 HOUR), INTERVAL 1 HOUR), 3, 27, 3, 0, 145, NULL, 0, 0, DATE_ADD(@lw, INTERVAL -126 HOUR), DATE_SUB(DATE_ADD(@lw, INTERVAL -126 HOUR), INTERVAL 50 HOUR)),
  (15, CONCAT(YEAR(DATE_SUB(DATE_ADD(@lw, INTERVAL -198 HOUR), INTERVAL 50 HOUR)), '가소', 15), '결혼식 축의금, 5만 원 vs 10만 원', '친구', '원고는 피고 결혼식에 10만 원을 냈는데 피고는 원고 결혼식에 5만 원을 냈다.', 'PUBLIC', 'SENTENCED', 7, 28, NULL, NULL, DATE_SUB(DATE_ADD(@lw, INTERVAL -198 HOUR), INTERVAL 1 HOUR), 3, 95, 14, 0, 417, NULL, 0, 0, DATE_ADD(@lw, INTERVAL -198 HOUR), DATE_SUB(DATE_ADD(@lw, INTERVAL -198 HOUR), INTERVAL 50 HOUR)),
  (16, CONCAT(YEAR(DATE_SUB(DATE_ADD(@lw, INTERVAL -270 HOUR), INTERVAL 50 HOUR)), '가소', 16), '헬스장 기구 독점, 휴대폰 보며 20분', '생활', '피고가 헬스장 벤치에서 휴대폰을 보며 오래 쉬어 원고가 기다렸다.', 'PUBLIC', 'SENTENCED', 29, 19, NULL, NULL, DATE_SUB(DATE_ADD(@lw, INTERVAL -270 HOUR), INTERVAL 1 HOUR), 3, 46, 5, 0, 221, NULL, 0, 0, DATE_ADD(@lw, INTERVAL -270 HOUR), DATE_SUB(DATE_ADD(@lw, INTERVAL -270 HOUR), INTERVAL 50 HOUR)),
  (17, CONCAT(YEAR(DATE_SUB(NOW(), INTERVAL 30 HOUR)), '가소', 17), '반려견 산책 중 다른 집 화단에 들어간 개', '이웃', '원고는 피고의 반려견이 화단 꽃을 밟았다며 보상을 요구했다.', 'PUBLIC', 'DELIBERATING', 22, 5, NULL, NULL, DATE_SUB(NOW(), INTERVAL 1 HOUR), 3, 22, 2, 0, 77, NULL, 0, 0, NULL, DATE_SUB(NOW(), INTERVAL 30 HOUR)),
  (18, CONCAT(YEAR(DATE_SUB(NOW(), INTERVAL 30 HOUR)), '가소', 18), '조별 과제 무임승차, 이름 빼도 되나', '직장', '원고는 과제에 거의 참여하지 않은 피고의 이름을 최종 보고서에서 빼려 한다.', 'PUBLIC', 'DELIBERATING', 3, 21, NULL, NULL, DATE_SUB(NOW(), INTERVAL 30 MINUTE), 3, 31, 3, 0, 104, NULL, 0, 0, NULL, DATE_SUB(NOW(), INTERVAL 30 HOUR)),
  (19, CONCAT(YEAR(DATE_SUB(NOW(), INTERVAL 30 HOUR)), '가소', 19), '전 애인에게 받은 선물, 돌려줘야 하나', '연애', '헤어진 뒤 원고가 피고에게 커플링을 돌려 달라고 요구했다.', 'PUBLIC', 'DELIBERATING', 39, 9, NULL, NULL, DATE_ADD(NOW(), INTERVAL 20 HOUR), 3, 54, 6, 0, 173, NULL, 0, 0, NULL, DATE_SUB(NOW(), INTERVAL 30 HOUR)),
  (20, CONCAT(YEAR(DATE_SUB(NOW(), INTERVAL 5 HOUR)), '가소', 20), '회사 탕비실 커피, 혼자 다 마신 신입', '직장', '원고는 탕비실 캡슐 커피를 하루 여섯 개씩 마시는 피고에게 자제를 요구했다.', 'PRIVATE', 'ARGUING', 39, 29, NULL, NULL, NULL, 1, 12, 1, 0, 40, NULL, 0, 0, NULL, DATE_SUB(NOW(), INTERVAL 5 HOUR)),
  (21, CONCAT(YEAR(DATE_SUB(NOW(), INTERVAL 30 HOUR)), '가소', 21), '빌려준 게임기, 석 달째 감감무소식', '친구', '원고는 피고에게 빌려준 게임기를 석 달째 돌려받지 못했다.', 'PRIVATE', 'CONSULTING', 29, 21, 'GAME0DEMO01', DATE_SUB(NOW(), INTERVAL 6 HOUR), NULL, 0, 5, 0, 0, 9, NULL, 0, 0, NULL, DATE_SUB(NOW(), INTERVAL 30 HOUR)),
  (22, CONCAT(YEAR(NOW()), '가소', 22), '아침마다 내 자리에 앉아 있는 옆 팀 동료', '직장', '원고 출근 전 피고가 원고 자리의 듀얼 모니터를 쓰고 있다.', 'PRIVATE', 'FILED', 2, NULL, 'DESKDEMO002', DATE_ADD(NOW(), INTERVAL 20 HOUR), NULL, 0, 2, 0, 0, 3, NULL, 0, 0, NULL, DATE_SUB(NOW(), INTERVAL 4 HOUR)),
  (23, CONCAT(YEAR(DATE_SUB(DATE_ADD(@lw, INTERVAL -26160 MINUTE), INTERVAL 3000 MINUTE)), '가소', 23), '새벽 4시간 줄 서서 사 준 한정판, 리셀 수익 30%를 달라는 친구', '돈', '친구 부탁으로 새벽 5시부터 4시간 줄을 서서 한정판 운동화를 대신 사 줬습니다. 친구는 그걸 정가의 10배에 되팔았어요. 제 시간과 노력이 없었으면 생기지 않았을 수익이니 30%는 나눠 달라고 했더니 거절당했습니다.', 'PUBLIC', 'SENTENCED', 10, 27, NULL, NULL, DATE_SUB(DATE_ADD(@lw, INTERVAL -26160 MINUTE), INTERVAL 40 MINUTE), 3, 67, 9, 0.790006, 375, NULL, 0, 0, DATE_ADD(@lw, INTERVAL -26160 MINUTE), DATE_SUB(DATE_ADD(@lw, INTERVAL -26160 MINUTE), INTERVAL 3000 MINUTE)),
  (24, CONCAT(YEAR(DATE_SUB(DATE_ADD(@lw, INTERVAL -23220 MINUTE), INTERVAL 3037 MINUTE)), '가소', 24), '이사하며 버린 의자, 친구가 주워서 30만 원에 판매', '친구', '이사하면서 낡은 의자를 폐기물 스티커까지 붙여서 내놨는데, 그걸 친구가 가져가서 30만 원에 팔았어요. 알고 보니 꽤 유명한 디자이너 의자였대요. 그런 줄 알았으면 안 버렸을 거고, 친구라면 말해 줬어야죠. 판매 수익 절반을 달라고 했습니다.', 'PUBLIC', 'SENTENCED', 26, 37, NULL, NULL, DATE_SUB(DATE_ADD(@lw, INTERVAL -23220 MINUTE), INTERVAL 40 MINUTE), 3, 72, 8, 0.814891, 407, NULL, 0, 0, DATE_ADD(@lw, INTERVAL -23220 MINUTE), DATE_SUB(DATE_ADD(@lw, INTERVAL -23220 MINUTE), INTERVAL 3037 MINUTE)),
  (25, CONCAT(YEAR(DATE_SUB(DATE_ADD(@lw, INTERVAL -21900 MINUTE), INTERVAL 3074 MINUTE)), '가소', 25), '하객 200명 앞 결혼식 슬라이드쇼에 나온 내 흑역사', '친구', '친구 결혼식 슬라이드쇼에 제 고등학교 시절 흑역사 사진이 크게 나왔습니다. 하객 200명이 다 봤어요. 그 사진은 친구들끼리만 보는 공유 앨범에 올린 건데, 허락도 없이 썼습니다. 단톡방에서 공개 사과하고, 영상 원본에서 사진을 빼 달라고 했어요.', 'PUBLIC', 'SENTENCED', 25, 12, NULL, NULL, DATE_SUB(DATE_ADD(@lw, INTERVAL -21900 MINUTE), INTERVAL 40 MINUTE), 3, 91, 7, 0.859838, 509, NULL, 0, 0, DATE_ADD(@lw, INTERVAL -21900 MINUTE), DATE_SUB(DATE_ADD(@lw, INTERVAL -21900 MINUTE), INTERVAL 3074 MINUTE)),
  (26, CONCAT(YEAR(DATE_SUB(DATE_ADD(@lw, INTERVAL -18870 MINUTE), INTERVAL 3111 MINUTE)), '가소', 26), '"네고 사절"이라 써놨는데 거절했다고 비매너 후기', '생활', '중고거래 앱에 원목 수납장을 올리면서 "네고 사절, 가격 이미 낮게 올렸어요"라고 적었습니다. 그런데 3만 원 깎아 달라는 채팅이 와서 거절했더니, 거래가 끝난 뒤 저에게 "응답이 불친절해요" 비매너 후기를 남겼습니다.', 'PUBLIC', 'SENTENCED', 35, 18, NULL, NULL, DATE_SUB(DATE_ADD(@lw, INTERVAL -18870 MINUTE), INTERVAL 40 MINUTE), 3, 44, 6, 0.761949, 281, NULL, 0, 0, DATE_ADD(@lw, INTERVAL -18870 MINUTE), DATE_SUB(DATE_ADD(@lw, INTERVAL -18870 MINUTE), INTERVAL 3111 MINUTE)),
  (27, CONCAT(YEAR(DATE_SUB(DATE_ADD(@lw, INTERVAL -17580 MINUTE), INTERVAL 3148 MINUTE)), '가소', 27), '축의금 5만 원을 50만 원으로 잘못 보냈는데, 돌려 달라고 해도 될까', '돈', '동기 결혼식에 못 가서 모바일 청첩장 계좌로 축의금을 보내다가 0을 하나 더 눌러 50만 원을 보냈습니다. 신혼여행 다녀온 동기에게 45만 원을 돌려 달라고 했더니, 결혼식 끝난 신랑한테 그런 말을 하냐며 서운해합니다.', 'PUBLIC', 'SENTENCED', 35, 25, NULL, NULL, DATE_SUB(DATE_ADD(@lw, INTERVAL -17580 MINUTE), INTERVAL 40 MINUTE), 3, 88, 11, 0.811909, 508, NULL, 0, 0, DATE_ADD(@lw, INTERVAL -17580 MINUTE), DATE_SUB(DATE_ADD(@lw, INTERVAL -17580 MINUTE), INTERVAL 3148 MINUTE)),
  (28, CONCAT(YEAR(DATE_SUB(DATE_ADD(@lw, INTERVAL -15960 MINUTE), INTERVAL 3000 MINUTE)), '가소', 28), '축의금 대신 하루 종일 스냅 촬영, 그래도 축의금 10만 원은 따로?', '돈', '제 결혼식에 사진 하는 동아리 친구가 하루 종일 스냅을 찍어 줬어요. 정말 고마웠는데 축의금은 없었습니다. 촬영은 고맙지만 축의금은 예의의 문제라 따로 해야 한다고 생각해요. 10만 원을 달라고 했더니 친구가 황당해합니다.', 'PUBLIC', 'SENTENCED', 27, 22, NULL, NULL, DATE_SUB(DATE_ADD(@lw, INTERVAL -15960 MINUTE), INTERVAL 40 MINUTE), 3, 83, 12, 0.792077, 490, NULL, 0, 0, DATE_ADD(@lw, INTERVAL -15960 MINUTE), DATE_SUB(DATE_ADD(@lw, INTERVAL -15960 MINUTE), INTERVAL 3000 MINUTE)),
  (29, CONCAT(YEAR(DATE_SUB(DATE_ADD(@lw, INTERVAL -14640 MINUTE), INTERVAL 3037 MINUTE)), '가소', 29), '호의로 산책시켜 준 강아지가 다른 개에게 물림, 병원비 40만 원은?', '이웃', '출장 가면서 같은 아파트 이웃에게 강아지 산책을 부탁했어요. 그런데 산책 중에 다른 개에게 물려서 병원비가 40만 원이 나왔습니다. 맡은 동안 생긴 사고는 맡은 사람 책임이라고 생각해서 병원비 전액을 달라고 했어요.', 'PUBLIC', 'SENTENCED', 17, 3, NULL, NULL, DATE_SUB(DATE_ADD(@lw, INTERVAL -14640 MINUTE), INTERVAL 40 MINUTE), 3, 64, 10, 0.768806, 402, NULL, 0, 0, DATE_ADD(@lw, INTERVAL -14640 MINUTE), DATE_SUB(DATE_ADD(@lw, INTERVAL -14640 MINUTE), INTERVAL 3037 MINUTE)),
  (30, CONCAT(YEAR(DATE_SUB(DATE_ADD(@lw, INTERVAL -13050 MINUTE), INTERVAL 3074 MINUTE)), '가소', 30), '반반 낸 피자, 남은 네 조각을 말없이 싸 간 친구', '음식', '동기랑 라지 피자를 시켜서 3만 2천 원을 반반 냈습니다. 네 조각이 남았는데, 동기가 집에 갈 때 자연스럽게 박스째 들고 갔어요. 먹을 사람이 가져가는 거라는데, 반반 냈으면 물어는 봐야 하지 않나요?', 'PUBLIC', 'SENTENCED', 31, 32, NULL, NULL, DATE_SUB(DATE_ADD(@lw, INTERVAL -13050 MINUTE), INTERVAL 40 MINUTE), 3, 57, 6, 0.807381, 374, NULL, 0, 0, DATE_ADD(@lw, INTERVAL -13050 MINUTE), DATE_SUB(DATE_ADD(@lw, INTERVAL -13050 MINUTE), INTERVAL 3074 MINUTE)),
  (31, CONCAT(YEAR(DATE_SUB(DATE_ADD(@lw, INTERVAL -11700 MINUTE), INTERVAL 3111 MINUTE)), '가소', 31), '취켓팅으로 잡아 준 콘서트 표, 친구가 웃돈 받고 양도', '돈', '콘서트 취소표가 풀리는 새벽에 2시간 동안 새로고침해서 친구 표까지 잡아 줬어요. 그런데 친구가 못 가게 됐다며 그 표를 웃돈 10만 원을 받고 팔았습니다. 제가 잡아 준 표로 돈을 버는 건 아니라고 생각해서 차익 10만 원을 달라고 했어요.', 'PUBLIC', 'SENTENCED', 33, 12, NULL, NULL, DATE_SUB(DATE_ADD(@lw, INTERVAL -11700 MINUTE), INTERVAL 40 MINUTE), 3, 76, 9, 0.810863, 476, NULL, 0, 0, DATE_ADD(@lw, INTERVAL -11700 MINUTE), DATE_SUB(DATE_ADD(@lw, INTERVAL -11700 MINUTE), INTERVAL 3111 MINUTE)),
  (32, CONCAT(YEAR(DATE_SUB(DATE_ADD(@lw, INTERVAL -10620 MINUTE), INTERVAL 3148 MINUTE)), '가소', 32), '무인 아이스크림 가게 이중결제, 하나 더 가져간 손님', '생활', '무인 아이스크림 가게를 운영합니다. CCTV를 보니 한 손님이 2,500원짜리 아이스크림을 두 개 들고 나갔는데 결제는 한 번만 찍혀 있었습니다. 연락이 닿아 물어보니 결제가 두 번 돼서 하나 더 가져갔다는데, 제 쪽 기록에는 이중결제가 없습니다.', 'PUBLIC', 'SENTENCED', 34, 19, NULL, NULL, DATE_SUB(DATE_ADD(@lw, INTERVAL -10620 MINUTE), INTERVAL 40 MINUTE), 3, 52, 7, 0.774761, 363, NULL, 0, 0, DATE_ADD(@lw, INTERVAL -10620 MINUTE), DATE_SUB(DATE_ADD(@lw, INTERVAL -10620 MINUTE), INTERVAL 3148 MINUTE)),
  (33, CONCAT(YEAR(DATE_SUB(DATE_ADD(@lw, INTERVAL -8880 MINUTE), INTERVAL 3000 MINUTE)), '가소', 33), '100만 원 빌려 간 친구가 해외여행 사진을 올렸다', '돈', '친구에게 100만 원을 빌려줬는데, 그 친구 인스타에 일본 여행 사진이 올라왔어요. 여행 갈 돈이 있으면 갚을 돈도 있는 거 아닌가요? 갚기로 한 날은 두 달 남았지만, 신뢰를 깬 거라 지금 당장 갚으라고 했습니다.', 'PUBLIC', 'SENTENCED', 36, 24, NULL, NULL, DATE_SUB(DATE_ADD(@lw, INTERVAL -8880 MINUTE), INTERVAL 40 MINUTE), 3, 95, 14, 0.795894, 585, NULL, 0, 0, DATE_ADD(@lw, INTERVAL -8880 MINUTE), DATE_SUB(DATE_ADD(@lw, INTERVAL -8880 MINUTE), INTERVAL 3000 MINUTE)),
  (34, CONCAT(YEAR(DATE_SUB(DATE_ADD(@lw, INTERVAL -7590 MINUTE), INTERVAL 3037 MINUTE)), '가소', 34), '내 자리로 온 명절 선물세트, 옆자리 동료가 뜯어서 반쯤 씀', '직장', '회사에서 추석 선물세트를 자리마다 나눠줬는데, 제 자리에 놓인 세트를 옆자리 동료가 자기 것인 줄 알고 뜯어서 샴푸랑 바디워시를 반쯤 썼습니다. 동료는 회사가 준 거니 총무팀에서 바꾸면 되지 않냐는데, 저는 똑같은 걸로 새로 사줘야 한다고 생각해요.', 'PUBLIC', 'SENTENCED', 37, 31, NULL, NULL, DATE_SUB(DATE_ADD(@lw, INTERVAL -7590 MINUTE), INTERVAL 40 MINUTE), 3, 49, 5, 0.800899, 362, NULL, 0, 0, DATE_ADD(@lw, INTERVAL -7590 MINUTE), DATE_SUB(DATE_ADD(@lw, INTERVAL -7590 MINUTE), INTERVAL 3037 MINUTE)),
  (35, CONCAT(YEAR(DATE_SUB(DATE_ADD(@lw, INTERVAL -6030 MINUTE), INTERVAL 3074 MINUTE)), '가소', 35), '밤새 고쳐 준 자소서를 친구들에게 돌린 친구', '친구', '취업 준비하는 친구 자소서를 밤새 고쳐 줬어요. 고친 부분이 절반이 넘습니다. 그런데 그 자소서가 다른 친구들 사이에서 "합격 자소서"로 돌고 있더라고요. 공유를 멈추고, 돌릴 거면 "첨삭: 원고"라고 표시해 달라고 했습니다.', 'PUBLIC', 'SENTENCED', 37, 39, NULL, NULL, DATE_SUB(DATE_ADD(@lw, INTERVAL -6030 MINUTE), INTERVAL 40 MINUTE), 3, 69, 8, 0.808154, 469, NULL, 0, 0, DATE_ADD(@lw, INTERVAL -6030 MINUTE), DATE_SUB(DATE_ADD(@lw, INTERVAL -6030 MINUTE), INTERVAL 3074 MINUTE)),
  (36, CONCAT(YEAR(DATE_SUB(DATE_ADD(@lw, INTERVAL -5940 MINUTE), INTERVAL 3111 MINUTE)), '가소', 36), '사과 편지랑 과일 상자는 왔는데, 윗집 소음은 그대로', '이웃', '윗집 아이 뛰는 소리 때문에 관리사무소를 통해 이야기했더니, 윗집에서 정성스러운 사과 편지와 과일 상자를 문 앞에 두고 갔습니다. 그런데 일주일이 지나도 밤 10시 넘어서까지 쿵쿵 소리는 그대로입니다.', 'PUBLIC', 'SENTENCED', 34, 22, NULL, NULL, DATE_SUB(DATE_ADD(@lw, INTERVAL -5940 MINUTE), INTERVAL 40 MINUTE), 3, 84, 7, 0.849639, 551, NULL, 0, 0, DATE_ADD(@lw, INTERVAL -5940 MINUTE), DATE_SUB(DATE_ADD(@lw, INTERVAL -5940 MINUTE), INTERVAL 3111 MINUTE)),
  (37, CONCAT(YEAR(DATE_SUB(DATE_ADD(@lw, INTERVAL -4650 MINUTE), INTERVAL 3148 MINUTE)), '가소', 37), '독립한 지 한 달 만에 내 방을 창고로 바꾼 부모님', '가족', '회사 근처로 독립한 지 한 달 만에 본가에 갔더니 제 방이 김장 용품이랑 운동기구 창고가 되어 있었습니다. 제 책상과 책장은 베란다로 나가 있었어요. 독립했으면 끝이라는데, 그래도 한 달은 너무 빠르지 않나요?', 'PUBLIC', 'SENTENCED', 28, 30, NULL, NULL, DATE_SUB(DATE_ADD(@lw, INTERVAL -4650 MINUTE), INTERVAL 40 MINUTE), 3, 71, 12, 0.764080, 493, NULL, 0, 0, DATE_ADD(@lw, INTERVAL -4650 MINUTE), DATE_SUB(DATE_ADD(@lw, INTERVAL -4650 MINUTE), INTERVAL 3148 MINUTE)),
  (38, CONCAT(YEAR(DATE_SUB(DATE_ADD(@lw, INTERVAL -3120 MINUTE), INTERVAL 3000 MINUTE)), '가소', 38), '출발 3일 전 빠진 친구, 환불 안 되는 숙소비 15만 원은?', '친구', '친구 네 명이 제주도 2박 3일 여행을 가기로 하고 숙소를 60만 원에 잡았어요. 그런데 한 명이 출발 3일 전에 회사 출장 때문에 못 간다고 빠졌습니다. 숙소는 환불이 안 돼서 셋이서 나눠 냈는데, 빠진 친구 몫 15만 원은 내야 한다고 생각해요.', 'PUBLIC', 'SENTENCED', 12, 3, NULL, NULL, DATE_SUB(DATE_ADD(@lw, INTERVAL -3120 MINUTE), INTERVAL 40 MINUTE), 3, 78, 11, 0.792094, 535, NULL, 0, 0, DATE_ADD(@lw, INTERVAL -3120 MINUTE), DATE_SUB(DATE_ADD(@lw, INTERVAL -3120 MINUTE), INTERVAL 3000 MINUTE)),
  (39, CONCAT(YEAR(DATE_SUB(DATE_ADD(@lw, INTERVAL -3000 MINUTE), INTERVAL 3037 MINUTE)), '가소', 39), '전 애인 명의 넷플릭스를 아직 쓰는 애인', '연애', '사귄 지 8개월 된 애인이 아직 전 애인 명의 넷플릭스 계정에 프로필 하나를 받아서 씁니다. 그냥 계정일 뿐이라는데, 로그인할 때마다 전 애인 이름이 뜨는 걸 보면 저는 아직 연결되어 있는 것 같아요.', 'PUBLIC', 'SENTENCED', 14, 41, NULL, NULL, DATE_SUB(DATE_ADD(@lw, INTERVAL -3000 MINUTE), INTERVAL 40 MINUTE), 3, 73, 9, 0.804386, 517, NULL, 0, 0, DATE_ADD(@lw, INTERVAL -3000 MINUTE), DATE_SUB(DATE_ADD(@lw, INTERVAL -3000 MINUTE), INTERVAL 3037 MINUTE)),
  (40, CONCAT(YEAR(DATE_SUB(DATE_ADD(@lw, INTERVAL -1500 MINUTE), INTERVAL 3074 MINUTE)), '가소', 40), '내 이직 소식을 나보다 먼저 단톡방에 올린 친구', '친구', '이직이 확정돼서 가장 친한 친구 한 명에게만 먼저 말했는데, 그 친구가 다음 날 고등학교 동창 단톡방에 "얘 ○○으로 이직한대! 축하해 줘!"라고 올렸습니다. 축하하려던 거라지만, 제 소식은 제가 말하고 싶었어요.', 'PUBLIC', 'SENTENCED', 33, 9, NULL, NULL, DATE_SUB(DATE_ADD(@lw, INTERVAL -1500 MINUTE), INTERVAL 40 MINUTE), 3, 59, 5, 0.829802, 454, NULL, 0, 0, DATE_ADD(@lw, INTERVAL -1500 MINUTE), DATE_SUB(DATE_ADD(@lw, INTERVAL -1500 MINUTE), INTERVAL 3074 MINUTE)),
  (41, CONCAT(YEAR(DATE_SUB(DATE_ADD(@lw, INTERVAL -180 MINUTE), INTERVAL 3111 MINUTE)), '가소', 41), '돈 모아 선물해 준다니까 그냥 현금으로 달라는 생일자', '돈', '친구 다섯이 한 명당 3만 원씩 모아 생일 선물을 사 주려고 했는데, 생일자가 "필요한 거 내가 살게, 그냥 현금으로 보내줘"라고 했습니다. 효율적이라는데, 그럼 그게 선물인가요 송금이지?', 'PUBLIC', 'SENTENCED', 18, 10, NULL, NULL, DATE_SUB(DATE_ADD(@lw, INTERVAL -180 MINUTE), INTERVAL 40 MINUTE), 3, 63, 9, 0.779187, 481, NULL, 0, 0, DATE_ADD(@lw, INTERVAL -180 MINUTE), DATE_SUB(DATE_ADD(@lw, INTERVAL -180 MINUTE), INTERVAL 3111 MINUTE)),
  (42, CONCAT(YEAR(DATE_SUB(DATE_ADD(@lw, INTERVAL -90 MINUTE), INTERVAL 3148 MINUTE)), '가소', 42), '2년 동안 내가 키운 고양이, 이사할 때 누가 데려가나', '생활', '룸메이트가 데려온 고양이를 2년 동안 매일 밥 주고 화장실 치우며 실제로 키운 건 저예요. 고양이도 저를 더 따릅니다. 이제 각자 이사를 하게 됐는데, 고양이는 제가 데려가고 싶어요. 룸메이트는 입양 서류에 자기 이름이 있다며 안 된다고 합니다.', 'PUBLIC', 'SENTENCED', 20, 3, NULL, NULL, DATE_SUB(DATE_ADD(@lw, INTERVAL -90 MINUTE), INTERVAL 40 MINUTE), 3, 102, 13, 0.816159, 683, NULL, 0, 0, DATE_ADD(@lw, INTERVAL -90 MINUTE), DATE_SUB(DATE_ADD(@lw, INTERVAL -90 MINUTE), INTERVAL 3148 MINUTE)),
  (43, CONCAT(YEAR(DATE_SUB(DATE_ADD(@lw, INTERVAL 1200 MINUTE), INTERVAL 3000 MINUTE)), '가소', 43), '내가 불러 준 번호로 복권 3등, 당첨금 절반을 달라', '돈', '점심시간에 회사 동기가 복권 산다길래 번호 여섯 개를 불러 줬어요. 그 번호가 3등에 당첨됐습니다! 당첨금이 150만 원인데, 그 번호는 제 머리에서 나온 거니까 절반은 제 몫이라고 생각해요.', 'PUBLIC', 'SENTENCED', 6, 41, NULL, NULL, DATE_SUB(DATE_ADD(@lw, INTERVAL 1200 MINUTE), INTERVAL 40 MINUTE), 3, 87, 10, 0.820541, 615, NULL, 0, 0, DATE_ADD(@lw, INTERVAL 1200 MINUTE), DATE_SUB(DATE_ADD(@lw, INTERVAL 1200 MINUTE), INTERVAL 3000 MINUTE)),
  (44, CONCAT(YEAR(DATE_SUB(DATE_ADD(@lw, INTERVAL 1320 MINUTE), INTERVAL 3037 MINUTE)), '가소', 44), '부모님 폰 요금이랑 OTT, 몇 년째 나 혼자 내는 중', '가족', '부모님 휴대폰 요금 두 대와 OTT 구독료를 4년째 제 카드로 내고 있습니다. 명절에 우연히 이 이야기가 나왔는데, 언니가 "왜 말을 안 했어, 그럼 알아서 물어봤어야 하는 거야?"라고 합니다. 앞으로라도 나눠 내자고 하고 싶어요.', 'PUBLIC', 'SENTENCED', 41, 8, NULL, NULL, DATE_SUB(DATE_ADD(@lw, INTERVAL 1320 MINUTE), INTERVAL 40 MINUTE), 3, 54, 6, 0.798503, 457, NULL, 0, 0, DATE_ADD(@lw, INTERVAL 1320 MINUTE), DATE_SUB(DATE_ADD(@lw, INTERVAL 1320 MINUTE), INTERVAL 3037 MINUTE)),
  (45, CONCAT(YEAR(DATE_SUB(DATE_ADD(@lw, INTERVAL 2430 MINUTE), INTERVAL 3074 MINUTE)), '가소', 45), '이름 써 둔 푸딩, 유통기한 오늘이라 먹어버린 동료', '음식', '회사 공용 냉장고에 제 이름을 써 붙인 푸딩을 넣어뒀는데, 유통기한이 오늘이라 버려질 것 같아서 먹었다고 동료가 말했습니다. 저는 퇴근 전에 먹으려고 했어요. 버려지느니 먹은 게 낫다는데, 그래도 남의 거잖아요.', 'PUBLIC', 'SENTENCED', 30, 21, NULL, NULL, DATE_SUB(DATE_ADD(@lw, INTERVAL 2430 MINUTE), INTERVAL 40 MINUTE), 3, 69, 8, 0.808154, 539, NULL, 0, 0, DATE_ADD(@lw, INTERVAL 2430 MINUTE), DATE_SUB(DATE_ADD(@lw, INTERVAL 2430 MINUTE), INTERVAL 3074 MINUTE)),
  (46, CONCAT(YEAR(DATE_SUB(DATE_ADD(@lw, INTERVAL 2700 MINUTE), INTERVAL 3111 MINUTE)), '가소', 46), '술자리에서 낸 아이디어로 창업한 친구, 지분 10%를 달라', '직장', '1년 전 술자리에서 "동네 반찬가게 정기배송 앱 만들면 대박일 텐데"라고 제가 처음 말했어요. 그 자리에 있던 전 직장 동료가 그 아이디어로 창업해서 지금 투자를 받는 단계입니다. 핵심 아이디어는 제 것이고 녹음도 있으니 지분 10%를 달라고 했어요.', 'PUBLIC', 'SENTENCED', 23, 37, NULL, NULL, DATE_SUB(DATE_ADD(@lw, INTERVAL 2700 MINUTE), INTERVAL 40 MINUTE), 3, 93, 15, 0.783424, 666, NULL, 0, 0, DATE_ADD(@lw, INTERVAL 2700 MINUTE), DATE_SUB(DATE_ADD(@lw, INTERVAL 2700 MINUTE), INTERVAL 3111 MINUTE)),
  (47, CONCAT(YEAR(DATE_SUB(DATE_ADD(@lw, INTERVAL 4110 MINUTE), INTERVAL 3148 MINUTE)), '가소', 47), '사귀기 전에 예약한 혼자 여행, 사귄 뒤에도 혼자 간 애인', '연애', '사귄 지 한 달 됐을 때, 애인이 사귀기 전에 예약해 둔 4박 5일 오사카 여행을 혼자 다녀왔습니다. 원래 혼자 가려던 계획이라는데, 이제는 연인이니까 같이 갈래 한마디는 해볼 수 있었던 거 아닌가요?', 'PUBLIC', 'SENTENCED', 21, 14, NULL, NULL, DATE_SUB(DATE_ADD(@lw, INTERVAL 4110 MINUTE), INTERVAL 40 MINUTE), 3, 47, 8, 0.738388, 443, NULL, 0, 0, DATE_ADD(@lw, INTERVAL 4110 MINUTE), DATE_SUB(DATE_ADD(@lw, INTERVAL 4110 MINUTE), INTERVAL 3148 MINUTE)),
  (48, CONCAT(YEAR(DATE_SUB(DATE_ADD(@lw, INTERVAL 4200 MINUTE), INTERVAL 3000 MINUTE)), '가소', 48), '20만 원짜리 생일선물, 일주일 만에 우리 동네 당근에', '친구', '친구 생일에 고민 끝에 20만 원짜리 무선 이어폰을 선물했어요. 그런데 일주일 만에 그게 당근에 올라왔더라고요. 그것도 제가 볼 수 있는 우리 동네에요. 선물을 판 게 너무 서운해서 공식 사과를 받고 싶습니다.', 'PUBLIC', 'SENTENCED', 10, 3, NULL, NULL, DATE_SUB(DATE_ADD(@lw, INTERVAL 4200 MINUTE), INTERVAL 40 MINUTE), 3, 89, 12, 0.803728, 660, NULL, 0, 0, DATE_ADD(@lw, INTERVAL 4200 MINUTE), DATE_SUB(DATE_ADD(@lw, INTERVAL 4200 MINUTE), INTERVAL 3000 MINUTE)),
  (49, CONCAT(YEAR(DATE_SUB(DATE_ADD(@lw, INTERVAL 5400 MINUTE), INTERVAL 3037 MINUTE)), '가소', 49), '축가 하루 전 취소, 한 달 치 보컬 레슨비 30만 원은?', '친구', '친구가 결혼식 축가를 부탁해서 한 달 동안 보컬 레슨까지 받으며 준비했어요. 그런데 결혼식 하루 전에 "업체 불렀어, 미안"이라는 연락이 왔습니다. 레슨비 30만 원은 돌려받고 싶어요.', 'PUBLIC', 'SENTENCED', 30, 31, NULL, NULL, DATE_SUB(DATE_ADD(@lw, INTERVAL 5400 MINUTE), INTERVAL 40 MINUTE), 3, 97, 9, 0.846465, 707, NULL, 0, 0, DATE_ADD(@lw, INTERVAL 5400 MINUTE), DATE_SUB(DATE_ADD(@lw, INTERVAL 5400 MINUTE), INTERVAL 3037 MINUTE)),
  (50, CONCAT(YEAR(DATE_SUB(DATE_ADD(@lw, INTERVAL 5520 MINUTE), INTERVAL 3074 MINUTE)), '가소', 50), '용돈만 보내는 연봉 높은 형 vs 매주 찾아가는 동생, 누가 더 효도?', '가족', '형은 연봉이 높아서 부모님께 매달 50만 원을 보내고, 저는 20만 원밖에 못 드리지만 매주 주말마다 찾아가 장도 보고 병원도 모시고 갑니다. 명절에 형이 "그래도 생활비는 내가 제일 많이 드리잖아"라고 해서 서운했습니다.', 'PUBLIC', 'SENTENCED', 16, 3, NULL, NULL, DATE_SUB(DATE_ADD(@lw, INTERVAL 5520 MINUTE), INTERVAL 40 MINUTE), 3, 77, 10, 0.801192, 614, NULL, 0, 0, DATE_ADD(@lw, INTERVAL 5520 MINUTE), DATE_SUB(DATE_ADD(@lw, INTERVAL 5520 MINUTE), INTERVAL 3074 MINUTE)),
  (51, CONCAT(YEAR(DATE_SUB(DATE_ADD(@lw, INTERVAL 6540 MINUTE), INTERVAL 3111 MINUTE)), '가소', 51), '내가 소개해 준 미용실에서 나랑 똑같은 머리를 하고 나타난 친구', '친구', '제가 오래 다니는 미용실을 친구에게 소개해 줬는데, 친구가 거기서 제 머리 사진을 보여주고 똑같은 펌과 염색을 하고 나타났습니다. 같은 층에서 일하는데 둘이 쌍둥이처럼 보여요. 머리에 저작권이 있냐고 하는데, 하필 똑같이 해야 했나요?', 'PUBLIC', 'SENTENCED', 41, 3, NULL, NULL, DATE_SUB(DATE_ADD(@lw, INTERVAL 6540 MINUTE), INTERVAL 40 MINUTE), 3, 81, 14, 0.767712, 641, NULL, 0, 0, DATE_ADD(@lw, INTERVAL 6540 MINUTE), DATE_SUB(DATE_ADD(@lw, INTERVAL 6540 MINUTE), INTERVAL 3111 MINUTE)),
  (52, CONCAT(YEAR(DATE_SUB(DATE_ADD(@lw, INTERVAL 6900 MINUTE), INTERVAL 3148 MINUTE)), '가소', 52), '몰래 고쳐준 내 실수, 몇 달 뒤 팀장 앞에서 꺼낸 동료', '직장', '석 달 전 제가 보고서 수치를 잘못 넣었는데, 옆자리 동료가 아무 말 없이 고쳐서 넘겨줬습니다. 고마웠는데, 이번 성과 면담 자리에서 동료가 팀장님 앞에서 "그때 그 보고서 제가 고쳤었죠"라고 꺼냈습니다.', 'PUBLIC', 'SENTENCED', 35, 27, NULL, NULL, DATE_SUB(DATE_ADD(@lw, INTERVAL 6900 MINUTE), INTERVAL 40 MINUTE), 3, 58, 6, 0.810169, 533, NULL, 0, 0, DATE_ADD(@lw, INTERVAL 6900 MINUTE), DATE_SUB(DATE_ADD(@lw, INTERVAL 6900 MINUTE), INTERVAL 3148 MINUTE)),
  (53, CONCAT(YEAR(DATE_SUB(DATE_ADD(@lw, INTERVAL 7050 MINUTE), INTERVAL 3000 MINUTE)), '가소', 53), '"자리 남으니까 그냥 써"라더니 1년 치 이용료를 달라는 언니', '가족', '언니가 유튜브 프리미엄 가족 요금제를 쓰는데, 1년 전에 "자리 남으니까 그냥 써"라고 해서 같이 쓰고 있었어요. 그런데 갑자기 1년 동안 돈 얘기를 한 번도 안 꺼냈다며 1년 치 이용료를 나눠 내라고 합니다.', 'PUBLIC', 'SENTENCED', 12, 35, NULL, NULL, DATE_SUB(DATE_ADD(@lw, INTERVAL 7050 MINUTE), INTERVAL 40 MINUTE), 3, 74, 8, 0.819126, 620, NULL, 0, 0, DATE_ADD(@lw, INTERVAL 7050 MINUTE), DATE_SUB(DATE_ADD(@lw, INTERVAL 7050 MINUTE), INTERVAL 3000 MINUTE)),
  (54, CONCAT(YEAR(DATE_SUB(DATE_ADD(@lw, INTERVAL 8100 MINUTE), INTERVAL 3037 MINUTE)), '가소', 54), '단체 선물에서 혼자 빠지더니 따로 더 비싼 선물을 준 친구', '친구', '친구 생일에 다섯 명이 3만 원씩 모아 단체 선물을 하자고 했는데, 한 명이 "나는 따로 할게"라며 빠졌습니다. 생일날 그 친구는 혼자 20만 원짜리 향수를 줬고, 우리 단체 선물은 상대적으로 초라해 보였어요.', 'PUBLIC', 'SENTENCED', 7, 30, NULL, NULL, DATE_SUB(DATE_ADD(@lw, INTERVAL 8100 MINUTE), INTERVAL 40 MINUTE), 3, 62, 9, 0.776307, 567, NULL, 0, 0, DATE_ADD(@lw, INTERVAL 8100 MINUTE), DATE_SUB(DATE_ADD(@lw, INTERVAL 8100 MINUTE), INTERVAL 3037 MINUTE)),
  (55, CONCAT(YEAR(DATE_SUB(DATE_ADD(@lw, INTERVAL 8400 MINUTE), INTERVAL 3074 MINUTE)), '가소', 55), '2주 맡긴 몬스테라가 말라 죽어서 돌아왔다', '이웃', '2주 휴가 동안 옆집 이웃에게 아끼던 몬스테라를 맡겼어요. 돌아와 보니 잎이 다 말라서 완전히 죽어 있었습니다. 같은 크기 몬스테라 값 15만 원을 물어 달라고 했더니, 이웃은 원래 잎이 노랬고 물 준 사진도 있다고 합니다.', 'PUBLIC', 'SENTENCED', 20, 38, NULL, NULL, DATE_SUB(DATE_ADD(@lw, INTERVAL 8400 MINUTE), INTERVAL 40 MINUTE), 3, 68, 7, 0.819651, 604, NULL, 0, 0, DATE_ADD(@lw, INTERVAL 8400 MINUTE), DATE_SUB(DATE_ADD(@lw, INTERVAL 8400 MINUTE), INTERVAL 3074 MINUTE)),
  (56, CONCAT(YEAR(DATE_SUB(DATE_ADD(@lw, INTERVAL 8580 MINUTE), INTERVAL 3111 MINUTE)), '가소', 56), '집들이 음식이 입에 안 맞아 조금 먹었더니 서운하다는 친구', '음식', '친구 집들이에 갔는데 친구가 직접 만든 크림 파스타랑 찜닭이 솔직히 너무 짜고 느끼했어요. 몇 입 먹고 과일이랑 맥주 위주로 먹었더니, 다음 날 친구가 "내가 그렇게 맛없었냐"며 서운하다고 했습니다.', 'PUBLIC', 'SENTENCED', 9, 10, NULL, NULL, DATE_SUB(DATE_ADD(@lw, INTERVAL 8580 MINUTE), INTERVAL 40 MINUTE), 3, 41, 7, 0.728326, 476, NULL, 0, 0, DATE_ADD(@lw, INTERVAL 8580 MINUTE), DATE_SUB(DATE_ADD(@lw, INTERVAL 8580 MINUTE), INTERVAL 3111 MINUTE)),
  (57, CONCAT(YEAR(DATE_SUB(DATE_ADD(@lw, INTERVAL 9660 MINUTE), INTERVAL 3148 MINUTE)), '가소', 57), '잘못 온 택배가 신선식품이라 먹고 돈으로 돌려준 옆집', '이웃', '제가 주문한 한우 선물세트가 옆집 문 앞에 잘못 배송됐는데, 옆집이 이틀 뒤에야 "상할 것 같아서 먹었다, 대신 돈으로 드리겠다"며 8만 원을 보냈습니다. 부모님께 보낼 선물이었는데, 남의 물건을 왜 뜯나요?', 'PUBLIC', 'SENTENCED', 3, 6, NULL, NULL, DATE_SUB(DATE_ADD(@lw, INTERVAL 9660 MINUTE), INTERVAL 40 MINUTE), 3, 74, 8, 0.819126, 648, NULL, 0, 0, DATE_ADD(@lw, INTERVAL 9660 MINUTE), DATE_SUB(DATE_ADD(@lw, INTERVAL 9660 MINUTE), INTERVAL 3148 MINUTE)),
  (58, CONCAT(YEAR(DATE_SUB(DATE_ADD(@lw, INTERVAL 9900 MINUTE), INTERVAL 3000 MINUTE)), '가소', 58), '퇴사했는데 인수인계 연락이 석 달째 오는 전 직장', '직장', '퇴사한 지 석 달이 지났는데 제 업무를 받은 전 동료에게서 아직도 일주일에 두세 번 카톡이 옵니다. 처음엔 몇 번 답해줬는데 이제는 새 회사 일에 방해가 됩니다. 동료는 한두 번은 받아주는 게 도리라고 합니다.', 'PUBLIC', 'SENTENCED', 30, 21, NULL, NULL, DATE_SUB(DATE_ADD(@lw, INTERVAL 9900 MINUTE), INTERVAL 40 MINUTE), 3, 66, 8, 0.800910, 615, NULL, 0, 0, DATE_ADD(@lw, INTERVAL 9900 MINUTE), DATE_SUB(DATE_ADD(@lw, INTERVAL 9900 MINUTE), INTERVAL 3000 MINUTE)),
  (59, CONCAT(YEAR(DATE_SUB(NOW(), INTERVAL 1980 MINUTE)), '가소', 59), '우리 싸운 카톡을 캡처해서 AI한테 물어본 애인', '연애', '애인과 말다툼한 다음 날, 애인 휴대폰에 우리 카톡 캡처를 AI 채팅에 올려 "누가 잘못했어?"라고 물어본 화면이 떠 있었습니다. 객관적으로 보고 싶었다는데, 우리 둘만의 대화를 왜 밖에 꺼내나요?', 'PUBLIC', 'DELIBERATING', 37, 9, NULL, NULL, DATE_ADD(NOW(), INTERVAL 420 MINUTE), 3, 61, 5, 0.834606, 597, NULL, 0, 0, NULL, DATE_SUB(NOW(), INTERVAL 1980 MINUTE)),
  (60, CONCAT(YEAR(DATE_SUB(NOW(), INTERVAL 1620 MINUTE)), '가소', 60), '수건만 올려두고 15분, 그 벤치는 누구 자리인가', '생활', '헬스장 벤치프레스에 수건을 올려두고 물 마시고 스트레칭하고 왔더니, 처음 보는 사람이 제 수건을 옆 바닥에 치우고 운동하고 있었습니다. 15분 비웠으면 자리 비운 거라는데, 수건이 있으면 쓰는 중 아닌가요?', 'PUBLIC', 'DELIBERATING', 36, 35, NULL, NULL, DATE_ADD(NOW(), INTERVAL 1140 MINUTE), 3, 38, 4, 0.779346, 489, NULL, 0, 0, NULL, DATE_SUB(NOW(), INTERVAL 1620 MINUTE)),
  (61, CONCAT(YEAR(DATE_SUB(NOW(), INTERVAL 1320 MINUTE)), '가소', 61), '내 쿠폰으로 할인받았는데 N빵은 할인 전 가격으로', '돈', '동기 넷이서 고깃집에 갔는데 제 앱 쿠폰으로 2만 원을 할인받아 총 10만 원이 나왔습니다. 제가 결제하고 정산할 때 할인 전 12만 원 기준으로 3만 원씩 보내 달라고 했더니, 같이 먹었으면 할인도 같이 나눠야 한다고 반발합니다.', 'PUBLIC', 'DELIBERATING', 12, 7, NULL, NULL, DATE_ADD(NOW(), INTERVAL 1560 MINUTE), 3, 34, 3, 0.786990, 476, NULL, 0, 0, NULL, DATE_SUB(NOW(), INTERVAL 1320 MINUTE)),
  (62, CONCAT(YEAR(DATE_SUB(NOW(), INTERVAL 1080 MINUTE)), '가소', 62), '우리 현관 도어캠에 자기 집 문이 찍힌다며 각도 바꿔 달라는 옆집', '이웃', '택배 도난이 걱정돼서 현관문에 도어캠을 달았는데, 옆집에서 자기 집 문과 출입이 다 찍힌다며 각도를 바꿔 달라고 합니다. 우리 집 보안 때문인데, 남의 집 출입이 찍히는 게 그렇게 문제인가요?', 'PUBLIC', 'DELIBERATING', 25, 12, NULL, NULL, DATE_ADD(NOW(), INTERVAL 1800 MINUTE), 3, 29, 3, 0.757815, 458, NULL, 0, 0, NULL, DATE_SUB(NOW(), INTERVAL 1080 MINUTE));

INSERT INTO statement (statement_id, case_id, side, is_public_defender, confirmed, confirmed_at, instruction, instruction_used) VALUES
  (1, 1, 'P', 0, 1, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 18 HOUR), INTERVAL 50 HOUR), INTERVAL 3 HOUR), NULL, 0),
  (2, 1, 'D', 0, 1, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 18 HOUR), INTERVAL 50 HOUR), INTERVAL 3 HOUR), NULL, 0),
  (3, 2, 'P', 0, 1, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 42 HOUR), INTERVAL 50 HOUR), INTERVAL 3 HOUR), NULL, 0),
  (4, 2, 'D', 0, 1, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 42 HOUR), INTERVAL 50 HOUR), INTERVAL 3 HOUR), NULL, 0),
  (5, 3, 'P', 0, 1, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 42 HOUR), INTERVAL 50 HOUR), INTERVAL 3 HOUR), NULL, 0),
  (6, 3, 'D', 0, 1, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 42 HOUR), INTERVAL 50 HOUR), INTERVAL 3 HOUR), NULL, 0),
  (7, 4, 'P', 0, 1, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 66 HOUR), INTERVAL 50 HOUR), INTERVAL 3 HOUR), NULL, 0),
  (8, 4, 'D', 0, 1, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 66 HOUR), INTERVAL 50 HOUR), INTERVAL 3 HOUR), NULL, 0),
  (9, 5, 'P', 0, 1, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 66 HOUR), INTERVAL 50 HOUR), INTERVAL 3 HOUR), NULL, 0),
  (10, 5, 'D', 0, 1, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 66 HOUR), INTERVAL 50 HOUR), INTERVAL 3 HOUR), NULL, 0),
  (11, 6, 'P', 0, 1, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 90 HOUR), INTERVAL 50 HOUR), INTERVAL 3 HOUR), NULL, 0),
  (12, 6, 'D', 0, 1, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 90 HOUR), INTERVAL 50 HOUR), INTERVAL 3 HOUR), NULL, 0),
  (13, 7, 'P', 0, 1, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 90 HOUR), INTERVAL 50 HOUR), INTERVAL 3 HOUR), NULL, 0),
  (14, 7, 'D', 0, 1, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 90 HOUR), INTERVAL 50 HOUR), INTERVAL 3 HOUR), NULL, 0),
  (15, 8, 'P', 0, 1, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 114 HOUR), INTERVAL 50 HOUR), INTERVAL 3 HOUR), NULL, 0),
  (16, 8, 'D', 0, 1, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 114 HOUR), INTERVAL 50 HOUR), INTERVAL 3 HOUR), NULL, 0),
  (17, 9, 'P', 0, 1, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 114 HOUR), INTERVAL 50 HOUR), INTERVAL 3 HOUR), NULL, 0),
  (18, 9, 'D', 0, 1, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 114 HOUR), INTERVAL 50 HOUR), INTERVAL 3 HOUR), NULL, 0),
  (19, 10, 'P', 0, 1, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 138 HOUR), INTERVAL 50 HOUR), INTERVAL 3 HOUR), NULL, 0),
  (20, 10, 'D', 0, 1, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 138 HOUR), INTERVAL 50 HOUR), INTERVAL 3 HOUR), NULL, 0),
  (21, 11, 'P', 0, 1, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 138 HOUR), INTERVAL 50 HOUR), INTERVAL 3 HOUR), NULL, 0),
  (22, 11, 'D', 0, 1, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 138 HOUR), INTERVAL 50 HOUR), INTERVAL 3 HOUR), NULL, 0),
  (23, 12, 'P', 0, 1, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 162 HOUR), INTERVAL 50 HOUR), INTERVAL 3 HOUR), NULL, 0),
  (24, 12, 'D', 0, 1, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 162 HOUR), INTERVAL 50 HOUR), INTERVAL 3 HOUR), NULL, 0),
  (25, 13, 'P', 0, 1, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -102 HOUR), INTERVAL 50 HOUR), INTERVAL 3 HOUR), NULL, 0),
  (26, 13, 'D', 0, 1, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -102 HOUR), INTERVAL 50 HOUR), INTERVAL 3 HOUR), NULL, 0),
  (27, 14, 'P', 0, 1, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -126 HOUR), INTERVAL 50 HOUR), INTERVAL 3 HOUR), NULL, 0),
  (28, 14, 'D', 0, 1, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -126 HOUR), INTERVAL 50 HOUR), INTERVAL 3 HOUR), NULL, 0),
  (29, 15, 'P', 0, 1, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -198 HOUR), INTERVAL 50 HOUR), INTERVAL 3 HOUR), NULL, 0),
  (30, 15, 'D', 0, 1, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -198 HOUR), INTERVAL 50 HOUR), INTERVAL 3 HOUR), NULL, 0),
  (31, 16, 'P', 0, 1, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -270 HOUR), INTERVAL 50 HOUR), INTERVAL 3 HOUR), NULL, 0),
  (32, 16, 'D', 0, 1, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -270 HOUR), INTERVAL 50 HOUR), INTERVAL 3 HOUR), NULL, 0),
  (33, 17, 'P', 0, 1, DATE_ADD(DATE_SUB(NOW(), INTERVAL 30 HOUR), INTERVAL 2 HOUR), NULL, 0),
  (34, 17, 'D', 0, 1, DATE_ADD(DATE_SUB(NOW(), INTERVAL 30 HOUR), INTERVAL 2 HOUR), NULL, 0),
  (35, 18, 'P', 0, 1, DATE_ADD(DATE_SUB(NOW(), INTERVAL 30 HOUR), INTERVAL 2 HOUR), NULL, 0),
  (36, 18, 'D', 0, 1, DATE_ADD(DATE_SUB(NOW(), INTERVAL 30 HOUR), INTERVAL 2 HOUR), NULL, 0),
  (37, 19, 'P', 0, 1, DATE_ADD(DATE_SUB(NOW(), INTERVAL 30 HOUR), INTERVAL 2 HOUR), NULL, 0),
  (38, 19, 'D', 0, 1, DATE_ADD(DATE_SUB(NOW(), INTERVAL 30 HOUR), INTERVAL 2 HOUR), NULL, 0),
  (39, 20, 'P', 0, 1, DATE_ADD(DATE_SUB(NOW(), INTERVAL 5 HOUR), INTERVAL 1 HOUR), NULL, 0),
  (40, 20, 'D', 0, 1, DATE_ADD(DATE_SUB(NOW(), INTERVAL 5 HOUR), INTERVAL 1 HOUR), NULL, 0),
  (41, 21, 'P', 0, 1, DATE_ADD(DATE_SUB(NOW(), INTERVAL 30 HOUR), INTERVAL 1 HOUR), NULL, 0),
  (42, 23, 'P', 0, 1, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -26160 MINUTE), INTERVAL 3000 MINUTE), INTERVAL 180 MINUTE), NULL, 0),
  (43, 23, 'D', 0, 1, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -26160 MINUTE), INTERVAL 3000 MINUTE), INTERVAL 380 MINUTE), NULL, 0),
  (44, 24, 'P', 0, 1, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -23220 MINUTE), INTERVAL 3037 MINUTE), INTERVAL 180 MINUTE), NULL, 0),
  (45, 24, 'D', 0, 1, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -23220 MINUTE), INTERVAL 3037 MINUTE), INTERVAL 380 MINUTE), NULL, 0),
  (46, 25, 'P', 0, 1, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -21900 MINUTE), INTERVAL 3074 MINUTE), INTERVAL 180 MINUTE), NULL, 0),
  (47, 25, 'D', 0, 1, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -21900 MINUTE), INTERVAL 3074 MINUTE), INTERVAL 380 MINUTE), NULL, 0),
  (48, 26, 'P', 0, 1, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -18870 MINUTE), INTERVAL 3111 MINUTE), INTERVAL 180 MINUTE), NULL, 0),
  (49, 26, 'D', 0, 1, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -18870 MINUTE), INTERVAL 3111 MINUTE), INTERVAL 380 MINUTE), NULL, 0),
  (50, 27, 'P', 0, 1, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -17580 MINUTE), INTERVAL 3148 MINUTE), INTERVAL 180 MINUTE), NULL, 0),
  (51, 27, 'D', 0, 1, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -17580 MINUTE), INTERVAL 3148 MINUTE), INTERVAL 380 MINUTE), NULL, 0),
  (52, 28, 'P', 0, 1, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -15960 MINUTE), INTERVAL 3000 MINUTE), INTERVAL 180 MINUTE), NULL, 0),
  (53, 28, 'D', 0, 1, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -15960 MINUTE), INTERVAL 3000 MINUTE), INTERVAL 380 MINUTE), NULL, 0),
  (54, 29, 'P', 0, 1, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -14640 MINUTE), INTERVAL 3037 MINUTE), INTERVAL 180 MINUTE), NULL, 0),
  (55, 29, 'D', 0, 1, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -14640 MINUTE), INTERVAL 3037 MINUTE), INTERVAL 380 MINUTE), NULL, 0),
  (56, 30, 'P', 0, 1, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -13050 MINUTE), INTERVAL 3074 MINUTE), INTERVAL 180 MINUTE), NULL, 0),
  (57, 30, 'D', 0, 1, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -13050 MINUTE), INTERVAL 3074 MINUTE), INTERVAL 380 MINUTE), NULL, 0),
  (58, 31, 'P', 0, 1, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -11700 MINUTE), INTERVAL 3111 MINUTE), INTERVAL 180 MINUTE), NULL, 0),
  (59, 31, 'D', 0, 1, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -11700 MINUTE), INTERVAL 3111 MINUTE), INTERVAL 380 MINUTE), NULL, 0),
  (60, 32, 'P', 0, 1, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -10620 MINUTE), INTERVAL 3148 MINUTE), INTERVAL 180 MINUTE), NULL, 0),
  (61, 32, 'D', 0, 1, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -10620 MINUTE), INTERVAL 3148 MINUTE), INTERVAL 380 MINUTE), NULL, 0),
  (62, 33, 'P', 0, 1, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -8880 MINUTE), INTERVAL 3000 MINUTE), INTERVAL 180 MINUTE), NULL, 0),
  (63, 33, 'D', 0, 1, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -8880 MINUTE), INTERVAL 3000 MINUTE), INTERVAL 380 MINUTE), NULL, 0),
  (64, 34, 'P', 0, 1, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -7590 MINUTE), INTERVAL 3037 MINUTE), INTERVAL 180 MINUTE), NULL, 0),
  (65, 34, 'D', 0, 1, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -7590 MINUTE), INTERVAL 3037 MINUTE), INTERVAL 380 MINUTE), NULL, 0),
  (66, 35, 'P', 0, 1, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -6030 MINUTE), INTERVAL 3074 MINUTE), INTERVAL 180 MINUTE), NULL, 0),
  (67, 35, 'D', 0, 1, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -6030 MINUTE), INTERVAL 3074 MINUTE), INTERVAL 380 MINUTE), NULL, 0),
  (68, 36, 'P', 0, 1, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -5940 MINUTE), INTERVAL 3111 MINUTE), INTERVAL 180 MINUTE), NULL, 0),
  (69, 36, 'D', 0, 1, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -5940 MINUTE), INTERVAL 3111 MINUTE), INTERVAL 380 MINUTE), NULL, 0),
  (70, 37, 'P', 0, 1, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -4650 MINUTE), INTERVAL 3148 MINUTE), INTERVAL 180 MINUTE), NULL, 0),
  (71, 37, 'D', 0, 1, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -4650 MINUTE), INTERVAL 3148 MINUTE), INTERVAL 380 MINUTE), NULL, 0),
  (72, 38, 'P', 0, 1, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -3120 MINUTE), INTERVAL 3000 MINUTE), INTERVAL 180 MINUTE), NULL, 0),
  (73, 38, 'D', 0, 1, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -3120 MINUTE), INTERVAL 3000 MINUTE), INTERVAL 380 MINUTE), NULL, 0),
  (74, 39, 'P', 0, 1, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -3000 MINUTE), INTERVAL 3037 MINUTE), INTERVAL 180 MINUTE), NULL, 0),
  (75, 39, 'D', 0, 1, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -3000 MINUTE), INTERVAL 3037 MINUTE), INTERVAL 380 MINUTE), NULL, 0),
  (76, 40, 'P', 0, 1, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -1500 MINUTE), INTERVAL 3074 MINUTE), INTERVAL 180 MINUTE), NULL, 0),
  (77, 40, 'D', 0, 1, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -1500 MINUTE), INTERVAL 3074 MINUTE), INTERVAL 380 MINUTE), NULL, 0),
  (78, 41, 'P', 0, 1, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -180 MINUTE), INTERVAL 3111 MINUTE), INTERVAL 180 MINUTE), NULL, 0),
  (79, 41, 'D', 0, 1, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -180 MINUTE), INTERVAL 3111 MINUTE), INTERVAL 380 MINUTE), NULL, 0),
  (80, 42, 'P', 0, 1, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -90 MINUTE), INTERVAL 3148 MINUTE), INTERVAL 180 MINUTE), NULL, 0),
  (81, 42, 'D', 0, 1, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -90 MINUTE), INTERVAL 3148 MINUTE), INTERVAL 380 MINUTE), NULL, 0),
  (82, 43, 'P', 0, 1, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 1200 MINUTE), INTERVAL 3000 MINUTE), INTERVAL 180 MINUTE), NULL, 0),
  (83, 43, 'D', 0, 1, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 1200 MINUTE), INTERVAL 3000 MINUTE), INTERVAL 380 MINUTE), NULL, 0),
  (84, 44, 'P', 0, 1, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 1320 MINUTE), INTERVAL 3037 MINUTE), INTERVAL 180 MINUTE), NULL, 0),
  (85, 44, 'D', 0, 1, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 1320 MINUTE), INTERVAL 3037 MINUTE), INTERVAL 380 MINUTE), NULL, 0),
  (86, 45, 'P', 0, 1, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 2430 MINUTE), INTERVAL 3074 MINUTE), INTERVAL 180 MINUTE), NULL, 0),
  (87, 45, 'D', 0, 1, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 2430 MINUTE), INTERVAL 3074 MINUTE), INTERVAL 380 MINUTE), NULL, 0),
  (88, 46, 'P', 0, 1, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 2700 MINUTE), INTERVAL 3111 MINUTE), INTERVAL 180 MINUTE), NULL, 0),
  (89, 46, 'D', 0, 1, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 2700 MINUTE), INTERVAL 3111 MINUTE), INTERVAL 380 MINUTE), NULL, 0),
  (90, 47, 'P', 0, 1, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 4110 MINUTE), INTERVAL 3148 MINUTE), INTERVAL 180 MINUTE), NULL, 0),
  (91, 47, 'D', 0, 1, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 4110 MINUTE), INTERVAL 3148 MINUTE), INTERVAL 380 MINUTE), NULL, 0),
  (92, 48, 'P', 0, 1, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 4200 MINUTE), INTERVAL 3000 MINUTE), INTERVAL 180 MINUTE), NULL, 0),
  (93, 48, 'D', 0, 1, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 4200 MINUTE), INTERVAL 3000 MINUTE), INTERVAL 380 MINUTE), NULL, 0),
  (94, 49, 'P', 0, 1, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 5400 MINUTE), INTERVAL 3037 MINUTE), INTERVAL 180 MINUTE), NULL, 0),
  (95, 49, 'D', 0, 1, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 5400 MINUTE), INTERVAL 3037 MINUTE), INTERVAL 380 MINUTE), NULL, 0),
  (96, 50, 'P', 0, 1, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 5520 MINUTE), INTERVAL 3074 MINUTE), INTERVAL 180 MINUTE), NULL, 0),
  (97, 50, 'D', 0, 1, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 5520 MINUTE), INTERVAL 3074 MINUTE), INTERVAL 380 MINUTE), NULL, 0),
  (98, 51, 'P', 0, 1, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 6540 MINUTE), INTERVAL 3111 MINUTE), INTERVAL 180 MINUTE), NULL, 0),
  (99, 51, 'D', 0, 1, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 6540 MINUTE), INTERVAL 3111 MINUTE), INTERVAL 380 MINUTE), NULL, 0),
  (100, 52, 'P', 0, 1, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 6900 MINUTE), INTERVAL 3148 MINUTE), INTERVAL 180 MINUTE), NULL, 0),
  (101, 52, 'D', 0, 1, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 6900 MINUTE), INTERVAL 3148 MINUTE), INTERVAL 380 MINUTE), NULL, 0),
  (102, 53, 'P', 0, 1, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 7050 MINUTE), INTERVAL 3000 MINUTE), INTERVAL 180 MINUTE), NULL, 0),
  (103, 53, 'D', 0, 1, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 7050 MINUTE), INTERVAL 3000 MINUTE), INTERVAL 380 MINUTE), NULL, 0),
  (104, 54, 'P', 0, 1, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 8100 MINUTE), INTERVAL 3037 MINUTE), INTERVAL 180 MINUTE), NULL, 0),
  (105, 54, 'D', 0, 1, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 8100 MINUTE), INTERVAL 3037 MINUTE), INTERVAL 380 MINUTE), NULL, 0),
  (106, 55, 'P', 0, 1, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 8400 MINUTE), INTERVAL 3074 MINUTE), INTERVAL 180 MINUTE), NULL, 0),
  (107, 55, 'D', 0, 1, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 8400 MINUTE), INTERVAL 3074 MINUTE), INTERVAL 380 MINUTE), NULL, 0),
  (108, 56, 'P', 0, 1, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 8580 MINUTE), INTERVAL 3111 MINUTE), INTERVAL 180 MINUTE), NULL, 0),
  (109, 56, 'D', 0, 1, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 8580 MINUTE), INTERVAL 3111 MINUTE), INTERVAL 380 MINUTE), NULL, 0),
  (110, 57, 'P', 0, 1, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 9660 MINUTE), INTERVAL 3148 MINUTE), INTERVAL 180 MINUTE), NULL, 0),
  (111, 57, 'D', 0, 1, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 9660 MINUTE), INTERVAL 3148 MINUTE), INTERVAL 380 MINUTE), NULL, 0),
  (112, 58, 'P', 0, 1, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 9900 MINUTE), INTERVAL 3000 MINUTE), INTERVAL 180 MINUTE), NULL, 0),
  (113, 58, 'D', 0, 1, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 9900 MINUTE), INTERVAL 3000 MINUTE), INTERVAL 380 MINUTE), NULL, 0),
  (114, 59, 'P', 0, 1, DATE_ADD(DATE_SUB(NOW(), INTERVAL 1980 MINUTE), INTERVAL 180 MINUTE), NULL, 0),
  (115, 59, 'D', 0, 1, DATE_ADD(DATE_SUB(NOW(), INTERVAL 1980 MINUTE), INTERVAL 380 MINUTE), NULL, 0),
  (116, 60, 'P', 0, 1, DATE_ADD(DATE_SUB(NOW(), INTERVAL 1620 MINUTE), INTERVAL 180 MINUTE), NULL, 0),
  (117, 60, 'D', 0, 1, DATE_ADD(DATE_SUB(NOW(), INTERVAL 1620 MINUTE), INTERVAL 380 MINUTE), NULL, 0),
  (118, 61, 'P', 0, 1, DATE_ADD(DATE_SUB(NOW(), INTERVAL 1320 MINUTE), INTERVAL 180 MINUTE), NULL, 0),
  (119, 61, 'D', 0, 1, DATE_ADD(DATE_SUB(NOW(), INTERVAL 1320 MINUTE), INTERVAL 380 MINUTE), NULL, 0),
  (120, 62, 'P', 0, 1, DATE_ADD(DATE_SUB(NOW(), INTERVAL 1080 MINUTE), INTERVAL 180 MINUTE), NULL, 0),
  (121, 62, 'D', 0, 1, DATE_ADD(DATE_SUB(NOW(), INTERVAL 1080 MINUTE), INTERVAL 380 MINUTE), NULL, 0);

-- 배심원 투표가 있는 사건(1~19)과 변론 중인 20번은 양측이 공개에 동의한 사건입니다.
UPDATE statement SET open_to_jury = 1 WHERE case_id BETWEEN 1 AND 20;

INSERT INTO statement_item (item_id, statement_id, item_type, slot, content, order_no) VALUES
  (1, 1, 'FACT', 'WHEN', '3월에 피고 생일 선물로 5만 원짜리 향수를 직접 골라 줬다.', 0),
  (2, 1, 'FACT', 'WHAT', '내 생일에는 카톡으로 1만 원 커피 기프티콘만 왔다.', 1),
  (3, 1, 'FACT', 'WANT', '금액보다 성의 차이가 서운하다는 걸 인정받고 싶다.', 2),
  (4, 2, 'FACT', 'WHEN', '선물은 주고 싶은 만큼 주는 것이지 거래가 아니다.', 0),
  (5, 2, 'FACT', 'WHAT', '그 달에 이사를 해서 형편이 어려웠다.', 1),
  (6, 2, 'FACT', 'WANT', '생일 당일 0시에 제일 먼저 축하 메시지를 보냈다.', 2),
  (7, 3, 'FACT', 'WHEN', '회식에서 탕수육이 나오자마자 피고가 소스를 전부 부었다.', 0),
  (8, 3, 'FACT', 'WHAT', '나는 찍먹파라 거의 먹지 못했다.', 1),
  (9, 3, 'FACT', 'WANT', '공용 음식은 먼저 물어보는 게 기본 예절이다.', 2),
  (10, 4, 'FACT', 'WHEN', '8명이 있었고 대부분 부먹을 원하는 분위기였다.', 0),
  (11, 4, 'FACT', 'WHAT', '소스가 식으면 맛이 없어 빨리 부은 것이다.', 1),
  (12, 4, 'FACT', 'WANT', '나중에 원고 몫으로 군만두를 따로 시켜 줬다.', 2),
  (13, 5, 'FACT', 'WHEN', '오후 5시 50분에 다음 날 9시까지 보고서를 고치라는 메신저를 받았다.', 0),
  (14, 5, 'FACT', 'WHAT', '그 주에만 세 번째였다.', 1),
  (15, 5, 'FACT', 'WANT', '급한 일이면 오후에 미리 알려 주었어야 한다.', 2),
  (16, 6, 'FACT', 'WHEN', '임원 보고 일정이 그날 오후 5시 30분에 갑자기 앞당겨졌다.', 0),
  (17, 6, 'FACT', 'WHAT', '수정 범위는 표 두 개였다.', 1),
  (18, 6, 'FACT', 'WANT', '다음 날 오전 늦게 출근해도 된다고 말했다.', 2),
  (19, 7, 'FACT', 'WHEN', '총 24만 원 중 술값이 9만 원이었다.', 0),
  (20, 7, 'FACT', 'WHAT', '나는 운전 때문에 음료수만 마셨다.', 1),
  (21, 7, 'FACT', 'WANT', '술값은 마신 사람끼리 나누는 게 공정하다.', 2),
  (22, 8, 'FACT', 'WHEN', '처음부터 1/N로 하자고 정하고 모였다.', 0),
  (23, 8, 'FACT', 'WHAT', '원고도 안주는 똑같이 먹었다.', 1),
  (24, 8, 'FACT', 'WANT', '계산이 끝난 뒤에 말을 꺼냈다.', 2),
  (25, 9, 'FACT', 'WHEN', '일주일에 4~5번 밤 10시 반쯤 탈수 소리가 울린다.', 0),
  (26, 9, 'FACT', 'WHAT', '아이가 그 소리에 자주 깬다.', 1),
  (27, 9, 'FACT', 'WANT', '관리규약에 밤 10시 이후 소음 자제가 있다.', 2),
  (28, 10, 'FACT', 'WHEN', '맞벌이라 퇴근 후에만 빨래를 할 수 있다.', 0),
  (29, 10, 'FACT', 'WHAT', '방진 패드를 이미 깔았다.', 1),
  (30, 10, 'FACT', 'WANT', '탈수는 10분 정도로 짧다.', 2),
  (31, 11, 'FACT', 'WHEN', '토요일 저녁 약속을 묻는 카톡을 금요일에 보냈다.', 0),
  (32, 11, 'FACT', 'WHAT', '읽음 표시는 떴는데 일요일까지 답이 없었다.', 1),
  (33, 11, 'FACT', 'WANT', '바쁘면 바쁘다고 한마디는 할 수 있었다.', 2),
  (34, 12, 'FACT', 'WHEN', '금요일부터 회사 워크숍이라 정신이 없었다.', 0),
  (35, 12, 'FACT', 'WHAT', '워크숍 간다고 미리 말해 두었다.', 1),
  (36, 12, 'FACT', 'WANT', '돌아와서 바로 전화했다.', 2),
  (37, 13, 'FACT', 'WHEN', '편의점에서 산 푸딩 두 개를 냉장고에 넣어 뒀다.', 0),
  (38, 13, 'FACT', 'WHAT', '하루 만에 둘 다 사라졌다.', 1),
  (39, 13, 'FACT', 'WANT', '공용 물건이 아니란 건 누가 봐도 알 수 있다.', 2),
  (40, 14, 'FACT', 'WHEN', '이름표를 붙이기로 한 규칙이 있었다.', 0),
  (41, 14, 'FACT', 'WHAT', '전에 원고도 내 음료를 마신 적이 있다.', 1),
  (42, 14, 'FACT', 'WANT', '사과하고 바로 같은 푸딩을 사 왔다.', 2),
  (43, 15, 'FACT', 'WHEN', '매달 부모님께 60만 원을 드리고 있다.', 0),
  (44, 15, 'FACT', 'WHAT', '지금까지 내가 40만 원, 동생이 20만 원을 냈다.', 1),
  (45, 15, 'FACT', 'WANT', '이제 동생도 취업했으니 반반이 맞다.', 2),
  (46, 16, 'FACT', 'WHEN', '내 월급은 형의 절반 수준이다.', 0),
  (47, 16, 'FACT', 'WHAT', '부모님 병원 동행은 주로 내가 한다.', 1),
  (48, 16, 'FACT', 'WANT', '금액보다 사정에 맞추는 게 가족이다.', 2),
  (49, 17, 'FACT', 'WHEN', '비 오는 날 퇴근하는 피고에게 장우산을 빌려줬다.', 0),
  (50, 17, 'FACT', 'WHAT', '두 번 말했는데 "내일 줄게"라고만 했다.', 1),
  (51, 17, 'FACT', 'WANT', '그 사이 비가 와서 편의점 우산을 샀다.', 2),
  (52, 18, 'FACT', 'WHEN', '집에 두고 계속 깜빡했다.', 0),
  (53, 18, 'FACT', 'WHAT', '고의는 전혀 없다.', 1),
  (54, 18, 'FACT', 'WANT', '편의점 우산값은 줄 수 있다.', 2),
  (55, 19, 'FACT', 'WHEN', '오후에 사무실이 30도 가까이 올라간다.', 0),
  (56, 19, 'FACT', 'WHAT', '18도로 낮추면 피고가 바로 27도로 올린다.', 1),
  (57, 19, 'FACT', 'WANT', '더위 때문에 업무 집중이 안 된다.', 2),
  (58, 20, 'FACT', 'WHEN', '에어컨 바로 아래 자리라 너무 춥다.', 0),
  (59, 20, 'FACT', 'WHAT', '카디건을 입어도 손이 시리다.', 1),
  (60, 20, 'FACT', 'WANT', '적정 실내 온도는 26도 안팎이라고 들었다.', 2),
  (61, 21, 'FACT', 'WHEN', '여행지를 투표로 정하자고 했다.', 0),
  (62, 21, 'FACT', 'WHAT', '피고가 하루 만에 강릉 숙소를 예약해 버렸다.', 1),
  (63, 21, 'FACT', 'WANT', '나는 부산을 원했고 의견을 낼 기회가 없었다.', 2),
  (64, 22, 'FACT', 'WHEN', '이틀 동안 아무도 의견을 안 냈다.', 0),
  (65, 22, 'FACT', 'WHAT', '숙소가 마감될 것 같아 급히 예약했다.', 1),
  (66, 22, 'FACT', 'WANT', '예약 전에 단톡방에 "강릉 어때?"라고 물었다.', 2),
  (67, 23, 'FACT', 'WHEN', '피자 8조각 중 나는 2조각밖에 못 먹었다.', 0),
  (68, 23, 'FACT', 'WHAT', '피고는 이미 4조각을 먹었다.', 1),
  (69, 23, 'FACT', 'WANT', '마지막 조각은 덜 먹은 사람에게 묻는 게 예의다.', 2),
  (70, 24, 'FACT', 'WHEN', '원고가 배부르다고 해서 먹었다.', 0),
  (71, 24, 'FACT', 'WHAT', '피자값은 내가 더 냈다.', 1),
  (72, 24, 'FACT', 'WANT', '마지막 조각에 정해진 주인은 없다.', 2),
  (73, 25, 'FACT', 'WHEN', '약속 시간에 맞춰 나갔는데 30분을 기다렸다.', 0),
  (74, 25, 'FACT', 'WHAT', '다음 일정 때문에 택시를 탔다.', 1),
  (75, 25, 'FACT', 'WANT', '늦는다는 연락도 없었다.', 2),
  (76, 26, 'FACT', 'WHEN', '지하철이 지연되었다.', 0),
  (77, 26, 'FACT', 'WHAT', '도착해서 사과했다.', 1),
  (78, 26, 'FACT', 'WANT', '가격을 2천 원 깎아 줬다.', 2),
  (79, 27, 'FACT', 'WHEN', '아침 8시에 엘리베이터가 15분 동안 오지 않았다.', 0),
  (80, 27, 'FACT', 'WHAT', '안내문도 없이 이사를 했다.', 1),
  (81, 27, 'FACT', 'WANT', '결국 계단으로 12층을 내려갔다.', 2),
  (82, 28, 'FACT', 'WHEN', '관리사무소에 이사 신고를 했다.', 0),
  (83, 28, 'FACT', 'WHAT', '아침 시간을 피하려 했지만 업체 일정이 그랬다.', 1),
  (84, 28, 'FACT', 'WANT', '중간중간 엘리베이터를 보내 주었다.', 2),
  (85, 29, 'FACT', 'WHEN', '3년 전 피고 결혼식에 10만 원을 냈다.', 0),
  (86, 29, 'FACT', 'WHAT', '이번 내 결혼식에 피고는 5만 원을 냈다.', 1),
  (87, 29, 'FACT', 'WANT', '받은 만큼 돌려주는 게 상식이다.', 2),
  (88, 30, 'FACT', 'WHEN', '육아휴직 중이라 수입이 줄었다.', 0),
  (89, 30, 'FACT', 'WHAT', '가족 셋이 와서 밥을 먹지 않고 갔다.', 1),
  (90, 30, 'FACT', 'WANT', '축의금은 마음의 표시다.', 2),
  (91, 31, 'FACT', 'WHEN', '벤치프레스를 쓰려고 20분을 기다렸다.', 0),
  (92, 31, 'FACT', 'WHAT', '피고는 세트 사이에 계속 휴대폰을 봤다.', 1),
  (93, 31, 'FACT', 'WANT', '같이 쓰자고 물어봤는데 거절했다.', 2),
  (94, 32, 'FACT', 'WHEN', '세트 간 휴식 3분은 정상이다.', 0),
  (95, 32, 'FACT', 'WHAT', '헬스장에 사용 시간 규칙이 없다.', 1),
  (96, 32, 'FACT', 'WANT', '원고가 너무 가까이서 기다려 불편했다.', 2),
  (97, 33, 'FACT', 'WHEN', '피고의 강아지가 우리 집 화단에 들어가 튤립 세 송이를 꺾었다.', 0),
  (98, 33, 'FACT', 'WHAT', '목줄이 너무 길었다.', 1),
  (99, 33, 'FACT', 'WANT', '꽃값 1만 5천 원을 받고 싶다.', 2),
  (100, 34, 'FACT', 'WHEN', '화단 울타리가 없어서 경계를 몰랐다.', 0),
  (101, 34, 'FACT', 'WHAT', '바로 사과하고 흙을 정리했다.', 1),
  (102, 34, 'FACT', 'WANT', '꽃은 이미 시들어 가던 상태였다.', 2),
  (103, 35, 'FACT', 'WHEN', '피고는 회의에 4번 중 1번만 왔다.', 0),
  (104, 35, 'FACT', 'WHAT', '맡은 자료 조사도 기한을 넘겼다.', 1),
  (105, 35, 'FACT', 'WANT', '이름을 빼는 게 공정하다.', 2),
  (106, 36, 'FACT', 'WHEN', '그 기간에 가족이 입원해 있었다.', 0),
  (107, 36, 'FACT', 'WHAT', '발표 자료 디자인은 내가 다 했다.', 1),
  (108, 36, 'FACT', 'WANT', '이름을 빼면 성적에 큰 불이익이 있다.', 2),
  (109, 37, 'FACT', 'WHEN', '커플링은 내가 40만 원을 주고 맞췄다.', 0),
  (110, 37, 'FACT', 'WHAT', '헤어지면 돌려주기로 농담처럼 말한 적이 있다.', 1),
  (111, 37, 'FACT', 'WANT', '다른 선물은 괜찮지만 반지는 돌려받고 싶다.', 2),
  (112, 38, 'FACT', 'WHEN', '선물로 받은 것이니 내 것이다.', 0),
  (113, 38, 'FACT', 'WHAT', '농담을 약속으로 볼 수는 없다.', 1),
  (114, 38, 'FACT', 'WANT', '나도 원고에게 시계를 선물했다.', 2),
  (115, 39, 'FACT', 'WHEN', '캡슐이 매주 화요일이면 바닥난다.', 0),
  (116, 39, 'FACT', 'WHAT', '피고가 하루 여섯 개씩 가져가는 걸 봤다.', 1),
  (117, 39, 'FACT', 'WANT', '1인 하루 두 개 정도로 정하자.', 2),
  (118, 40, 'FACT', 'WHEN', '회사 복지라 개수 제한 공지가 없었다.', 0),
  (119, 40, 'FACT', 'WHAT', '야근이 많아 커피가 필요했다.', 1),
  (120, 40, 'FACT', 'WANT', '규칙이 생기면 따르겠다.', 2),
  (121, 41, 'FACT', 'WHEN', '여름휴가 때 피고에게 게임기를 빌려줬다.', 0),
  (122, 41, 'FACT', 'WHAT', '세 번 연락했지만 답이 없다.', 1),
  (123, 41, 'FACT', 'WANT', '게임기와 함께 사과를 받고 싶다.', 2),
  (124, 42, 'FACT', 'WHEN', '본인은 발매일 새벽 5시부터 오전 9시까지 4시간 동안 매장 앞에 줄을 섰다.', 0),
  (125, 42, 'FACT', 'QUOTE', '상대방은 발매 사흘 전 "나 그날 출근이라 줄 좀 서 줘, 밥 살게"라고 부탁했다.', 1),
  (126, 42, 'FACT', NULL, '본인은 정가 22만 원짜리 운동화를 상대방 돈으로 사서 그날 저녁 건네주었다.', 2),
  (127, 42, 'FACT', NULL, '상대방은 2주 뒤 그 운동화를 220만 원에 되팔았다.', 3),
  (128, 42, 'CLAIM', 'WANT', '본인의 시간과 노력이 없었으면 생기지 않았을 수익이므로, 리셀 수익 198만 원 가운데 30%인 약 59만 원을 받고 싶다.', 4),
  (129, 43, 'FACT', NULL, '본인은 운동화 값 22만 원을 미리 상대방에게 보냈다.', 0),
  (130, 43, 'FACT', NULL, '본인은 운동화를 받은 날 상대방에게 4만 원어치 저녁을 샀다.', 1),
  (131, 43, 'FACT', NULL, '부탁할 때 되팔 계획이나 수익을 나누는 이야기는 하지 않았다.', 2),
  (132, 43, 'FACT', NULL, '본인은 처음에는 직접 신을 생각이었고, 2주 뒤 시세를 보고 팔기로 마음을 바꿨다.', 3),
  (133, 43, 'CLAIM', 'WANT', '부탁한 일의 값은 저녁으로 치렀고, 되판 것은 그 뒤에 본인이 정한 일이므로 수익을 나눌 이유가 없다고 생각한다.', 4),
  (134, 44, 'FACT', 'WHEN', '본인은 이사 전날 밤 의자에 대형폐기물 스티커(3천 원)를 붙여 빌라 앞에 내놓았다.', 0),
  (135, 44, 'FACT', NULL, '상대방은 이사를 도우러 왔다가 의자를 보고 "이거 버려?"라고 물었고, 본인은 "응, 다리가 흔들려서"라고 답했다.', 1),
  (136, 44, 'FACT', NULL, '상대방은 다음 날 아침 의자를 가져갔고, 2주 뒤 중고 거래 앱에서 30만 원에 팔았다.', 2),
  (137, 44, 'FACT', NULL, '본인은 그 의자가 유명 디자이너 제품이라는 것을 판매 글을 보고 처음 알았다.', 3),
  (138, 44, 'CLAIM', 'WANT', '상대방이 의자의 가치를 알았다면 미리 말해 줬어야 하므로, 판매 수익의 절반인 15만 원을 받고 싶다.', 4),
  (139, 45, 'FACT', NULL, '본인은 상대방에게 버리는 것이 맞는지 직접 물었고, 상대방은 버린다고 답했다.', 0),
  (140, 45, 'FACT', NULL, '본인도 가져갈 때는 그 의자가 비싼 제품인지 몰랐고, 다리를 고치려고 검색하다 알게 되었다.', 1),
  (141, 45, 'FACT', NULL, '본인은 흔들리는 다리를 고치는 데 부품값 4만 원과 주말 하루를 썼다.', 2),
  (142, 45, 'CLAIM', 'WANT', '폐기물 스티커까지 붙여 버린 물건이므로 버린 순간 상대방의 것이 아니고, 수익을 나눌 이유가 없다고 생각한다.', 3),
  (143, 46, 'FACT', NULL, '본인과 상대방은 고등학교 친구 다섯 명이 함께 쓰는 공유 앨범에 옛날 사진을 올려 왔다.', 0),
  (144, 46, 'FACT', 'WHEN', '상대방의 결혼식 슬라이드쇼에서 본인이 고등학교 2학년 때 체육대회에서 넘어져 우는 사진이 10초 동안 화면 가득 나왔다.', 1),
  (145, 46, 'FACT', NULL, '하객은 200명쯤이었고, 본인의 직장 동료 두 명도 하객으로 와 있었다.', 2),
  (146, 46, 'FACT', NULL, '상대방은 슬라이드쇼에 그 사진을 쓴다고 본인에게 미리 묻지 않았다.', 3),
  (147, 46, 'FACT', NULL, '결혼식 영상 원본은 상대방 가족 단톡방과 하객 일부에게 공유되었다.', 4),
  (148, 46, 'CLAIM', 'WANT', '친구 단톡방에서 공개 사과를 받고, 영상 원본에서 그 사진을 빼 주었으면 한다.', 5),
  (149, 47, 'FACT', NULL, '본인은 하객들을 웃게 하고 친구들과의 추억을 보여 주고 싶어서 그 사진을 넣었다.', 0),
  (150, 47, 'FACT', NULL, '사진이 나왔을 때 하객 대부분이 웃었고, 상대방도 그 자리에서 웃는 것처럼 보였다.', 1),
  (151, 47, 'FACT', NULL, '본인은 다른 친구 두 명의 옛날 사진도 함께 넣었다.', 2),
  (152, 47, 'CLAIM', 'WANT', '축하하려던 의도였으므로 공개 사과까지 할 일은 아니라고 생각한다. 다만 영상 원본은 고칠 수 있다.', 3),
  (153, 48, 'FACT', 'WHEN', '본인은 원목 수납장을 12만 원에 올리면서 본문 첫 줄에 "네고 사절, 가격 이미 낮게 올렸어요"라고 적었다.', 0),
  (154, 48, 'FACT', 'QUOTE', '상대방이 "9만 원에 안 될까요? 바로 갈게요"라고 채팅을 보냈다.', 1),
  (155, 48, 'FACT', 'QUOTE', '본인은 "본문에 적어둔 대로 네고는 안 돼요"라고 답했다.', 2),
  (156, 48, 'FACT', NULL, '상대방은 결국 12만 원에 거래를 마친 뒤 본인에게 "응답이 불친절해요" 비매너 후기를 남겼다.', 3),
  (157, 48, 'CLAIM', 'WANT', '본문에 미리 적은 조건대로 거절한 것이 비매너로 평가받을 일이 아니라는 것을 인정받고 싶다.', 4),
  (158, 48, 'EVIDENCE', NULL, '채팅 기록 전체와 게시글 캡처가 있다.', 5),
  (159, 49, 'FACT', 'QUOTE', '본인이 가격을 물어보자 상대방이 "본문 안 읽으셨어요? 네고 안 된다고 써놨잖아요"라고 답했다.', 0),
  (160, 49, 'FACT', NULL, '본인은 그 답을 받고 무안했지만 수납장이 마음에 들어 12만 원에 샀다.', 1),
  (161, 49, 'FACT', NULL, '본인은 거래 당일 상대방이 인사 없이 물건만 건넸다고 느꼈다.', 2),
  (162, 49, 'CLAIM', 'WANT', '물어보는 것은 자유이고, 거절할 때 말투가 문제였기 때문에 후기는 솔직한 평가였다고 생각한다.', 3),
  (163, 50, 'FACT', 'WHEN', '본인은 결혼식 당일 모바일 청첩장의 신랑 측 계좌로 축의금을 보내면서 5만 원 대신 50만 원을 입력했다.', 0),
  (164, 50, 'FACT', NULL, '본인은 그날 밤 통장 잔액을 보고 실수를 알았다.', 1),
  (165, 50, 'FACT', NULL, '본인은 상대방이 신혼여행 중이라 2주를 기다린 뒤 "축의금을 0 하나 잘못 눌렀다, 45만 원만 돌려줄 수 있을까"라고 연락했다.', 2),
  (166, 50, 'FACT', 'QUOTE', '상대방은 "결혼식 끝난 사람한테 축의금 돌려달라는 건 좀 그렇지 않아?"라고 답했다.', 3),
  (167, 50, 'CLAIM', 'WANT', '실수로 더 보낸 45만 원을 돌려받고 싶다.', 4),
  (168, 50, 'EVIDENCE', NULL, '이체 내역과 다른 동기들이 5만 원씩 보냈다는 단톡방 대화가 있다.', 5),
  (169, 51, 'FACT', NULL, '본인은 결혼식 비용을 축의금으로 정산하며 이미 식대와 답례품 비용으로 썼다.', 0),
  (170, 51, 'FACT', NULL, '본인은 상대방이 50만 원을 보낸 것을 보고 고마워서 부모님께도 이야기했다.', 1),
  (171, 51, 'FACT', 'QUOTE', '본인은 "다음에 네 결혼식 때 그만큼 하면 되지 않을까"라고 말했다.', 2),
  (172, 51, 'CLAIM', 'WANT', '이미 받은 축의금을 돌려달라는 것은 예의가 아니며, 돌려주더라도 한 번에 주기는 어렵다.', 3),
  (173, 52, 'FACT', 'WHEN', '상대방은 본인의 결혼식 날 아침 메이크업부터 피로연까지 약 9시간 동안 스냅 사진을 찍었다.', 0),
  (174, 52, 'FACT', NULL, '본인은 결혼식 석 달 전 상대방에게 "스냅 좀 부탁해도 될까?"라고 물었고, 상대방은 흔쾌히 승낙했다.', 1),
  (175, 52, 'FACT', NULL, '본인은 촬영 다음 주에 상대방에게 15만 원짜리 식사를 대접했다.', 2),
  (176, 52, 'FACT', NULL, '상대방은 축의금을 내지 않았다.', 3),
  (177, 52, 'CLAIM', 'WANT', '촬영은 고맙지만 축의금은 별개의 예의이므로, 다른 동아리 친구들처럼 10만 원을 받고 싶다.', 4),
  (178, 53, 'FACT', 'QUOTE', '본인은 부탁을 받았을 때 "내가 찍어 줄게, 그게 내 선물이야"라고 말했다.', 0),
  (179, 53, 'FACT', NULL, '본인은 촬영 장비 대여비 7만 원을 직접 냈다.', 1),
  (180, 53, 'FACT', NULL, '본인은 사진 1,200장을 보정해서 2주 뒤 앨범 파일로 전달했다.', 2),
  (181, 53, 'FACT', NULL, '같은 수준의 웨딩 스냅은 시세로 50만 원 안팎이다.', 3),
  (182, 53, 'CLAIM', 'WANT', '이미 축의금보다 큰 선물을 했으므로 따로 축의금을 낼 이유가 없다고 생각한다.', 4),
  (183, 54, 'FACT', 'WHEN', '본인은 3박 4일 출장 동안 하루 두 번 강아지 산책과 밥을 상대방에게 부탁했다.', 0),
  (184, 54, 'FACT', NULL, '본인은 산책할 때 목줄을 짧게 잡고 다른 개와 거리를 두라고 부탁했다.', 1),
  (185, 54, 'FACT', NULL, '출장 셋째 날 저녁 산책 중 본인의 강아지가 다른 대형견에게 다리를 물렸다.', 2),
  (186, 54, 'FACT', NULL, '병원비는 봉합 수술과 약값을 합쳐 40만 원이 나왔다.', 3),
  (187, 54, 'CLAIM', 'WANT', '맡은 동안 생긴 사고는 맡은 사람의 책임이므로, 병원비 40만 원 전액을 받고 싶다.', 4),
  (188, 55, 'FACT', NULL, '본인은 산책을 돈을 받지 않고 이웃끼리의 호의로 맡았다.', 0),
  (189, 55, 'FACT', NULL, '사고 당시 본인은 목줄을 짧게 잡고 있었고, 상대 대형견이 주인의 손에서 목줄이 풀린 채 달려왔다.', 1),
  (190, 55, 'FACT', NULL, '본인은 사고 직후 강아지를 안고 24시 동물병원으로 데려가 응급처치를 받게 했다.', 2),
  (191, 55, 'FACT', NULL, '대형견 주인의 연락처를 받아 두었다.', 3),
  (192, 55, 'CLAIM', 'WANT', '본인은 주의를 다했고, 물은 개의 주인이 책임져야 하므로 병원비를 낼 이유가 없다고 생각한다.', 4),
  (193, 56, 'FACT', 'WHEN', '본인은 상대방과 본인 자취방에서 라지 피자 한 판을 시켜 3만 2천 원을 1만 6천 원씩 나눠 냈다.', 0),
  (194, 56, 'FACT', NULL, '피자 여덟 조각 중 네 조각이 남았다.', 1),
  (195, 56, 'FACT', NULL, '상대방은 집에 가면서 남은 피자를 박스째 들고 나갔고 본인에게 묻지 않았다.', 2),
  (196, 56, 'FACT', 'QUOTE', '본인이 다음 날 이야기하자 상대방은 "너 배부르다고 했잖아, 먹을 사람이 가져가는 거지"라고 말했다.', 3),
  (197, 56, 'CLAIM', 'WANT', '반반 낸 음식이니 남은 것도 반반이고, 가져가려면 한마디는 물어봤어야 한다는 것을 인정받고 싶다.', 4),
  (198, 57, 'FACT', 'QUOTE', '피자를 먹던 중 상대방이 "아 배불러, 더는 못 먹겠다"고 말했다.', 0),
  (199, 57, 'FACT', NULL, '본인은 다음 날 아침으로 먹으려고 남은 피자를 가져갔다.', 1),
  (200, 57, 'FACT', NULL, '본인은 상대방 방에 쓰레기가 남지 않게 박스째 들고 나간 것이다.', 2),
  (201, 57, 'CLAIM', 'WANT', '배부르다고 한 사람 대신 먹을 사람이 가져간 것은 자연스러운 일이라고 생각한다.', 3),
  (202, 58, 'FACT', 'WHEN', '본인은 공연 2주 전 새벽 2시부터 4시까지 취소표를 새로고침해서 두 장을 잡았다.', 0),
  (203, 58, 'FACT', NULL, '한 장은 본인의 표, 한 장은 상대방이 부탁한 표였다.', 1),
  (204, 58, 'FACT', NULL, '표값 15만 원은 상대방이 본인에게 바로 보냈다.', 2),
  (205, 58, 'FACT', NULL, '상대방은 공연 사흘 전 회사 일로 못 가게 되었다며 그 표를 25만 원에 다른 사람에게 넘겼다.', 3),
  (206, 58, 'FACT', NULL, '공연장 옆자리에는 모르는 사람이 앉았다.', 4),
  (207, 58, 'CLAIM', 'WANT', '본인이 잡아 준 표로 생긴 차익 10만 원을 받고 싶다.', 5),
  (208, 59, 'FACT', NULL, '본인은 표값 15만 원을 바로 보냈다.', 0),
  (209, 59, 'FACT', NULL, '본인은 공연 사흘 전 회사에서 갑자기 주말 출근 지시를 받았다.', 1),
  (210, 59, 'FACT', NULL, '본인은 처음에 정가로 넘기려 했지만, 양도 글에 연락한 사람이 먼저 25만 원을 제안했다.', 2),
  (211, 59, 'CLAIM', 'WANT', '표값을 낸 본인의 표이므로 어떻게 처분할지는 본인의 자유라고 생각한다.', 3),
  (212, 60, 'FACT', 'WHEN', '본인 가게 CCTV에 상대방이 저녁 10시 14분에 아이스크림 두 개를 들고 나가는 장면이 찍혔다.', 0),
  (213, 60, 'FACT', 'WHAT', '본인 가게 결제 단말기 기록에는 그 시각 2,500원 결제가 한 건만 있다.', 1),
  (214, 60, 'FACT', NULL, '본인은 가게 문 앞 전단에 "문의는 가게 이름으로 검색되는 플레이스 채팅"이라고만 적어두었고 전화번호는 붙여두지 않았다.', 2),
  (215, 60, 'CLAIM', 'WANT', '결제 오류가 의심됐다면 물건을 가져가기 전에 사장인 본인에게 먼저 알렸어야 한다는 것을 인정받고 싶다.', 3),
  (216, 60, 'EVIDENCE', NULL, 'CCTV 영상 캡처와 단말기 결제 내역 출력본이 있다.', 4),
  (217, 61, 'FACT', 'WHEN', '본인은 아이스크림 하나를 결제했는데 휴대폰에 같은 금액 결제 알림이 두 번 왔다.', 0),
  (218, 61, 'FACT', NULL, '본인은 가게 안에서 사장 연락처를 찾았지만 전화번호가 어디에도 없었다.', 1),
  (219, 61, 'FACT', NULL, '본인은 낸 돈만큼만 가져간다는 생각으로 같은 가격의 아이스크림을 하나 더 가져갔다.', 2),
  (220, 61, 'CLAIM', 'WANT', '이중으로 낸 돈만큼 물건을 가져간 것이니 본인이 훔친 것은 아니라고 생각한다.', 3),
  (221, 61, 'EVIDENCE', NULL, '카드사 앱의 결제 알림 두 건 캡처가 있다.', 4),
  (222, 62, 'FACT', 'WHEN', '본인은 넉 달 전 상대방에게 100만 원을 빌려주었고, 6개월 뒤에 갚기로 했다.', 0),
  (223, 62, 'FACT', 'QUOTE', '상대방은 빌릴 때 "월세가 밀려서 급해"라고 말했다.', 1),
  (224, 62, 'FACT', NULL, '본인은 지난주 상대방의 인스타그램에서 4박 5일 일본 여행 사진을 보았다.', 2),
  (225, 62, 'FACT', NULL, '갚기로 한 날까지는 두 달이 남아 있다.', 3),
  (226, 62, 'CLAIM', 'WANT', '여행 갈 돈이 있다면 갚을 돈도 있다고 보고, 지금 당장 100만 원을 돌려받고 싶다.', 4),
  (227, 63, 'FACT', NULL, '본인은 빌린 돈으로 밀린 월세 두 달 치를 냈다.', 0),
  (228, 63, 'FACT', NULL, '일본 여행은 돈을 빌리기 전인 7개월 전에 항공권과 숙소를 결제해 두었다.', 1),
  (229, 63, 'FACT', NULL, '여행 경비 대부분은 이미 결제한 항공권 · 숙소였고, 현지에서는 약 30만 원을 썼다.', 2),
  (230, 63, 'FACT', NULL, '본인은 매달 20만 원씩 모아 약속한 날에 갚을 계획이다.', 3),
  (231, 63, 'CLAIM', 'WANT', '약속한 날짜에 갚을 것이므로 그 전에 갚으라고 할 이유는 없다고 생각한다.', 4),
  (232, 64, 'FACT', 'WHEN', '추석 전날 총무팀이 자리마다 선물세트를 놓았고, 본인 자리 세트에는 본인 이름 스티커가 붙어 있었다.', 0),
  (233, 64, 'FACT', NULL, '본인이 외근에서 돌아왔을 때 상대방이 본인 세트를 뜯어 샴푸와 바디워시를 회사 샤워실에서 반쯤 쓴 상태였다.', 1),
  (234, 64, 'FACT', 'QUOTE', '상대방은 "회사가 준 건데 총무팀에 말해서 바꾸면 되잖아"라고 말했다.', 2),
  (235, 64, 'CLAIM', 'WANT', '상대방이 같은 구성의 세트를 새로 사서 돌려줘야 한다고 생각한다.', 3),
  (236, 64, 'EVIDENCE', NULL, '이름 스티커가 붙은 상자 사진이 있다.', 4),
  (237, 65, 'FACT', NULL, '본인 자리에도 같은 세트가 있었는데 본인 것은 이름 스티커가 떨어져 있었다.', 0),
  (238, 65, 'FACT', NULL, '본인은 상대방 자리 쪽 세트가 본인 것인 줄 알고 뜯었다.', 1),
  (239, 65, 'FACT', NULL, '총무팀은 남는 세트가 한두 개 있을 수 있다고 했다.', 2),
  (240, 65, 'CLAIM', 'WANT', '일부러 한 것이 아니고 회사가 나눠준 물건이니 총무팀에서 바꿔주면 된다고 생각한다.', 3),
  (241, 66, 'FACT', 'WHEN', '본인은 상대방의 자소서 네 문항을 밤 11시부터 새벽 4시까지 고쳐 주었다.', 0),
  (242, 66, 'FACT', NULL, '본인은 문장 구조와 소제목을 새로 쓰고, 경험을 배치하는 순서를 바꾸었다.', 1),
  (243, 66, 'FACT', NULL, '상대방은 그 자소서로 서류에 합격했다.', 2),
  (244, 66, 'FACT', NULL, '본인은 한 달 뒤 다른 스터디원에게서 "○○ 합격 자소서"라는 파일을 받았는데, 본인이 고친 그 자소서였다.', 3),
  (245, 66, 'CLAIM', 'WANT', '자소서 공유를 멈추거나, 공유할 때 "첨삭: 원고"라고 표시해 주었으면 한다.', 4),
  (246, 67, 'FACT', NULL, '자소서에 쓴 경험과 성과는 모두 본인이 직접 겪은 일이다.', 0),
  (247, 67, 'FACT', NULL, '본인은 취업을 준비하는 후배 세 명이 부탁해서 참고용으로 보여 주었다.', 1),
  (248, 67, 'FACT', NULL, '본인은 상대방이 고쳐 준 부분이 많다는 것을 인정한다.', 2),
  (249, 67, 'CLAIM', 'WANT', '본인의 경험으로 쓴 본인의 자소서이므로, 참고용으로 보여 준 것을 문제 삼을 일은 아니라고 생각한다.', 3),
  (250, 68, 'FACT', 'WHEN', '본인은 석 달 전부터 평일 밤 9시~11시 사이 윗집에서 아이가 뛰는 소리를 들었다.', 0),
  (251, 68, 'FACT', NULL, '본인은 관리사무소를 통해 소음 이야기를 전했고, 이틀 뒤 윗집이 사과 편지와 사과 한 상자를 문 앞에 두고 갔다.', 1),
  (252, 68, 'FACT', NULL, '그 뒤 일주일 동안 밤 10시 이후 쿵쿵 소리가 다섯 번 났다.', 2),
  (253, 68, 'CLAIM', 'WANT', '사과와 과일은 고맙지만 소음이 줄지 않으면 의미가 없으니 매트 설치 같은 실제 조치를 해 줬으면 한다.', 3),
  (254, 68, 'EVIDENCE', NULL, '소음이 날 때마다 휴대폰 앱으로 잰 소음 기록과 시간 메모가 있다.', 4),
  (255, 69, 'FACT', NULL, '본인 집에는 다섯 살 아이가 있고, 거실에 두께 1.5cm 놀이 매트를 깔아 두었다.', 0),
  (256, 69, 'FACT', NULL, '본인은 사과 편지에 "아이에게 뛰지 말라고 계속 이야기하겠다"고 적었다.', 1),
  (257, 69, 'FACT', NULL, '본인은 편지를 보낸 뒤 아이를 밤 9시 반에 재우려고 노력하고 있다.', 2),
  (258, 69, 'CLAIM', 'WANT', '아이를 키우는 집에서 소음을 완전히 없애기는 어렵고, 노력하고 있다는 것을 알아 줬으면 한다.', 3),
  (259, 70, 'FACT', 'WHEN', '본인은 지난달 회사 근처 원룸으로 독립했고, 한 달 뒤 처음 본가에 갔다.', 0),
  (260, 70, 'FACT', NULL, '본인 방에는 김장 용품, 실내 자전거, 계절 옷 상자가 들어와 있었다.', 1),
  (261, 70, 'FACT', NULL, '본인의 책상과 책장은 베란다로 옮겨져 있었고, 책장 안 앨범 몇 권은 상자에 담겨 있었다.', 2),
  (262, 70, 'FACT', NULL, '부모님은 방을 바꾸기 전에 본인에게 연락하지 않았다.', 3),
  (263, 70, 'CLAIM', 'WANT', '방을 쓰는 것은 부모님 자유지만, 적어도 미리 말해 주고 본인 물건은 본인이 정리할 기회를 줬어야 한다고 생각한다.', 4),
  (264, 71, 'FACT', NULL, '본인들은 자녀가 독립하면서 "필요한 건 다 가져간다"고 말해서 남은 물건은 정리해도 되는 줄 알았다.', 0),
  (265, 71, 'FACT', NULL, '본인들 집은 방이 세 개라 김장철마다 거실에 짐을 쌓아 두었다.', 1),
  (266, 71, 'FACT', NULL, '본인들은 앨범과 상장은 버리지 않고 상자에 따로 담아 두었다.', 2),
  (267, 71, 'CLAIM', 'WANT', '독립한 자녀의 방을 집 사정에 맞게 쓰는 것은 부모의 권리라고 생각한다.', 3),
  (268, 72, 'FACT', 'WHEN', '본인을 포함한 친구 네 명은 한 달 전 제주도 2박 3일 숙소를 60만 원에 예약했다.', 0),
  (269, 72, 'FACT', NULL, '숙소는 예약할 때부터 출발 7일 전 이후에는 환불이 안 되는 조건이었다.', 1),
  (270, 72, 'FACT', NULL, '상대방은 출발 3일 전 단톡방에 "회사 출장 때문에 못 갈 것 같아"라고 알렸다.', 2),
  (271, 72, 'FACT', NULL, '남은 세 명이 숙소비 60만 원을 20만 원씩 나눠 냈다.', 3),
  (272, 72, 'CLAIM', 'WANT', '빠진 사람 몫까지 셋이 떠안았으므로, 상대방이 처음 정한 몫인 15만 원을 내야 한다고 생각한다.', 4),
  (273, 73, 'FACT', NULL, '본인은 출발 3일 전 회사에서 갑자기 부산 출장 지시를 받았다.', 0),
  (274, 73, 'FACT', NULL, '본인은 숙소비를 아직 보내지 않은 상태였다.', 1),
  (275, 73, 'FACT', NULL, '친구들은 4인실을 세 명이 넓게 썼다.', 2),
  (276, 73, 'FACT', NULL, '본인은 출장 지시를 받은 날 바로 단톡방에 알렸다.', 3),
  (277, 73, 'CLAIM', 'WANT', '일부러 빠진 것이 아니므로 15만 원을 다 내는 것은 지나치다고 생각한다.', 4),
  (278, 74, 'FACT', 'WHEN', '본인은 지난주 상대방 집에서 영화를 보다가 넷플릭스 계정 이름이 상대방의 전 애인 이름인 것을 봤다.', 0),
  (279, 74, 'FACT', NULL, '상대방은 헤어진 지 1년이 넘었지만 그 계정에 프로필 하나를 받아 계속 쓰고 있다.', 1),
  (280, 74, 'FACT', 'QUOTE', '상대방은 "돈도 안 내고 연락도 안 하는데 뭐가 문제냐"고 말했다.', 2),
  (281, 74, 'CLAIM', 'WANT', '헤어진 사람과 계정을 공유하는 것은 작은 연결이라도 남아 있는 것이니 정리해 달라고 요청하고 싶다.', 3),
  (282, 74, 'EVIDENCE', NULL, '넷플릭스 프로필 선택 화면 사진이 있다.', 4),
  (283, 75, 'FACT', NULL, '본인은 전 애인과 헤어질 때 계정 정리 이야기를 하지 않았고 그 뒤로 연락한 적이 없다.', 0),
  (284, 75, 'FACT', NULL, '본인은 그 계정에 돈을 내지 않고 있고, 전 애인도 아무 말을 하지 않았다.', 1),
  (285, 75, 'FACT', 'QUOTE', '본인은 상대방에게 "새로 가입하면 매달 돈이 나가니까 그냥 쓰는 것"이라고 말했다.', 2),
  (286, 75, 'CLAIM', 'WANT', '계정은 그냥 서비스일 뿐 감정적인 의미가 없으므로 억지로 끊으라고 하는 것은 지나치다고 생각한다.', 3),
  (287, 76, 'FACT', 'WHEN', '본인은 이직이 확정된 날 저녁 상대방에게만 전화로 먼저 소식을 알렸다.', 0),
  (288, 76, 'FACT', NULL, '본인은 아직 현재 회사에 퇴사 의사를 밝히기 전이었다.', 1),
  (289, 76, 'FACT', 'QUOTE', '다음 날 아침 상대방이 동창 단톡방(23명)에 "얘 이직한대! 다들 축하해 줘!"라고 올렸다.', 2),
  (290, 76, 'FACT', NULL, '단톡방에는 현재 회사 같은 팀 동료와 친한 동창도 있었다.', 3),
  (291, 76, 'CLAIM', 'WANT', '본인의 소식은 본인이 원하는 때에 직접 알리고 싶었고, 상대방이 먼저 물어봤어야 한다는 것을 인정받고 싶다.', 4),
  (292, 77, 'FACT', NULL, '본인은 상대방의 이직 소식이 너무 기뻐서 축하를 많이 받게 해 주고 싶었다.', 0),
  (293, 77, 'FACT', NULL, '상대방은 전화로 이야기할 때 "비밀로 해 달라"는 말을 하지 않았다.', 1),
  (294, 77, 'FACT', NULL, '본인은 상대방이 퇴사 의사를 아직 밝히지 않았다는 것을 몰랐다.', 2),
  (295, 77, 'CLAIM', 'WANT', '나쁜 소식도 아니고 축하하려고 한 것이므로 잘못이라고 보기 어렵다고 생각한다.', 3),
  (296, 78, 'FACT', 'WHEN', '본인은 친구 다섯 명과 단톡방에서 한 명당 3만 원씩 모아 생일 선물을 사기로 했다.', 0),
  (297, 78, 'FACT', 'QUOTE', '생일자인 상대방이 단톡방에 "필요한 거 내가 살게, 그냥 현금으로 보내줘"라고 보냈다.', 1),
  (298, 78, 'FACT', NULL, '본인은 무선 이어폰을 사 주려고 미리 후보를 찾아 두었다.', 2),
  (299, 78, 'CLAIM', 'WANT', '선물은 주는 사람이 마음을 담아 고르는 것이고, 받는 사람이 현금을 요구하는 것은 선물의 의미를 없애는 일이라고 생각한다.', 3),
  (300, 79, 'FACT', NULL, '본인은 작년 생일에 받은 선물 세 개 중 두 개를 거의 쓰지 않았다.', 0),
  (301, 79, 'FACT', NULL, '본인은 이번 달에 노트북이 고장 나서 수리비가 필요했다.', 1),
  (302, 79, 'FACT', 'QUOTE', '본인은 "다들 고르느라 고생하지 말고 내가 필요한 데 쓰면 서로 좋잖아"라고 말했다.', 2),
  (303, 79, 'CLAIM', 'WANT', '필요한 데 쓰는 것이 주는 사람의 돈도 아끼는 효율적인 방법이라고 생각한다.', 3),
  (304, 80, 'FACT', 'WHEN', '상대방은 2년 전 보호소에서 고양이를 입양해 함께 사는 집으로 데려왔다.', 0),
  (305, 80, 'FACT', NULL, '본인은 2년 동안 아침저녁 밥과 화장실 청소를 거의 매일 맡았다.', 1),
  (306, 80, 'FACT', NULL, '상대방은 야근이 잦아 평일에는 밤 11시 넘어 집에 오는 날이 많았다.', 2),
  (307, 80, 'FACT', NULL, '고양이는 밤마다 본인의 방에서 잔다.', 3),
  (308, 80, 'CLAIM', 'WANT', '실제로 고양이를 키운 사람은 본인이므로, 이사할 때 고양이를 본인이 데려가고 싶다.', 4),
  (309, 81, 'FACT', NULL, '본인은 보호소에서 입양 절차를 밟았고, 입양 서류와 동물 등록에 본인 이름이 올라 있다.', 0),
  (310, 81, 'FACT', NULL, '본인은 2년 동안 사료값과 모래값, 예방접종과 중성화 수술비를 포함한 병원비 약 180만 원을 모두 냈다.', 1),
  (311, 81, 'FACT', NULL, '본인은 주말에는 고양이를 돌보고 병원에도 직접 데려갔다.', 2),
  (312, 81, 'CLAIM', 'WANT', '입양한 사람도 돈을 낸 사람도 본인이므로 고양이는 본인이 데려가야 한다고 생각한다.', 3),
  (313, 82, 'FACT', 'WHEN', '본인은 지난주 금요일 점심시간에 상대방이 복권을 산다고 하자 번호 여섯 개를 불러 주었다.', 0),
  (314, 82, 'FACT', NULL, '본인이 부른 번호는 본인의 생일과 휴대폰 번호 뒷자리를 섞은 것이었다.', 1),
  (315, 82, 'FACT', NULL, '상대방은 그 번호로 5천 원어치 복권을 샀고, 그중 한 줄이 3등(약 150만 원)에 당첨되었다.', 2),
  (316, 82, 'FACT', NULL, '번호를 부를 때 당첨금을 나누자는 이야기는 하지 않았다.', 3),
  (317, 82, 'CLAIM', 'WANT', '그 번호는 본인이 만든 것이므로 당첨금의 절반인 75만 원을 받고 싶다.', 4),
  (318, 83, 'FACT', 'QUOTE', '본인이 "번호 뭐 할까?"라고 하자 상대방이 장난스럽게 번호를 불러 주었다.', 0),
  (319, 83, 'FACT', NULL, '복권값 5천 원은 본인이 냈고, 복권도 본인이 직접 판매점에 가서 샀다.', 1),
  (320, 83, 'FACT', NULL, '본인은 당첨된 다음 날 상대방에게 고맙다며 커피를 샀다.', 2),
  (321, 83, 'CLAIM', 'WANT', '돈을 내고 산 사람이 본인이므로 당첨금을 나눌 의무는 없다고 생각한다.', 3),
  (322, 84, 'FACT', 'WHEN', '본인은 4년 전 부모님 휴대폰을 바꿔 드리면서 요금 두 대분과 OTT 구독료를 본인 카드 자동이체로 걸어 두었다.', 0),
  (323, 84, 'FACT', NULL, '매달 나가는 금액은 휴대폰 두 대 8만 2천 원과 OTT 1만 3,500원이다.', 1),
  (324, 84, 'FACT', NULL, '본인은 언니에게 이 사실을 말한 적이 없다.', 2),
  (325, 84, 'FACT', 'QUOTE', '명절에 이 이야기가 나오자 상대방은 "왜 말을 안 했어? 내가 알아서 물어봤어야 해?"라고 말했다.', 3),
  (326, 84, 'CLAIM', 'WANT', '앞으로는 이 비용을 남매가 나눠 냈으면 좋겠다.', 4),
  (327, 84, 'EVIDENCE', NULL, '4년치 카드 자동이체 내역이 있다.', 5),
  (328, 85, 'FACT', NULL, '본인은 부모님 휴대폰 요금이 어떻게 나가는지 한 번도 들은 적이 없다.', 0),
  (329, 85, 'FACT', NULL, '본인은 부모님 생신과 명절에 용돈과 선물을 따로 챙겨 왔다.', 1),
  (330, 85, 'FACT', NULL, '본인은 상대방이 말해 줬다면 당연히 나눠 냈을 것이라고 생각한다.', 2),
  (331, 85, 'CLAIM', 'WANT', '앞으로 나눠 내는 것은 좋지만, 말하지 않았던 지난 4년치를 나눠 내라는 것은 받아들이기 어렵다.', 3),
  (332, 86, 'FACT', 'WHEN', '본인은 월요일 아침 편의점에서 산 3,800원짜리 푸딩에 본인 이름을 적은 메모를 붙여 공용 냉장고에 넣었다.', 0),
  (333, 86, 'FACT', NULL, '푸딩의 유통기한은 그날 날짜였다.', 1),
  (334, 86, 'FACT', NULL, '본인이 오후 5시에 냉장고를 열었을 때 푸딩이 없었고, 상대방이 점심 뒤에 먹었다고 말했다.', 2),
  (335, 86, 'FACT', 'QUOTE', '상대방은 "유통기한 오늘이라 어차피 버려질 것 같아서 먹었다"고 말했다.', 3),
  (336, 86, 'CLAIM', 'WANT', '이름을 써 둔 남의 음식을 먹은 것은 잘못이고, 같은 푸딩을 사 줘야 한다고 생각한다.', 4),
  (337, 86, 'EVIDENCE', NULL, '냉장고에 붙여둔 이름 메모와 편의점 영수증이 있다.', 5),
  (338, 87, 'FACT', NULL, '회사 공용 냉장고는 매주 월요일 오후 3시에 유통기한이 지난 음식을 총무팀이 버린다.', 0),
  (339, 87, 'FACT', NULL, '본인은 오후 2시쯤 푸딩의 유통기한이 오늘인 것을 보고 3시 정리 때 버려질 거라고 생각했다.', 1),
  (340, 87, 'FACT', NULL, '본인은 푸딩을 먹은 뒤 상대방에게 바로 말하지 않았고, 상대방이 물어봤을 때 말했다.', 2),
  (341, 87, 'CLAIM', 'WANT', '어차피 버려질 음식을 먹은 것이므로 크게 잘못한 것은 아니라고 생각한다.', 3),
  (342, 88, 'FACT', 'WHEN', '본인은 1년 전 퇴근 후 술자리에서 "동네 반찬가게 반찬을 정기배송하는 앱을 만들면 좋겠다"고 처음 말했다.', 0),
  (343, 88, 'FACT', NULL, '그 자리에서 본인은 반찬가게와 구독 고객을 연결하는 방식과 이름 후보도 이야기했다.', 1),
  (344, 88, 'FACT', NULL, '본인의 휴대폰에 그날 대화 일부가 녹음되어 있다.', 2),
  (345, 88, 'FACT', NULL, '상대방은 6개월 뒤 같은 방식의 반찬 정기배송 서비스를 창업했고, 최근 투자 유치를 진행하고 있다.', 3),
  (346, 88, 'CLAIM', 'WANT', '핵심 아이디어를 낸 사람으로서 회사 지분 10%를 받고 싶다.', 4),
  (347, 89, 'FACT', NULL, '본인은 퇴사 후 1년 동안 개발자 한 명과 함께 앱을 만들고 반찬가게 40곳을 직접 찾아가 계약했다.', 0),
  (348, 89, 'FACT', NULL, '본인은 창업 준비에 퇴직금 2천만 원을 썼다.', 1),
  (349, 89, 'FACT', NULL, '술자리에서 함께 창업하자거나 지분을 나누자는 이야기는 없었다.', 2),
  (350, 89, 'FACT', NULL, '본인은 창업 전에 상대방에게 "그때 얘기한 거 내가 해 보려고"라고 말했고, 상대방은 "잘 해 봐"라고 답했다.', 3),
  (351, 89, 'CLAIM', 'WANT', '아이디어는 누구나 낼 수 있고, 회사를 만든 것은 본인의 1년이므로 지분을 줄 이유가 없다고 생각한다.', 4),
  (352, 90, 'FACT', 'WHEN', '상대방은 본인과 사귀기 두 달 전에 4박 5일 오사카 여행 항공권과 숙소를 혼자 예약했다.', 0),
  (353, 90, 'FACT', NULL, '본인은 사귄 지 한 달째에 상대방이 출국하기 사흘 전에야 여행 이야기를 처음 들었다.', 1),
  (354, 90, 'FACT', 'QUOTE', '본인이 "나도 같이 가면 안 돼?"라고 묻자 상대방은 "이번엔 혼자 쉬고 싶어"라고 말했다.', 2),
  (355, 90, 'CLAIM', 'WANT', '연인이 된 뒤에는 같이 가자고 한 번쯤은 물어봤어야 하고, 적어도 일찍 알려줬어야 한다는 것을 인정받고 싶다.', 3),
  (356, 91, 'FACT', NULL, '본인은 회사 일로 지쳐서 혼자 쉬려고 사귀기 전에 여행을 예약했다.', 0),
  (357, 91, 'FACT', NULL, '본인 숙소는 1인실 게스트하우스였고 항공권 변경 수수료가 비쌌다.', 1),
  (358, 91, 'FACT', NULL, '본인은 여행 중에 매일 저녁 영상통화를 했고 상대방 선물을 사 왔다.', 2),
  (359, 91, 'CLAIM', 'WANT', '원래 계획대로 혼자 다녀온 것은 잘못이 아니며, 혼자만의 시간도 존중받아야 한다고 생각한다.', 3),
  (360, 92, 'FACT', 'WHEN', '본인은 상대방 생일에 20만 원짜리 무선 이어폰을 선물했다.', 0),
  (361, 92, 'FACT', NULL, '본인은 상대방이 예전에 쓰던 이어폰이 고장 났다는 이야기를 듣고 두 주 동안 고민해서 골랐다.', 1),
  (362, 92, 'FACT', NULL, '일주일 뒤 본인이 사는 동네의 중고 거래 앱에 같은 이어폰이 미개봉 15만 원으로 올라왔고, 판매자는 상대방이었다.', 2),
  (363, 92, 'FACT', NULL, '상대방은 그 사실을 본인에게 먼저 말하지 않았다.', 3),
  (364, 92, 'CLAIM', 'WANT', '고민해서 고른 선물을 말없이 판 것에 대해 공식적으로 사과받고 싶다.', 4),
  (365, 93, 'FACT', NULL, '본인은 생일 사흘 전에 같은 회사 제품의 이어폰을 이미 새로 샀다.', 0),
  (366, 93, 'FACT', NULL, '본인은 선물을 받은 자리에서 그 사실을 말하면 상대방이 무안할까 봐 말하지 못했다.', 1),
  (367, 93, 'FACT', NULL, '본인은 판매 글을 상대방이 볼 수 있다는 생각을 하지 못했다.', 2),
  (368, 93, 'CLAIM', 'WANT', '선물은 받은 순간 본인의 물건이고, 쓰지 않고 두는 것보다 파는 것이 낫다고 생각한다. 다만 서운하게 한 점은 미안하다.', 3),
  (369, 94, 'FACT', 'WHEN', '상대방은 결혼식 두 달 전 본인에게 축가를 부탁했고, 본인은 승낙했다.', 0),
  (370, 94, 'FACT', NULL, '본인은 노래 연습을 위해 한 달 동안 주 2회 보컬 레슨을 받았고, 레슨비로 30만 원을 냈다.', 1),
  (371, 94, 'FACT', 'QUOTE', '결혼식 하루 전 저녁 상대방이 "신부 쪽에서 업체 부르자고 해서, 미안"이라는 메시지를 보냈다.', 2),
  (372, 94, 'FACT', NULL, '본인은 레슨을 받는다는 사실을 상대방에게 결혼식 3주 전에 말했다.', 3),
  (373, 94, 'CLAIM', 'WANT', '축가를 위해 쓴 레슨비 30만 원을 돌려받고 싶다.', 4),
  (374, 95, 'FACT', NULL, '본인은 레슨을 받으라고 한 적이 없다.', 0),
  (375, 95, 'FACT', NULL, '신부 측 부모님이 결혼식 사흘 전 전문 축가 업체를 부르자고 했고, 본인은 그 뜻을 따르기로 했다.', 1),
  (376, 95, 'FACT', NULL, '본인은 원고에게 미안해서 결혼식 날 따로 감사 선물을 준비했지만, 원고는 결혼식에 오지 않았다.', 2),
  (377, 95, 'CLAIM', 'WANT', '레슨은 원고가 스스로 선택한 것이므로 비용을 낼 이유는 없다고 생각한다. 다만 늦게 알린 것은 미안하다.', 3),
  (378, 96, 'FACT', 'WHEN', '본인은 2년째 매주 토요일 부모님 댁에 가서 장을 보고, 한 달에 두 번은 아버지 병원 진료에 모시고 간다.', 0),
  (379, 96, 'FACT', NULL, '본인은 매달 부모님께 20만 원을 보낸다.', 1),
  (380, 96, 'FACT', 'QUOTE', '추석에 상대방이 친척들 앞에서 "그래도 생활비는 내가 제일 많이 드리잖아"라고 말했다.', 2),
  (381, 96, 'CLAIM', 'WANT', '효도를 돈의 액수로만 따지는 것은 부당하며, 본인이 쓰는 시간도 같은 무게로 인정받고 싶다.', 3),
  (382, 97, 'FACT', NULL, '본인은 지방 근무라 부모님 댁까지 편도 세 시간이 걸려 자주 찾아갈 수 없다.', 0),
  (383, 97, 'FACT', NULL, '본인은 5년째 매달 50만 원을 보내고 있고, 작년 부모님 집 보일러 교체비 200만 원도 혼자 냈다.', 1),
  (384, 97, 'FACT', 'QUOTE', '본인은 친척이 "작은아들이 고생이 많다"고 하자 그 말에 답하며 생활비 이야기를 꺼냈다.', 2),
  (385, 97, 'CLAIM', 'WANT', '본인이 할 수 있는 방식으로 최선을 다하고 있으며, 돈으로 하는 효도를 깎아내리지 말았으면 한다.', 3),
  (386, 98, 'FACT', 'WHEN', '본인은 3년째 다니는 미용실을 상대방에게 소개해 주었다.', 0),
  (387, 98, 'FACT', NULL, '상대방은 그 미용실에서 본인의 인스타그램 사진을 보여주며 같은 애쉬 브라운 염색과 S컬 펌을 했다.', 1),
  (388, 98, 'FACT', NULL, '본인과 상대방은 같은 층 같은 팀에서 일하고, 팀원들이 "쌍둥이냐"고 농담했다.', 2),
  (389, 98, 'FACT', 'QUOTE', '본인이 서운하다고 하자 상대방은 "머리에 저작권 있어?"라고 말했다.', 3),
  (390, 98, 'CLAIM', 'WANT', '같은 공간에서 매일 보는 사이라면 똑같이 하기 전에 한 번은 물어봤어야 한다는 것을 인정받고 싶다.', 4),
  (391, 99, 'FACT', NULL, '본인은 상대방 머리가 잘 어울려서 미용실과 스타일을 물어봤던 것이다.', 0),
  (392, 99, 'FACT', NULL, '본인은 디자이너가 "이 스타일이 얼굴형에 잘 맞는다"고 추천해서 그대로 했다.', 1),
  (393, 99, 'FACT', NULL, '본인 머리는 상대방보다 기장이 10cm 정도 짧다.', 2),
  (394, 99, 'CLAIM', 'WANT', '머리 모양은 누구의 것도 아니고, 좋아 보여서 따라 한 것은 칭찬에 가깝다고 생각한다.', 3),
  (395, 100, 'FACT', 'WHEN', '본인은 석 달 전 분기 보고서에 매출 수치를 한 자리 잘못 넣었고, 상대방이 제출 전에 이를 고쳐 주었다.', 0),
  (396, 100, 'FACT', NULL, '상대방은 그때 본인에게도 팀장에게도 아무 말을 하지 않았다.', 1),
  (397, 100, 'FACT', 'QUOTE', '이번 주 팀 성과 회의에서 상대방이 팀장 앞에서 "그때 그 보고서 제가 수치 고쳤었죠"라고 말했다.', 2),
  (398, 100, 'FACT', NULL, '그 말을 들은 팀장은 본인에게 "그런 일이 있었어?"라고 물었다.', 3),
  (399, 100, 'CLAIM', 'WANT', '고쳐준 것은 고맙지만, 공을 인정받고 싶었다면 그때 말했어야 하고 성과 회의에서 꺼낸 것은 본인을 깎아내린 것이라고 생각한다.', 4),
  (400, 101, 'FACT', NULL, '본인은 그 보고서 마감이 급해서 고치는 게 먼저라고 생각했고 그 뒤로 바빠서 따로 말하지 못했다.', 0),
  (401, 101, 'FACT', NULL, '이번 성과 회의에서 팀장이 본인에게 "올해 협업에서 기여한 사례"를 구체적으로 말해 달라고 했다.', 1),
  (402, 101, 'FACT', NULL, '본인은 상대방 이름을 말하지 않고 "그 보고서"라고만 했다.', 2),
  (403, 101, 'FACT', 'QUOTE', '본인은 회의가 끝나고 상대방에게 "불편했으면 미안해요, 그런 뜻 아니었어요"라고 메시지를 보냈다.', 3),
  (404, 101, 'CLAIM', 'WANT', '사실을 말한 것뿐이고 상대방을 깎아내릴 의도는 없었다고 생각한다.', 4),
  (405, 102, 'FACT', 'WHEN', '본인은 1년 전부터 월 2만 3천 원짜리 유튜브 프리미엄 가족 요금제를 결제하고 있다.', 0),
  (406, 102, 'FACT', 'QUOTE', '본인은 1년 전 상대방에게 "자리 남으니까 그냥 써"라고 말했다.', 1),
  (407, 102, 'FACT', NULL, '가족 요금제에는 본인, 상대방, 부모님 두 분이 함께 쓰고 있다.', 2),
  (408, 102, 'FACT', NULL, '상대방은 지난달 취업해 월급을 받기 시작했다.', 3),
  (409, 102, 'FACT', NULL, '본인은 1년 동안 상대방에게 이용료 이야기를 따로 꺼낸 적이 없다.', 4),
  (410, 102, 'CLAIM', 'WANT', '1년 치 이용료를 네 명으로 나눈 금액(약 6만 9천 원)을 받고, 앞으로도 매달 나눠 내기를 바란다.', 5),
  (411, 103, 'FACT', NULL, '본인은 1년 전 취업 준비생이었고, 상대방이 먼저 그냥 쓰라고 했다.', 0),
  (412, 103, 'FACT', NULL, '본인은 그동안 이용료를 내야 한다는 이야기를 들은 적이 없다.', 1),
  (413, 103, 'FACT', NULL, '본인은 취업 후 첫 월급으로 부모님과 상대방에게 저녁을 샀다.', 2),
  (414, 103, 'CLAIM', 'WANT', '앞으로 매달 나눠 내는 것은 좋지만, 그냥 쓰라고 했던 지난 1년 치를 내라는 것은 맞지 않다고 생각한다.', 3),
  (415, 104, 'FACT', 'WHEN', '본인은 친구 생일 3주 전 단톡방에 한 명당 3만 원씩 모아 15만 원짜리 블루투스 스피커를 사자고 제안했다.', 0),
  (416, 104, 'FACT', 'QUOTE', '상대방은 "나는 따로 할게, 너희끼리 해"라고 답했다.', 1),
  (417, 104, 'FACT', NULL, '생일 파티에서 상대방은 혼자 20만 원짜리 향수를 선물했다.', 2),
  (418, 104, 'FACT', NULL, '생일자는 향수를 먼저 뜯고 크게 기뻐했고, 단체 선물은 그 뒤에 열었다.', 3),
  (419, 104, 'CLAIM', 'WANT', '빠지는 것은 자유지만, 혼자 더 비싼 선물을 준 것은 단체를 들러리로 만든 것이라고 생각한다.', 4),
  (420, 105, 'FACT', NULL, '본인은 생일자와 중학교 때부터 알던 사이라 따로 챙기고 싶었다.', 0),
  (421, 105, 'FACT', NULL, '본인은 단체 선물 이야기가 나오기 전부터 그 향수를 사 두었다.', 1),
  (422, 105, 'FACT', NULL, '본인은 단톡방에 빠진다고 미리 말했다.', 2),
  (423, 105, 'CLAIM', 'WANT', '누구에게 얼마짜리 선물을 할지는 개인의 자유라고 생각한다.', 3),
  (424, 106, 'FACT', 'WHEN', '본인은 2주 해외여행 동안 키가 1미터쯤 되는 몬스테라 화분을 상대방에게 맡겼다.', 0),
  (425, 106, 'FACT', NULL, '본인은 맡기면서 "일주일에 두 번, 흙이 마르면 물을 듬뿍 주세요"라고 적은 메모를 함께 건넸다.', 1),
  (426, 106, 'FACT', NULL, '돌아와 보니 잎 대부분이 갈색으로 말라 있었고, 화원에서 살리기 어렵다는 말을 들었다.', 2),
  (427, 106, 'FACT', NULL, '같은 크기의 몬스테라는 15만 원 안팎이다.', 3),
  (428, 106, 'CLAIM', 'WANT', '맡긴 화분이 말라 죽었으므로 같은 크기 몬스테라 값 15만 원을 받고 싶다.', 4),
  (429, 107, 'FACT', NULL, '본인은 대가 없이 화분을 맡았다.', 0),
  (430, 107, 'FACT', NULL, '본인은 2주 동안 네 번 물을 주었고, 줄 때마다 휴대폰으로 화분 사진을 찍어 두었다.', 1),
  (431, 107, 'FACT', NULL, '맡을 때 이미 아래쪽 잎 두세 장이 노랗게 변해 있었고, 그 사진도 있다.', 2),
  (432, 107, 'FACT', NULL, '본인 집 거실은 남향이라 낮에 햇빛이 강하게 든다.', 3),
  (433, 107, 'CLAIM', 'WANT', '메모대로 물을 주었고 할 수 있는 만큼 돌봤으므로 화분 값을 물어 줄 이유는 없다고 생각한다.', 4),
  (434, 108, 'FACT', 'WHEN', '본인은 지난 토요일 새로 이사한 집에서 친구 다섯 명을 불러 집들이를 했다.', 0),
  (435, 108, 'FACT', NULL, '본인은 오전부터 크림 파스타와 찜닭을 직접 만들었다.', 1),
  (436, 108, 'FACT', NULL, '상대방은 파스타와 찜닭을 두세 입 먹고 남겼고, 나머지 시간은 과일과 맥주만 먹었다.', 2),
  (437, 108, 'FACT', 'QUOTE', '다음 날 본인이 "내가 그렇게 맛없었냐"고 묻자 상대방은 "솔직히 좀 짰어"라고 말했다.', 3),
  (438, 108, 'CLAIM', 'WANT', '초대받았으면 맛과 상관없이 성의는 보여줬어야 한다는 것을 인정받고 싶다.', 4),
  (439, 109, 'FACT', NULL, '본인은 짠 음식을 먹으면 다음 날 얼굴이 붓는 편이라 평소에도 간을 싱겁게 먹는다.', 0),
  (440, 109, 'FACT', NULL, '본인은 집들이 선물로 3만 원짜리 디퓨저를 사 갔다.', 1),
  (441, 109, 'FACT', NULL, '본인은 집들이 내내 집 인테리어를 칭찬하고 설거지를 도왔다.', 2),
  (442, 109, 'CLAIM', 'WANT', '입에 맞지 않는 음식을 억지로 먹을 필요는 없고, 성의는 다른 방식으로 충분히 보였다고 생각한다.', 3),
  (443, 110, 'FACT', 'WHEN', '본인은 부모님 결혼기념일 선물로 9만 원짜리 한우 선물세트를 주문했고, 배송 완료 문자를 받았지만 물건이 없었다.', 0),
  (444, 110, 'FACT', NULL, '택배는 옆집 문 앞에 놓였고, 상자에 본인 이름과 호수가 적혀 있었다.', 1),
  (445, 110, 'FACT', NULL, '이틀 뒤 상대방이 "주말 동안 상할 것 같아서 먹었다, 죄송하다"며 8만 원을 보냈다.', 2),
  (446, 110, 'CLAIM', 'WANT', '상자를 뜯기 전에 본인에게 알렸어야 하고, 물건을 마음대로 처리한 것에 대해 제대로 사과받고 싶다.', 3),
  (447, 110, 'EVIDENCE', NULL, '배송 완료 사진(옆집 문 앞)과 상대방의 문자가 있다.', 4),
  (448, 111, 'FACT', NULL, '본인은 금요일 밤에 문 앞의 아이스박스를 발견했고, 이름을 확인하지 않고 본인 택배인 줄 알고 열었다.', 0),
  (449, 111, 'FACT', NULL, '열어 보니 본인 것이 아니었지만 아이스팩이 이미 다 녹아 있었다.', 1),
  (450, 111, 'FACT', NULL, '본인은 옆집이 주말 내내 불이 꺼져 있어서 집에 없다고 생각했다.', 2),
  (451, 111, 'CLAIM', 'WANT', '상해서 버려질 고기를 먹고 값을 치렀으니 손해를 끼친 것은 아니라고 생각한다.', 3),
  (452, 112, 'FACT', 'WHEN', '본인은 퇴사 전 2주 동안 인수인계서 23쪽을 작성해 상대방에게 넘겼다.', 0),
  (453, 112, 'FACT', NULL, '본인이 퇴사한 뒤 석 달 동안 상대방에게서 업무 질문 카톡이 41건 왔다.', 1),
  (454, 112, 'FACT', NULL, '본인은 처음 한 달 동안은 질문마다 답했지만 새 회사 업무 시간에도 연락이 와서 답을 줄였다.', 2),
  (455, 112, 'FACT', 'QUOTE', '상대방은 "한두 번 물어보는 건데 너무하신 거 아니에요?"라고 말했다.', 3),
  (456, 112, 'CLAIM', 'WANT', '퇴사 후 연락은 회사가 공식적으로 정리해야 할 일이고, 계속 답할 의무는 없다는 것을 인정받고 싶다.', 4),
  (457, 112, 'EVIDENCE', NULL, '카톡 대화 기록과 인수인계서 파일이 있다.', 5),
  (458, 113, 'FACT', NULL, '본인은 상대방 업무를 받았지만 인수인계서에 거래처별 예외 처리가 빠져 있었다.', 0),
  (459, 113, 'FACT', NULL, '본인 질문의 대부분은 인수인계서에 없는 거래처 담당자 연락처와 과거 합의 내용이었다.', 1),
  (460, 113, 'FACT', NULL, '팀장은 본인에게 "모르면 전임자에게 물어보라"고 했다.', 2),
  (461, 113, 'CLAIM', 'WANT', '인수인계가 충분하지 않았으니 몇 번 답해주는 것은 전임자의 도리라고 생각한다.', 3),
  (462, 114, 'FACT', 'WHEN', '본인은 어제 저녁 약속 시간 문제로 상대방과 카톡으로 말다툼을 했다.', 0),
  (463, 114, 'FACT', 'WHAT', '본인은 다음 날 상대방 휴대폰에서 우리 카톡 캡처 네 장을 AI 채팅에 올리고 "누가 잘못했어?"라고 물어본 화면을 봤다.', 1),
  (464, 114, 'FACT', NULL, '캡처에는 본인의 이름과 프로필 사진, 본인이 화가 나서 보낸 말이 그대로 담겨 있었다.', 2),
  (465, 114, 'CLAIM', 'WANT', '둘 사이의 싸움을 본인 동의 없이 밖에 꺼낸 것은 신뢰를 깬 일이라는 것을 인정받고 싶다.', 3),
  (466, 115, 'FACT', NULL, '본인은 싸운 뒤 혼자 생각해 보니 본인이 잘못한 건지 헷갈려서 AI에게 물어봤다.', 0),
  (467, 115, 'FACT', NULL, '본인은 친구들에게는 캡처를 보여주지 않았다.', 1),
  (468, 115, 'FACT', 'QUOTE', 'AI는 "두 사람 모두 서운할 만한 지점이 있다"고 답했고, 본인은 그 답을 보고 먼저 사과하려고 했다.', 2),
  (469, 115, 'CLAIM', 'WANT', '사람에게 보여준 것이 아니라 객관적으로 보려고 AI에게 물어본 것이므로 신뢰를 깬 것은 아니라고 생각한다.', 3),
  (470, 116, 'FACT', 'WHEN', '본인은 저녁 8시쯤 벤치프레스 2세트를 마치고 수건을 벤치에 올려둔 채 정수기와 스트레칭 존에 다녀왔다.', 0),
  (471, 116, 'FACT', 'WHAT', '본인이 돌아왔을 때 상대방이 본인 수건을 바닥 쪽 원판 거치대 옆에 내려놓고 벤치를 쓰고 있었다.', 1),
  (472, 116, 'FACT', 'QUOTE', '상대방은 "15분 넘게 아무도 없어서 비운 줄 알았다"고 말했다.', 2),
  (473, 116, 'CLAIM', 'WANT', '수건을 올려두는 것은 사용 중이라는 표시이고, 치우기 전에 주변에 한 번은 물어봤어야 한다는 것을 인정받고 싶다.', 3),
  (474, 116, 'EVIDENCE', NULL, '헬스장 벽에 "기구 위 개인 물품으로 자리 맡기 금지, 사용 중이 아니면 양보해 주세요"라는 안내문이 붙어 있다.', 4),
  (475, 117, 'FACT', 'WHEN', '본인은 벤치 옆에서 기다리며 시계를 봤고, 수건만 있고 사람이 없는 상태가 15분 넘게 이어졌다.', 0),
  (476, 117, 'FACT', 'WHAT', '본인은 주변 두세 명에게 "이거 쓰시는 분 있어요?"라고 물었지만 아무도 대답하지 않았다.', 1),
  (477, 117, 'FACT', NULL, '본인은 수건을 바닥에 던지지 않고 개어서 원판 거치대 옆 선반에 올려두었다.', 2),
  (478, 117, 'CLAIM', 'WANT', '헬스장 규칙상 쓰지 않는 기구를 맡아두는 것이 오히려 비매너이므로 본인은 잘못하지 않았다고 생각한다.', 3),
  (479, 117, 'EVIDENCE', NULL, '상대방이 말한 그 안내문 자체가 개인 물품으로 자리를 맡지 말라는 내용이다.', 4),
  (480, 118, 'FACT', 'WHEN', '본인은 금요일 저녁 회사 동기 세 명과 고깃집에서 식사했고, 총 12만 원이 나왔다.', 0),
  (481, 118, 'FACT', NULL, '본인은 배달 앱 등급 혜택으로 받은 2만 원 할인 쿠폰을 써서 10만 원을 결제했다.', 1),
  (482, 118, 'FACT', 'QUOTE', '본인은 정산 단톡방에 "할인 전 12만 원 기준으로 3만 원씩 보내줘"라고 보냈다.', 2),
  (483, 118, 'CLAIM', 'WANT', '쿠폰은 본인이 앱을 오래 써서 받은 혜택이므로 할인된 금액은 본인 몫이라고 생각한다.', 3),
  (484, 118, 'EVIDENCE', NULL, '쿠폰 사용 내역과 영수증 사진이 있다.', 4),
  (485, 119, 'FACT', NULL, '본인과 다른 동기들은 쿠폰을 쓴다는 것을 결제할 때 처음 알았다.', 0),
  (486, 119, 'FACT', 'QUOTE', '본인은 단톡방에 "같이 먹었는데 할인은 혼자 받는 거야?"라고 답했다.', 1),
  (487, 119, 'FACT', NULL, '본인 계산으로는 10만 원을 넷이 나누면 2만 5천 원씩이다.', 2),
  (488, 119, 'CLAIM', 'WANT', '실제로 낸 돈은 10만 원이므로 그 금액을 나누는 것이 맞다고 생각한다.', 3),
  (489, 120, 'FACT', 'WHEN', '본인은 지난달 택배를 두 번 잃어버린 뒤 현관문 바깥쪽에 도어캠을 설치했다.', 0),
  (490, 120, 'FACT', NULL, '도어캠은 움직임이 감지되면 20초 영상을 녹화해 본인 휴대폰 앱에 저장한다.', 1),
  (491, 120, 'FACT', NULL, '복도가 좁아서 도어캠 화면 오른쪽에 상대방 집 현관문 절반이 함께 찍힌다.', 2),
  (492, 120, 'FACT', 'QUOTE', '상대방은 쪽지에 "우리 집 출입이 다 찍히는 것 같아 불편하니 각도를 바꿔 주세요"라고 적었다.', 3),
  (493, 120, 'CLAIM', 'WANT', '본인 집 보안을 위해 단 도어캠이므로 그대로 두고 싶다.', 4),
  (494, 121, 'FACT', NULL, '본인은 혼자 사는데, 도어캠이 생긴 뒤로 언제 나가고 들어오는지가 옆집에 기록된다는 것이 불안하다.', 0),
  (495, 121, 'FACT', NULL, '본인은 도어캠 각도를 조금만 왼쪽으로 돌리면 원고 집 앞과 택배 놓는 자리는 그대로 찍힐 것이라고 생각한다.', 1),
  (496, 121, 'FACT', NULL, '본인은 처음에 직접 말하기 어려워 쪽지를 붙였다.', 2),
  (497, 121, 'CLAIM', 'WANT', '원고 집 보안은 존중하지만, 본인 집 출입이 매번 녹화되지 않도록 각도를 조정해 줬으면 한다.', 3);

INSERT INTO argument (case_id, side, round, content, summary, instruction, created_at) VALUES
  (1, 'P', 1, '재판장님, 원고 측 변호인입니다. 이 사건의 핵심은 "3월에 피고 생일 선물로 5만 원짜리 향수를 직접 골라 줬다."라는 사실에서 출발합니다. 진술서에 적힌 대로 내 생일에는 카톡으로 1만 원 커피 기프티콘만 왔다. 원고이 바라는 것은 분명합니다. 금액보다 성의 차이가 서운하다는 걸 인정받고 싶다. 배심원 여러분께서는 이 세 가지 사실을 차례로 살펴 주시기 바랍니다.', '3월에 피고 생일 선물로 5만 원짜리 향수를 직접 골라 줬다.
내 생일에는 카톡으로 1만 원 커피 기프티콘만 왔다.
금액보다 성의 차이가 서운하다는 걸 인정받고 싶다.', NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 18 HOUR), INTERVAL 30 HOUR), INTERVAL 10 MINUTE)),
  (1, 'D', 1, '재판장님, 피고 측 변호인입니다. 이 사건의 핵심은 "선물은 주고 싶은 만큼 주는 것이지 거래가 아니다."라는 사실에서 출발합니다. 진술서에 적힌 대로 그 달에 이사를 해서 형편이 어려웠다. 피고이 바라는 것은 분명합니다. 생일 당일 0시에 제일 먼저 축하 메시지를 보냈다. 배심원 여러분께서는 이 세 가지 사실을 차례로 살펴 주시기 바랍니다.', '선물은 주고 싶은 만큼 주는 것이지 거래가 아니다.
그 달에 이사를 해서 형편이 어려웠다.
생일 당일 0시에 제일 먼저 축하 메시지를 보냈다.', NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 18 HOUR), INTERVAL 30 HOUR), INTERVAL 11 MINUTE)),
  (1, 'P', 2, '피고 측은 "선물은 주고 싶은 만큼 주는 것이지 거래가 아니다."라고 주장합니다. 그러나 그 사정이 있었다고 해서 원고의 입장이 사라지지는 않습니다. 피고 측이 말한 "그 달에 이사를 해서 형편이 어려웠다." 역시 원고의 주장인 "내 생일에는 카톡으로 1만 원 커피 기프티콘만 왔다."을 반박하지 못합니다. 오히려 금액보다 성의 차이가 서운하다는 걸 인정받고 싶다.', '피고 주장: 선물은 주고 싶은 만큼 주는 것이지 거래가 아니다.
그 사정만으로는 원고 입장을 뒤집지 못함
금액보다 성의 차이가 서운하다는 걸 인정받고 싶다.', NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 18 HOUR), INTERVAL 30 HOUR), INTERVAL 20 MINUTE)),
  (1, 'D', 2, '원고 측은 "3월에 피고 생일 선물로 5만 원짜리 향수를 직접 골라 줬다."라고 주장합니다. 그러나 그 사정이 있었다고 해서 피고의 입장이 사라지지는 않습니다. 원고 측이 말한 "내 생일에는 카톡으로 1만 원 커피 기프티콘만 왔다." 역시 피고의 주장인 "그 달에 이사를 해서 형편이 어려웠다."을 반박하지 못합니다. 오히려 생일 당일 0시에 제일 먼저 축하 메시지를 보냈다.', '원고 주장: 3월에 피고 생일 선물로 5만 원짜리 향수를 직접 골라 줬다.
그 사정만으로는 피고 입장을 뒤집지 못함
생일 당일 0시에 제일 먼저 축하 메시지를 보냈다.', NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 18 HOUR), INTERVAL 30 HOUR), INTERVAL 21 MINUTE)),
  (1, 'P', 3, '마지막으로 정리하겠습니다. 첫째, 3월에 피고 생일 선물로 5만 원짜리 향수를 직접 골라 줬다. 둘째, 내 생일에는 카톡으로 1만 원 커피 기프티콘만 왔다. 셋째, 피고 측의 주장은 사정 설명일 뿐 책임을 덜어 주지 않습니다. 배심원 여러분께서 상식에 비추어 원고의 손을 들어 주시기를 요청드립니다.', '3월에 피고 생일 선물로 5만 원짜리 향수를 직접 골라 줬다.
내 생일에는 카톡으로 1만 원 커피 기프티콘만 왔다.
원고 승소 요청', NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 18 HOUR), INTERVAL 30 HOUR), INTERVAL 30 MINUTE)),
  (1, 'D', 3, '마지막으로 정리하겠습니다. 첫째, 선물은 주고 싶은 만큼 주는 것이지 거래가 아니다. 둘째, 그 달에 이사를 해서 형편이 어려웠다. 셋째, 원고 측의 주장은 사정 설명일 뿐 책임을 덜어 주지 않습니다. 배심원 여러분께서 상식에 비추어 피고의 손을 들어 주시기를 요청드립니다.', '선물은 주고 싶은 만큼 주는 것이지 거래가 아니다.
그 달에 이사를 해서 형편이 어려웠다.
피고 승소 요청', NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 18 HOUR), INTERVAL 30 HOUR), INTERVAL 31 MINUTE)),
  (2, 'P', 1, '재판장님, 원고 측 변호인입니다. 이 사건의 핵심은 "회식에서 탕수육이 나오자마자 피고가 소스를 전부 부었다."라는 사실에서 출발합니다. 진술서에 적힌 대로 나는 찍먹파라 거의 먹지 못했다. 원고이 바라는 것은 분명합니다. 공용 음식은 먼저 물어보는 게 기본 예절이다. 배심원 여러분께서는 이 세 가지 사실을 차례로 살펴 주시기 바랍니다.', '회식에서 탕수육이 나오자마자 피고가 소스를 전부 부었다.
나는 찍먹파라 거의 먹지 못했다.
공용 음식은 먼저 물어보는 게 기본 예절이다.', NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 42 HOUR), INTERVAL 30 HOUR), INTERVAL 10 MINUTE)),
  (2, 'D', 1, '재판장님, 피고 측 변호인입니다. 이 사건의 핵심은 "8명이 있었고 대부분 부먹을 원하는 분위기였다."라는 사실에서 출발합니다. 진술서에 적힌 대로 소스가 식으면 맛이 없어 빨리 부은 것이다. 피고이 바라는 것은 분명합니다. 나중에 원고 몫으로 군만두를 따로 시켜 줬다. 배심원 여러분께서는 이 세 가지 사실을 차례로 살펴 주시기 바랍니다.', '8명이 있었고 대부분 부먹을 원하는 분위기였다.
소스가 식으면 맛이 없어 빨리 부은 것이다.
나중에 원고 몫으로 군만두를 따로 시켜 줬다.', NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 42 HOUR), INTERVAL 30 HOUR), INTERVAL 11 MINUTE)),
  (2, 'P', 2, '피고 측은 "8명이 있었고 대부분 부먹을 원하는 분위기였다."라고 주장합니다. 그러나 그 사정이 있었다고 해서 원고의 입장이 사라지지는 않습니다. 피고 측이 말한 "소스가 식으면 맛이 없어 빨리 부은 것이다." 역시 원고의 주장인 "나는 찍먹파라 거의 먹지 못했다."을 반박하지 못합니다. 오히려 공용 음식은 먼저 물어보는 게 기본 예절이다.', '피고 주장: 8명이 있었고 대부분 부먹을 원하는 분위기였다.
그 사정만으로는 원고 입장을 뒤집지 못함
공용 음식은 먼저 물어보는 게 기본 예절이다.', NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 42 HOUR), INTERVAL 30 HOUR), INTERVAL 20 MINUTE)),
  (2, 'D', 2, '원고 측은 "회식에서 탕수육이 나오자마자 피고가 소스를 전부 부었다."라고 주장합니다. 그러나 그 사정이 있었다고 해서 피고의 입장이 사라지지는 않습니다. 원고 측이 말한 "나는 찍먹파라 거의 먹지 못했다." 역시 피고의 주장인 "소스가 식으면 맛이 없어 빨리 부은 것이다."을 반박하지 못합니다. 오히려 나중에 원고 몫으로 군만두를 따로 시켜 줬다.', '원고 주장: 회식에서 탕수육이 나오자마자 피고가 소스를 전부 부었다.
그 사정만으로는 피고 입장을 뒤집지 못함
나중에 원고 몫으로 군만두를 따로 시켜 줬다.', NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 42 HOUR), INTERVAL 30 HOUR), INTERVAL 21 MINUTE)),
  (2, 'P', 3, '마지막으로 정리하겠습니다. 첫째, 회식에서 탕수육이 나오자마자 피고가 소스를 전부 부었다. 둘째, 나는 찍먹파라 거의 먹지 못했다. 셋째, 피고 측의 주장은 사정 설명일 뿐 책임을 덜어 주지 않습니다. 배심원 여러분께서 상식에 비추어 원고의 손을 들어 주시기를 요청드립니다.', '회식에서 탕수육이 나오자마자 피고가 소스를 전부 부었다.
나는 찍먹파라 거의 먹지 못했다.
원고 승소 요청', NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 42 HOUR), INTERVAL 30 HOUR), INTERVAL 30 MINUTE)),
  (2, 'D', 3, '마지막으로 정리하겠습니다. 첫째, 8명이 있었고 대부분 부먹을 원하는 분위기였다. 둘째, 소스가 식으면 맛이 없어 빨리 부은 것이다. 셋째, 원고 측의 주장은 사정 설명일 뿐 책임을 덜어 주지 않습니다. 배심원 여러분께서 상식에 비추어 피고의 손을 들어 주시기를 요청드립니다.', '8명이 있었고 대부분 부먹을 원하는 분위기였다.
소스가 식으면 맛이 없어 빨리 부은 것이다.
피고 승소 요청', NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 42 HOUR), INTERVAL 30 HOUR), INTERVAL 31 MINUTE)),
  (3, 'P', 1, '재판장님, 원고 측 변호인입니다. 이 사건의 핵심은 "오후 5시 50분에 다음 날 9시까지 보고서를 고치라는 메신저를 받았다."라는 사실에서 출발합니다. 진술서에 적힌 대로 그 주에만 세 번째였다. 원고이 바라는 것은 분명합니다. 급한 일이면 오후에 미리 알려 주었어야 한다. 배심원 여러분께서는 이 세 가지 사실을 차례로 살펴 주시기 바랍니다.', '오후 5시 50분에 다음 날 9시까지 보고서를 고치라는 메신저를 받았다.
그 주에만 세 번째였다.
급한 일이면 오후에 미리 알려 주었어야 한다.', NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 42 HOUR), INTERVAL 30 HOUR), INTERVAL 10 MINUTE)),
  (3, 'D', 1, '재판장님, 피고 측 변호인입니다. 이 사건의 핵심은 "임원 보고 일정이 그날 오후 5시 30분에 갑자기 앞당겨졌다."라는 사실에서 출발합니다. 진술서에 적힌 대로 수정 범위는 표 두 개였다. 피고이 바라는 것은 분명합니다. 다음 날 오전 늦게 출근해도 된다고 말했다. 배심원 여러분께서는 이 세 가지 사실을 차례로 살펴 주시기 바랍니다.', '임원 보고 일정이 그날 오후 5시 30분에 갑자기 앞당겨졌다.
수정 범위는 표 두 개였다.
다음 날 오전 늦게 출근해도 된다고 말했다.', NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 42 HOUR), INTERVAL 30 HOUR), INTERVAL 11 MINUTE)),
  (3, 'P', 2, '피고 측은 "임원 보고 일정이 그날 오후 5시 30분에 갑자기 앞당겨졌다."라고 주장합니다. 그러나 그 사정이 있었다고 해서 원고의 입장이 사라지지는 않습니다. 피고 측이 말한 "수정 범위는 표 두 개였다." 역시 원고의 주장인 "그 주에만 세 번째였다."을 반박하지 못합니다. 오히려 급한 일이면 오후에 미리 알려 주었어야 한다.', '피고 주장: 임원 보고 일정이 그날 오후 5시 30분에 갑자기 앞당겨졌다.
그 사정만으로는 원고 입장을 뒤집지 못함
급한 일이면 오후에 미리 알려 주었어야 한다.', NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 42 HOUR), INTERVAL 30 HOUR), INTERVAL 20 MINUTE)),
  (3, 'D', 2, '원고 측은 "오후 5시 50분에 다음 날 9시까지 보고서를 고치라는 메신저를 받았다."라고 주장합니다. 그러나 그 사정이 있었다고 해서 피고의 입장이 사라지지는 않습니다. 원고 측이 말한 "그 주에만 세 번째였다." 역시 피고의 주장인 "수정 범위는 표 두 개였다."을 반박하지 못합니다. 오히려 다음 날 오전 늦게 출근해도 된다고 말했다.', '원고 주장: 오후 5시 50분에 다음 날 9시까지 보고서를 고치라는 메신저를 받았다.
그 사정만으로는 피고 입장을 뒤집지 못함
다음 날 오전 늦게 출근해도 된다고 말했다.', NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 42 HOUR), INTERVAL 30 HOUR), INTERVAL 21 MINUTE)),
  (3, 'P', 3, '마지막으로 정리하겠습니다. 첫째, 오후 5시 50분에 다음 날 9시까지 보고서를 고치라는 메신저를 받았다. 둘째, 그 주에만 세 번째였다. 셋째, 피고 측의 주장은 사정 설명일 뿐 책임을 덜어 주지 않습니다. 배심원 여러분께서 상식에 비추어 원고의 손을 들어 주시기를 요청드립니다.', '오후 5시 50분에 다음 날 9시까지 보고서를 고치라는 메신저를 받았다.
그 주에만 세 번째였다.
원고 승소 요청', NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 42 HOUR), INTERVAL 30 HOUR), INTERVAL 30 MINUTE)),
  (3, 'D', 3, '마지막으로 정리하겠습니다. 첫째, 임원 보고 일정이 그날 오후 5시 30분에 갑자기 앞당겨졌다. 둘째, 수정 범위는 표 두 개였다. 셋째, 원고 측의 주장은 사정 설명일 뿐 책임을 덜어 주지 않습니다. 배심원 여러분께서 상식에 비추어 피고의 손을 들어 주시기를 요청드립니다.', '임원 보고 일정이 그날 오후 5시 30분에 갑자기 앞당겨졌다.
수정 범위는 표 두 개였다.
피고 승소 요청', NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 42 HOUR), INTERVAL 30 HOUR), INTERVAL 31 MINUTE)),
  (4, 'P', 1, '재판장님, 원고 측 변호인입니다. 이 사건의 핵심은 "총 24만 원 중 술값이 9만 원이었다."라는 사실에서 출발합니다. 진술서에 적힌 대로 나는 운전 때문에 음료수만 마셨다. 원고이 바라는 것은 분명합니다. 술값은 마신 사람끼리 나누는 게 공정하다. 배심원 여러분께서는 이 세 가지 사실을 차례로 살펴 주시기 바랍니다.', '총 24만 원 중 술값이 9만 원이었다.
나는 운전 때문에 음료수만 마셨다.
술값은 마신 사람끼리 나누는 게 공정하다.', NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 66 HOUR), INTERVAL 30 HOUR), INTERVAL 10 MINUTE)),
  (4, 'D', 1, '재판장님, 피고 측 변호인입니다. 이 사건의 핵심은 "처음부터 1/N로 하자고 정하고 모였다."라는 사실에서 출발합니다. 진술서에 적힌 대로 원고도 안주는 똑같이 먹었다. 피고이 바라는 것은 분명합니다. 계산이 끝난 뒤에 말을 꺼냈다. 배심원 여러분께서는 이 세 가지 사실을 차례로 살펴 주시기 바랍니다.', '처음부터 1/N로 하자고 정하고 모였다.
원고도 안주는 똑같이 먹었다.
계산이 끝난 뒤에 말을 꺼냈다.', NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 66 HOUR), INTERVAL 30 HOUR), INTERVAL 11 MINUTE)),
  (4, 'P', 2, '피고 측은 "처음부터 1/N로 하자고 정하고 모였다."라고 주장합니다. 그러나 그 사정이 있었다고 해서 원고의 입장이 사라지지는 않습니다. 피고 측이 말한 "원고도 안주는 똑같이 먹었다." 역시 원고의 주장인 "나는 운전 때문에 음료수만 마셨다."을 반박하지 못합니다. 오히려 술값은 마신 사람끼리 나누는 게 공정하다.', '피고 주장: 처음부터 1/N로 하자고 정하고 모였다.
그 사정만으로는 원고 입장을 뒤집지 못함
술값은 마신 사람끼리 나누는 게 공정하다.', NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 66 HOUR), INTERVAL 30 HOUR), INTERVAL 20 MINUTE)),
  (4, 'D', 2, '원고 측은 "총 24만 원 중 술값이 9만 원이었다."라고 주장합니다. 그러나 그 사정이 있었다고 해서 피고의 입장이 사라지지는 않습니다. 원고 측이 말한 "나는 운전 때문에 음료수만 마셨다." 역시 피고의 주장인 "원고도 안주는 똑같이 먹었다."을 반박하지 못합니다. 오히려 계산이 끝난 뒤에 말을 꺼냈다.', '원고 주장: 총 24만 원 중 술값이 9만 원이었다.
그 사정만으로는 피고 입장을 뒤집지 못함
계산이 끝난 뒤에 말을 꺼냈다.', NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 66 HOUR), INTERVAL 30 HOUR), INTERVAL 21 MINUTE)),
  (4, 'P', 3, '마지막으로 정리하겠습니다. 첫째, 총 24만 원 중 술값이 9만 원이었다. 둘째, 나는 운전 때문에 음료수만 마셨다. 셋째, 피고 측의 주장은 사정 설명일 뿐 책임을 덜어 주지 않습니다. 배심원 여러분께서 상식에 비추어 원고의 손을 들어 주시기를 요청드립니다.', '총 24만 원 중 술값이 9만 원이었다.
나는 운전 때문에 음료수만 마셨다.
원고 승소 요청', NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 66 HOUR), INTERVAL 30 HOUR), INTERVAL 30 MINUTE)),
  (4, 'D', 3, '마지막으로 정리하겠습니다. 첫째, 처음부터 1/N로 하자고 정하고 모였다. 둘째, 원고도 안주는 똑같이 먹었다. 셋째, 원고 측의 주장은 사정 설명일 뿐 책임을 덜어 주지 않습니다. 배심원 여러분께서 상식에 비추어 피고의 손을 들어 주시기를 요청드립니다.', '처음부터 1/N로 하자고 정하고 모였다.
원고도 안주는 똑같이 먹었다.
피고 승소 요청', NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 66 HOUR), INTERVAL 30 HOUR), INTERVAL 31 MINUTE)),
  (5, 'P', 1, '재판장님, 원고 측 변호인입니다. 이 사건의 핵심은 "일주일에 4~5번 밤 10시 반쯤 탈수 소리가 울린다."라는 사실에서 출발합니다. 진술서에 적힌 대로 아이가 그 소리에 자주 깬다. 원고이 바라는 것은 분명합니다. 관리규약에 밤 10시 이후 소음 자제가 있다. 배심원 여러분께서는 이 세 가지 사실을 차례로 살펴 주시기 바랍니다.', '일주일에 4~5번 밤 10시 반쯤 탈수 소리가 울린다.
아이가 그 소리에 자주 깬다.
관리규약에 밤 10시 이후 소음 자제가 있다.', NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 66 HOUR), INTERVAL 30 HOUR), INTERVAL 10 MINUTE)),
  (5, 'D', 1, '재판장님, 피고 측 변호인입니다. 이 사건의 핵심은 "맞벌이라 퇴근 후에만 빨래를 할 수 있다."라는 사실에서 출발합니다. 진술서에 적힌 대로 방진 패드를 이미 깔았다. 피고이 바라는 것은 분명합니다. 탈수는 10분 정도로 짧다. 배심원 여러분께서는 이 세 가지 사실을 차례로 살펴 주시기 바랍니다.', '맞벌이라 퇴근 후에만 빨래를 할 수 있다.
방진 패드를 이미 깔았다.
탈수는 10분 정도로 짧다.', NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 66 HOUR), INTERVAL 30 HOUR), INTERVAL 11 MINUTE)),
  (5, 'P', 2, '피고 측은 "맞벌이라 퇴근 후에만 빨래를 할 수 있다."라고 주장합니다. 그러나 그 사정이 있었다고 해서 원고의 입장이 사라지지는 않습니다. 피고 측이 말한 "방진 패드를 이미 깔았다." 역시 원고의 주장인 "아이가 그 소리에 자주 깬다."을 반박하지 못합니다. 오히려 관리규약에 밤 10시 이후 소음 자제가 있다.', '피고 주장: 맞벌이라 퇴근 후에만 빨래를 할 수 있다.
그 사정만으로는 원고 입장을 뒤집지 못함
관리규약에 밤 10시 이후 소음 자제가 있다.', NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 66 HOUR), INTERVAL 30 HOUR), INTERVAL 20 MINUTE)),
  (5, 'D', 2, '원고 측은 "일주일에 4~5번 밤 10시 반쯤 탈수 소리가 울린다."라고 주장합니다. 그러나 그 사정이 있었다고 해서 피고의 입장이 사라지지는 않습니다. 원고 측이 말한 "아이가 그 소리에 자주 깬다." 역시 피고의 주장인 "방진 패드를 이미 깔았다."을 반박하지 못합니다. 오히려 탈수는 10분 정도로 짧다.', '원고 주장: 일주일에 4~5번 밤 10시 반쯤 탈수 소리가 울린다.
그 사정만으로는 피고 입장을 뒤집지 못함
탈수는 10분 정도로 짧다.', NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 66 HOUR), INTERVAL 30 HOUR), INTERVAL 21 MINUTE)),
  (5, 'P', 3, '마지막으로 정리하겠습니다. 첫째, 일주일에 4~5번 밤 10시 반쯤 탈수 소리가 울린다. 둘째, 아이가 그 소리에 자주 깬다. 셋째, 피고 측의 주장은 사정 설명일 뿐 책임을 덜어 주지 않습니다. 배심원 여러분께서 상식에 비추어 원고의 손을 들어 주시기를 요청드립니다.', '일주일에 4~5번 밤 10시 반쯤 탈수 소리가 울린다.
아이가 그 소리에 자주 깬다.
원고 승소 요청', NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 66 HOUR), INTERVAL 30 HOUR), INTERVAL 30 MINUTE)),
  (5, 'D', 3, '마지막으로 정리하겠습니다. 첫째, 맞벌이라 퇴근 후에만 빨래를 할 수 있다. 둘째, 방진 패드를 이미 깔았다. 셋째, 원고 측의 주장은 사정 설명일 뿐 책임을 덜어 주지 않습니다. 배심원 여러분께서 상식에 비추어 피고의 손을 들어 주시기를 요청드립니다.', '맞벌이라 퇴근 후에만 빨래를 할 수 있다.
방진 패드를 이미 깔았다.
피고 승소 요청', NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 66 HOUR), INTERVAL 30 HOUR), INTERVAL 31 MINUTE)),
  (6, 'P', 1, '재판장님, 원고 측 변호인입니다. 이 사건의 핵심은 "토요일 저녁 약속을 묻는 카톡을 금요일에 보냈다."라는 사실에서 출발합니다. 진술서에 적힌 대로 읽음 표시는 떴는데 일요일까지 답이 없었다. 원고이 바라는 것은 분명합니다. 바쁘면 바쁘다고 한마디는 할 수 있었다. 배심원 여러분께서는 이 세 가지 사실을 차례로 살펴 주시기 바랍니다.', '토요일 저녁 약속을 묻는 카톡을 금요일에 보냈다.
읽음 표시는 떴는데 일요일까지 답이 없었다.
바쁘면 바쁘다고 한마디는 할 수 있었다.', NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 90 HOUR), INTERVAL 30 HOUR), INTERVAL 10 MINUTE)),
  (6, 'D', 1, '재판장님, 피고 측 변호인입니다. 이 사건의 핵심은 "금요일부터 회사 워크숍이라 정신이 없었다."라는 사실에서 출발합니다. 진술서에 적힌 대로 워크숍 간다고 미리 말해 두었다. 피고이 바라는 것은 분명합니다. 돌아와서 바로 전화했다. 배심원 여러분께서는 이 세 가지 사실을 차례로 살펴 주시기 바랍니다.', '금요일부터 회사 워크숍이라 정신이 없었다.
워크숍 간다고 미리 말해 두었다.
돌아와서 바로 전화했다.', NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 90 HOUR), INTERVAL 30 HOUR), INTERVAL 11 MINUTE)),
  (6, 'P', 2, '피고 측은 "금요일부터 회사 워크숍이라 정신이 없었다."라고 주장합니다. 그러나 그 사정이 있었다고 해서 원고의 입장이 사라지지는 않습니다. 피고 측이 말한 "워크숍 간다고 미리 말해 두었다." 역시 원고의 주장인 "읽음 표시는 떴는데 일요일까지 답이 없었다."을 반박하지 못합니다. 오히려 바쁘면 바쁘다고 한마디는 할 수 있었다.', '피고 주장: 금요일부터 회사 워크숍이라 정신이 없었다.
그 사정만으로는 원고 입장을 뒤집지 못함
바쁘면 바쁘다고 한마디는 할 수 있었다.', NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 90 HOUR), INTERVAL 30 HOUR), INTERVAL 20 MINUTE)),
  (6, 'D', 2, '원고 측은 "토요일 저녁 약속을 묻는 카톡을 금요일에 보냈다."라고 주장합니다. 그러나 그 사정이 있었다고 해서 피고의 입장이 사라지지는 않습니다. 원고 측이 말한 "읽음 표시는 떴는데 일요일까지 답이 없었다." 역시 피고의 주장인 "워크숍 간다고 미리 말해 두었다."을 반박하지 못합니다. 오히려 돌아와서 바로 전화했다.', '원고 주장: 토요일 저녁 약속을 묻는 카톡을 금요일에 보냈다.
그 사정만으로는 피고 입장을 뒤집지 못함
돌아와서 바로 전화했다.', NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 90 HOUR), INTERVAL 30 HOUR), INTERVAL 21 MINUTE)),
  (6, 'P', 3, '마지막으로 정리하겠습니다. 첫째, 토요일 저녁 약속을 묻는 카톡을 금요일에 보냈다. 둘째, 읽음 표시는 떴는데 일요일까지 답이 없었다. 셋째, 피고 측의 주장은 사정 설명일 뿐 책임을 덜어 주지 않습니다. 배심원 여러분께서 상식에 비추어 원고의 손을 들어 주시기를 요청드립니다.', '토요일 저녁 약속을 묻는 카톡을 금요일에 보냈다.
읽음 표시는 떴는데 일요일까지 답이 없었다.
원고 승소 요청', NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 90 HOUR), INTERVAL 30 HOUR), INTERVAL 30 MINUTE)),
  (6, 'D', 3, '마지막으로 정리하겠습니다. 첫째, 금요일부터 회사 워크숍이라 정신이 없었다. 둘째, 워크숍 간다고 미리 말해 두었다. 셋째, 원고 측의 주장은 사정 설명일 뿐 책임을 덜어 주지 않습니다. 배심원 여러분께서 상식에 비추어 피고의 손을 들어 주시기를 요청드립니다.', '금요일부터 회사 워크숍이라 정신이 없었다.
워크숍 간다고 미리 말해 두었다.
피고 승소 요청', NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 90 HOUR), INTERVAL 30 HOUR), INTERVAL 31 MINUTE)),
  (7, 'P', 1, '재판장님, 원고 측 변호인입니다. 이 사건의 핵심은 "편의점에서 산 푸딩 두 개를 냉장고에 넣어 뒀다."라는 사실에서 출발합니다. 진술서에 적힌 대로 하루 만에 둘 다 사라졌다. 원고이 바라는 것은 분명합니다. 공용 물건이 아니란 건 누가 봐도 알 수 있다. 배심원 여러분께서는 이 세 가지 사실을 차례로 살펴 주시기 바랍니다.', '편의점에서 산 푸딩 두 개를 냉장고에 넣어 뒀다.
하루 만에 둘 다 사라졌다.
공용 물건이 아니란 건 누가 봐도 알 수 있다.', NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 90 HOUR), INTERVAL 30 HOUR), INTERVAL 10 MINUTE)),
  (7, 'D', 1, '재판장님, 피고 측 변호인입니다. 이 사건의 핵심은 "이름표를 붙이기로 한 규칙이 있었다."라는 사실에서 출발합니다. 진술서에 적힌 대로 전에 원고도 내 음료를 마신 적이 있다. 피고이 바라는 것은 분명합니다. 사과하고 바로 같은 푸딩을 사 왔다. 배심원 여러분께서는 이 세 가지 사실을 차례로 살펴 주시기 바랍니다.', '이름표를 붙이기로 한 규칙이 있었다.
전에 원고도 내 음료를 마신 적이 있다.
사과하고 바로 같은 푸딩을 사 왔다.', NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 90 HOUR), INTERVAL 30 HOUR), INTERVAL 11 MINUTE)),
  (7, 'P', 2, '피고 측은 "이름표를 붙이기로 한 규칙이 있었다."라고 주장합니다. 그러나 그 사정이 있었다고 해서 원고의 입장이 사라지지는 않습니다. 피고 측이 말한 "전에 원고도 내 음료를 마신 적이 있다." 역시 원고의 주장인 "하루 만에 둘 다 사라졌다."을 반박하지 못합니다. 오히려 공용 물건이 아니란 건 누가 봐도 알 수 있다.', '피고 주장: 이름표를 붙이기로 한 규칙이 있었다.
그 사정만으로는 원고 입장을 뒤집지 못함
공용 물건이 아니란 건 누가 봐도 알 수 있다.', NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 90 HOUR), INTERVAL 30 HOUR), INTERVAL 20 MINUTE)),
  (7, 'D', 2, '원고 측은 "편의점에서 산 푸딩 두 개를 냉장고에 넣어 뒀다."라고 주장합니다. 그러나 그 사정이 있었다고 해서 피고의 입장이 사라지지는 않습니다. 원고 측이 말한 "하루 만에 둘 다 사라졌다." 역시 피고의 주장인 "전에 원고도 내 음료를 마신 적이 있다."을 반박하지 못합니다. 오히려 사과하고 바로 같은 푸딩을 사 왔다.', '원고 주장: 편의점에서 산 푸딩 두 개를 냉장고에 넣어 뒀다.
그 사정만으로는 피고 입장을 뒤집지 못함
사과하고 바로 같은 푸딩을 사 왔다.', NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 90 HOUR), INTERVAL 30 HOUR), INTERVAL 21 MINUTE)),
  (7, 'P', 3, '마지막으로 정리하겠습니다. 첫째, 편의점에서 산 푸딩 두 개를 냉장고에 넣어 뒀다. 둘째, 하루 만에 둘 다 사라졌다. 셋째, 피고 측의 주장은 사정 설명일 뿐 책임을 덜어 주지 않습니다. 배심원 여러분께서 상식에 비추어 원고의 손을 들어 주시기를 요청드립니다.', '편의점에서 산 푸딩 두 개를 냉장고에 넣어 뒀다.
하루 만에 둘 다 사라졌다.
원고 승소 요청', NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 90 HOUR), INTERVAL 30 HOUR), INTERVAL 30 MINUTE)),
  (7, 'D', 3, '마지막으로 정리하겠습니다. 첫째, 이름표를 붙이기로 한 규칙이 있었다. 둘째, 전에 원고도 내 음료를 마신 적이 있다. 셋째, 원고 측의 주장은 사정 설명일 뿐 책임을 덜어 주지 않습니다. 배심원 여러분께서 상식에 비추어 피고의 손을 들어 주시기를 요청드립니다.', '이름표를 붙이기로 한 규칙이 있었다.
전에 원고도 내 음료를 마신 적이 있다.
피고 승소 요청', NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 90 HOUR), INTERVAL 30 HOUR), INTERVAL 31 MINUTE)),
  (8, 'P', 1, '재판장님, 원고 측 변호인입니다. 이 사건의 핵심은 "매달 부모님께 60만 원을 드리고 있다."라는 사실에서 출발합니다. 진술서에 적힌 대로 지금까지 내가 40만 원, 동생이 20만 원을 냈다. 원고이 바라는 것은 분명합니다. 이제 동생도 취업했으니 반반이 맞다. 배심원 여러분께서는 이 세 가지 사실을 차례로 살펴 주시기 바랍니다.', '매달 부모님께 60만 원을 드리고 있다.
지금까지 내가 40만 원, 동생이 20만 원을 냈다.
이제 동생도 취업했으니 반반이 맞다.', NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 114 HOUR), INTERVAL 30 HOUR), INTERVAL 10 MINUTE)),
  (8, 'D', 1, '재판장님, 피고 측 변호인입니다. 이 사건의 핵심은 "내 월급은 형의 절반 수준이다."라는 사실에서 출발합니다. 진술서에 적힌 대로 부모님 병원 동행은 주로 내가 한다. 피고이 바라는 것은 분명합니다. 금액보다 사정에 맞추는 게 가족이다. 배심원 여러분께서는 이 세 가지 사실을 차례로 살펴 주시기 바랍니다.', '내 월급은 형의 절반 수준이다.
부모님 병원 동행은 주로 내가 한다.
금액보다 사정에 맞추는 게 가족이다.', NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 114 HOUR), INTERVAL 30 HOUR), INTERVAL 11 MINUTE)),
  (8, 'P', 2, '피고 측은 "내 월급은 형의 절반 수준이다."라고 주장합니다. 그러나 그 사정이 있었다고 해서 원고의 입장이 사라지지는 않습니다. 피고 측이 말한 "부모님 병원 동행은 주로 내가 한다." 역시 원고의 주장인 "지금까지 내가 40만 원, 동생이 20만 원을 냈다."을 반박하지 못합니다. 오히려 이제 동생도 취업했으니 반반이 맞다.', '피고 주장: 내 월급은 형의 절반 수준이다.
그 사정만으로는 원고 입장을 뒤집지 못함
이제 동생도 취업했으니 반반이 맞다.', NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 114 HOUR), INTERVAL 30 HOUR), INTERVAL 20 MINUTE)),
  (8, 'D', 2, '원고 측은 "매달 부모님께 60만 원을 드리고 있다."라고 주장합니다. 그러나 그 사정이 있었다고 해서 피고의 입장이 사라지지는 않습니다. 원고 측이 말한 "지금까지 내가 40만 원, 동생이 20만 원을 냈다." 역시 피고의 주장인 "부모님 병원 동행은 주로 내가 한다."을 반박하지 못합니다. 오히려 금액보다 사정에 맞추는 게 가족이다.', '원고 주장: 매달 부모님께 60만 원을 드리고 있다.
그 사정만으로는 피고 입장을 뒤집지 못함
금액보다 사정에 맞추는 게 가족이다.', NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 114 HOUR), INTERVAL 30 HOUR), INTERVAL 21 MINUTE)),
  (8, 'P', 3, '마지막으로 정리하겠습니다. 첫째, 매달 부모님께 60만 원을 드리고 있다. 둘째, 지금까지 내가 40만 원, 동생이 20만 원을 냈다. 셋째, 피고 측의 주장은 사정 설명일 뿐 책임을 덜어 주지 않습니다. 배심원 여러분께서 상식에 비추어 원고의 손을 들어 주시기를 요청드립니다.', '매달 부모님께 60만 원을 드리고 있다.
지금까지 내가 40만 원, 동생이 20만 원을 냈다.
원고 승소 요청', NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 114 HOUR), INTERVAL 30 HOUR), INTERVAL 30 MINUTE)),
  (8, 'D', 3, '마지막으로 정리하겠습니다. 첫째, 내 월급은 형의 절반 수준이다. 둘째, 부모님 병원 동행은 주로 내가 한다. 셋째, 원고 측의 주장은 사정 설명일 뿐 책임을 덜어 주지 않습니다. 배심원 여러분께서 상식에 비추어 피고의 손을 들어 주시기를 요청드립니다.', '내 월급은 형의 절반 수준이다.
부모님 병원 동행은 주로 내가 한다.
피고 승소 요청', NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 114 HOUR), INTERVAL 30 HOUR), INTERVAL 31 MINUTE)),
  (9, 'P', 1, '재판장님, 원고 측 변호인입니다. 이 사건의 핵심은 "비 오는 날 퇴근하는 피고에게 장우산을 빌려줬다."라는 사실에서 출발합니다. 진술서에 적힌 대로 두 번 말했는데 "내일 줄게"라고만 했다. 원고이 바라는 것은 분명합니다. 그 사이 비가 와서 편의점 우산을 샀다. 배심원 여러분께서는 이 세 가지 사실을 차례로 살펴 주시기 바랍니다.', '비 오는 날 퇴근하는 피고에게 장우산을 빌려줬다.
두 번 말했는데 "내일 줄게"라고만 했다.
그 사이 비가 와서 편의점 우산을 샀다.', NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 114 HOUR), INTERVAL 30 HOUR), INTERVAL 10 MINUTE)),
  (9, 'D', 1, '재판장님, 피고 측 변호인입니다. 이 사건의 핵심은 "집에 두고 계속 깜빡했다."라는 사실에서 출발합니다. 진술서에 적힌 대로 고의는 전혀 없다. 피고이 바라는 것은 분명합니다. 편의점 우산값은 줄 수 있다. 배심원 여러분께서는 이 세 가지 사실을 차례로 살펴 주시기 바랍니다.', '집에 두고 계속 깜빡했다.
고의는 전혀 없다.
편의점 우산값은 줄 수 있다.', NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 114 HOUR), INTERVAL 30 HOUR), INTERVAL 11 MINUTE)),
  (9, 'P', 2, '피고 측은 "집에 두고 계속 깜빡했다."라고 주장합니다. 그러나 그 사정이 있었다고 해서 원고의 입장이 사라지지는 않습니다. 피고 측이 말한 "고의는 전혀 없다." 역시 원고의 주장인 "두 번 말했는데 "내일 줄게"라고만 했다."을 반박하지 못합니다. 오히려 그 사이 비가 와서 편의점 우산을 샀다.', '피고 주장: 집에 두고 계속 깜빡했다.
그 사정만으로는 원고 입장을 뒤집지 못함
그 사이 비가 와서 편의점 우산을 샀다.', NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 114 HOUR), INTERVAL 30 HOUR), INTERVAL 20 MINUTE)),
  (9, 'D', 2, '원고 측은 "비 오는 날 퇴근하는 피고에게 장우산을 빌려줬다."라고 주장합니다. 그러나 그 사정이 있었다고 해서 피고의 입장이 사라지지는 않습니다. 원고 측이 말한 "두 번 말했는데 "내일 줄게"라고만 했다." 역시 피고의 주장인 "고의는 전혀 없다."을 반박하지 못합니다. 오히려 편의점 우산값은 줄 수 있다.', '원고 주장: 비 오는 날 퇴근하는 피고에게 장우산을 빌려줬다.
그 사정만으로는 피고 입장을 뒤집지 못함
편의점 우산값은 줄 수 있다.', NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 114 HOUR), INTERVAL 30 HOUR), INTERVAL 21 MINUTE)),
  (9, 'P', 3, '마지막으로 정리하겠습니다. 첫째, 비 오는 날 퇴근하는 피고에게 장우산을 빌려줬다. 둘째, 두 번 말했는데 "내일 줄게"라고만 했다. 셋째, 피고 측의 주장은 사정 설명일 뿐 책임을 덜어 주지 않습니다. 배심원 여러분께서 상식에 비추어 원고의 손을 들어 주시기를 요청드립니다.', '비 오는 날 퇴근하는 피고에게 장우산을 빌려줬다.
두 번 말했는데 "내일 줄게"라고만 했다.
원고 승소 요청', NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 114 HOUR), INTERVAL 30 HOUR), INTERVAL 30 MINUTE)),
  (9, 'D', 3, '마지막으로 정리하겠습니다. 첫째, 집에 두고 계속 깜빡했다. 둘째, 고의는 전혀 없다. 셋째, 원고 측의 주장은 사정 설명일 뿐 책임을 덜어 주지 않습니다. 배심원 여러분께서 상식에 비추어 피고의 손을 들어 주시기를 요청드립니다.', '집에 두고 계속 깜빡했다.
고의는 전혀 없다.
피고 승소 요청', NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 114 HOUR), INTERVAL 30 HOUR), INTERVAL 31 MINUTE)),
  (10, 'P', 1, '재판장님, 원고 측 변호인입니다. 이 사건의 핵심은 "오후에 사무실이 30도 가까이 올라간다."라는 사실에서 출발합니다. 진술서에 적힌 대로 18도로 낮추면 피고가 바로 27도로 올린다. 원고이 바라는 것은 분명합니다. 더위 때문에 업무 집중이 안 된다. 배심원 여러분께서는 이 세 가지 사실을 차례로 살펴 주시기 바랍니다.', '오후에 사무실이 30도 가까이 올라간다.
18도로 낮추면 피고가 바로 27도로 올린다.
더위 때문에 업무 집중이 안 된다.', NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 138 HOUR), INTERVAL 30 HOUR), INTERVAL 10 MINUTE)),
  (10, 'D', 1, '재판장님, 피고 측 변호인입니다. 이 사건의 핵심은 "에어컨 바로 아래 자리라 너무 춥다."라는 사실에서 출발합니다. 진술서에 적힌 대로 카디건을 입어도 손이 시리다. 피고이 바라는 것은 분명합니다. 적정 실내 온도는 26도 안팎이라고 들었다. 배심원 여러분께서는 이 세 가지 사실을 차례로 살펴 주시기 바랍니다.', '에어컨 바로 아래 자리라 너무 춥다.
카디건을 입어도 손이 시리다.
적정 실내 온도는 26도 안팎이라고 들었다.', NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 138 HOUR), INTERVAL 30 HOUR), INTERVAL 11 MINUTE)),
  (10, 'P', 2, '피고 측은 "에어컨 바로 아래 자리라 너무 춥다."라고 주장합니다. 그러나 그 사정이 있었다고 해서 원고의 입장이 사라지지는 않습니다. 피고 측이 말한 "카디건을 입어도 손이 시리다." 역시 원고의 주장인 "18도로 낮추면 피고가 바로 27도로 올린다."을 반박하지 못합니다. 오히려 더위 때문에 업무 집중이 안 된다.', '피고 주장: 에어컨 바로 아래 자리라 너무 춥다.
그 사정만으로는 원고 입장을 뒤집지 못함
더위 때문에 업무 집중이 안 된다.', NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 138 HOUR), INTERVAL 30 HOUR), INTERVAL 20 MINUTE)),
  (10, 'D', 2, '원고 측은 "오후에 사무실이 30도 가까이 올라간다."라고 주장합니다. 그러나 그 사정이 있었다고 해서 피고의 입장이 사라지지는 않습니다. 원고 측이 말한 "18도로 낮추면 피고가 바로 27도로 올린다." 역시 피고의 주장인 "카디건을 입어도 손이 시리다."을 반박하지 못합니다. 오히려 적정 실내 온도는 26도 안팎이라고 들었다.', '원고 주장: 오후에 사무실이 30도 가까이 올라간다.
그 사정만으로는 피고 입장을 뒤집지 못함
적정 실내 온도는 26도 안팎이라고 들었다.', NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 138 HOUR), INTERVAL 30 HOUR), INTERVAL 21 MINUTE)),
  (10, 'P', 3, '마지막으로 정리하겠습니다. 첫째, 오후에 사무실이 30도 가까이 올라간다. 둘째, 18도로 낮추면 피고가 바로 27도로 올린다. 셋째, 피고 측의 주장은 사정 설명일 뿐 책임을 덜어 주지 않습니다. 배심원 여러분께서 상식에 비추어 원고의 손을 들어 주시기를 요청드립니다.', '오후에 사무실이 30도 가까이 올라간다.
18도로 낮추면 피고가 바로 27도로 올린다.
원고 승소 요청', NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 138 HOUR), INTERVAL 30 HOUR), INTERVAL 30 MINUTE)),
  (10, 'D', 3, '마지막으로 정리하겠습니다. 첫째, 에어컨 바로 아래 자리라 너무 춥다. 둘째, 카디건을 입어도 손이 시리다. 셋째, 원고 측의 주장은 사정 설명일 뿐 책임을 덜어 주지 않습니다. 배심원 여러분께서 상식에 비추어 피고의 손을 들어 주시기를 요청드립니다.', '에어컨 바로 아래 자리라 너무 춥다.
카디건을 입어도 손이 시리다.
피고 승소 요청', NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 138 HOUR), INTERVAL 30 HOUR), INTERVAL 31 MINUTE)),
  (11, 'P', 1, '재판장님, 원고 측 변호인입니다. 이 사건의 핵심은 "여행지를 투표로 정하자고 했다."라는 사실에서 출발합니다. 진술서에 적힌 대로 피고가 하루 만에 강릉 숙소를 예약해 버렸다. 원고이 바라는 것은 분명합니다. 나는 부산을 원했고 의견을 낼 기회가 없었다. 배심원 여러분께서는 이 세 가지 사실을 차례로 살펴 주시기 바랍니다.', '여행지를 투표로 정하자고 했다.
피고가 하루 만에 강릉 숙소를 예약해 버렸다.
나는 부산을 원했고 의견을 낼 기회가 없었다.', NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 138 HOUR), INTERVAL 30 HOUR), INTERVAL 10 MINUTE)),
  (11, 'D', 1, '재판장님, 피고 측 변호인입니다. 이 사건의 핵심은 "이틀 동안 아무도 의견을 안 냈다."라는 사실에서 출발합니다. 진술서에 적힌 대로 숙소가 마감될 것 같아 급히 예약했다. 피고이 바라는 것은 분명합니다. 예약 전에 단톡방에 "강릉 어때?"라고 물었다. 배심원 여러분께서는 이 세 가지 사실을 차례로 살펴 주시기 바랍니다.', '이틀 동안 아무도 의견을 안 냈다.
숙소가 마감될 것 같아 급히 예약했다.
예약 전에 단톡방에 "강릉 어때?"라고 물었다.', NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 138 HOUR), INTERVAL 30 HOUR), INTERVAL 11 MINUTE)),
  (11, 'P', 2, '피고 측은 "이틀 동안 아무도 의견을 안 냈다."라고 주장합니다. 그러나 그 사정이 있었다고 해서 원고의 입장이 사라지지는 않습니다. 피고 측이 말한 "숙소가 마감될 것 같아 급히 예약했다." 역시 원고의 주장인 "피고가 하루 만에 강릉 숙소를 예약해 버렸다."을 반박하지 못합니다. 오히려 나는 부산을 원했고 의견을 낼 기회가 없었다.', '피고 주장: 이틀 동안 아무도 의견을 안 냈다.
그 사정만으로는 원고 입장을 뒤집지 못함
나는 부산을 원했고 의견을 낼 기회가 없었다.', NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 138 HOUR), INTERVAL 30 HOUR), INTERVAL 20 MINUTE)),
  (11, 'D', 2, '원고 측은 "여행지를 투표로 정하자고 했다."라고 주장합니다. 그러나 그 사정이 있었다고 해서 피고의 입장이 사라지지는 않습니다. 원고 측이 말한 "피고가 하루 만에 강릉 숙소를 예약해 버렸다." 역시 피고의 주장인 "숙소가 마감될 것 같아 급히 예약했다."을 반박하지 못합니다. 오히려 예약 전에 단톡방에 "강릉 어때?"라고 물었다.', '원고 주장: 여행지를 투표로 정하자고 했다.
그 사정만으로는 피고 입장을 뒤집지 못함
예약 전에 단톡방에 "강릉 어때?"라고 물었다.', NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 138 HOUR), INTERVAL 30 HOUR), INTERVAL 21 MINUTE)),
  (11, 'P', 3, '마지막으로 정리하겠습니다. 첫째, 여행지를 투표로 정하자고 했다. 둘째, 피고가 하루 만에 강릉 숙소를 예약해 버렸다. 셋째, 피고 측의 주장은 사정 설명일 뿐 책임을 덜어 주지 않습니다. 배심원 여러분께서 상식에 비추어 원고의 손을 들어 주시기를 요청드립니다.', '여행지를 투표로 정하자고 했다.
피고가 하루 만에 강릉 숙소를 예약해 버렸다.
원고 승소 요청', NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 138 HOUR), INTERVAL 30 HOUR), INTERVAL 30 MINUTE)),
  (11, 'D', 3, '마지막으로 정리하겠습니다. 첫째, 이틀 동안 아무도 의견을 안 냈다. 둘째, 숙소가 마감될 것 같아 급히 예약했다. 셋째, 원고 측의 주장은 사정 설명일 뿐 책임을 덜어 주지 않습니다. 배심원 여러분께서 상식에 비추어 피고의 손을 들어 주시기를 요청드립니다.', '이틀 동안 아무도 의견을 안 냈다.
숙소가 마감될 것 같아 급히 예약했다.
피고 승소 요청', NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 138 HOUR), INTERVAL 30 HOUR), INTERVAL 31 MINUTE)),
  (12, 'P', 1, '재판장님, 원고 측 변호인입니다. 이 사건의 핵심은 "피자 8조각 중 나는 2조각밖에 못 먹었다."라는 사실에서 출발합니다. 진술서에 적힌 대로 피고는 이미 4조각을 먹었다. 원고이 바라는 것은 분명합니다. 마지막 조각은 덜 먹은 사람에게 묻는 게 예의다. 배심원 여러분께서는 이 세 가지 사실을 차례로 살펴 주시기 바랍니다.', '피자 8조각 중 나는 2조각밖에 못 먹었다.
피고는 이미 4조각을 먹었다.
마지막 조각은 덜 먹은 사람에게 묻는 게 예의다.', NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 162 HOUR), INTERVAL 30 HOUR), INTERVAL 10 MINUTE)),
  (12, 'D', 1, '재판장님, 피고 측 변호인입니다. 이 사건의 핵심은 "원고가 배부르다고 해서 먹었다."라는 사실에서 출발합니다. 진술서에 적힌 대로 피자값은 내가 더 냈다. 피고이 바라는 것은 분명합니다. 마지막 조각에 정해진 주인은 없다. 배심원 여러분께서는 이 세 가지 사실을 차례로 살펴 주시기 바랍니다.', '원고가 배부르다고 해서 먹었다.
피자값은 내가 더 냈다.
마지막 조각에 정해진 주인은 없다.', NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 162 HOUR), INTERVAL 30 HOUR), INTERVAL 11 MINUTE)),
  (12, 'P', 2, '피고 측은 "원고가 배부르다고 해서 먹었다."라고 주장합니다. 그러나 그 사정이 있었다고 해서 원고의 입장이 사라지지는 않습니다. 피고 측이 말한 "피자값은 내가 더 냈다." 역시 원고의 주장인 "피고는 이미 4조각을 먹었다."을 반박하지 못합니다. 오히려 마지막 조각은 덜 먹은 사람에게 묻는 게 예의다.', '피고 주장: 원고가 배부르다고 해서 먹었다.
그 사정만으로는 원고 입장을 뒤집지 못함
마지막 조각은 덜 먹은 사람에게 묻는 게 예의다.', NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 162 HOUR), INTERVAL 30 HOUR), INTERVAL 20 MINUTE)),
  (12, 'D', 2, '원고 측은 "피자 8조각 중 나는 2조각밖에 못 먹었다."라고 주장합니다. 그러나 그 사정이 있었다고 해서 피고의 입장이 사라지지는 않습니다. 원고 측이 말한 "피고는 이미 4조각을 먹었다." 역시 피고의 주장인 "피자값은 내가 더 냈다."을 반박하지 못합니다. 오히려 마지막 조각에 정해진 주인은 없다.', '원고 주장: 피자 8조각 중 나는 2조각밖에 못 먹었다.
그 사정만으로는 피고 입장을 뒤집지 못함
마지막 조각에 정해진 주인은 없다.', NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 162 HOUR), INTERVAL 30 HOUR), INTERVAL 21 MINUTE)),
  (12, 'P', 3, '마지막으로 정리하겠습니다. 첫째, 피자 8조각 중 나는 2조각밖에 못 먹었다. 둘째, 피고는 이미 4조각을 먹었다. 셋째, 피고 측의 주장은 사정 설명일 뿐 책임을 덜어 주지 않습니다. 배심원 여러분께서 상식에 비추어 원고의 손을 들어 주시기를 요청드립니다.', '피자 8조각 중 나는 2조각밖에 못 먹었다.
피고는 이미 4조각을 먹었다.
원고 승소 요청', NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 162 HOUR), INTERVAL 30 HOUR), INTERVAL 30 MINUTE)),
  (12, 'D', 3, '마지막으로 정리하겠습니다. 첫째, 원고가 배부르다고 해서 먹었다. 둘째, 피자값은 내가 더 냈다. 셋째, 원고 측의 주장은 사정 설명일 뿐 책임을 덜어 주지 않습니다. 배심원 여러분께서 상식에 비추어 피고의 손을 들어 주시기를 요청드립니다.', '원고가 배부르다고 해서 먹었다.
피자값은 내가 더 냈다.
피고 승소 요청', NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 162 HOUR), INTERVAL 30 HOUR), INTERVAL 31 MINUTE)),
  (13, 'P', 1, '재판장님, 원고 측 변호인입니다. 이 사건의 핵심은 "약속 시간에 맞춰 나갔는데 30분을 기다렸다."라는 사실에서 출발합니다. 진술서에 적힌 대로 다음 일정 때문에 택시를 탔다. 원고이 바라는 것은 분명합니다. 늦는다는 연락도 없었다. 배심원 여러분께서는 이 세 가지 사실을 차례로 살펴 주시기 바랍니다.', '약속 시간에 맞춰 나갔는데 30분을 기다렸다.
다음 일정 때문에 택시를 탔다.
늦는다는 연락도 없었다.', NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -102 HOUR), INTERVAL 30 HOUR), INTERVAL 10 MINUTE)),
  (13, 'D', 1, '재판장님, 피고 측 변호인입니다. 이 사건의 핵심은 "지하철이 지연되었다."라는 사실에서 출발합니다. 진술서에 적힌 대로 도착해서 사과했다. 피고이 바라는 것은 분명합니다. 가격을 2천 원 깎아 줬다. 배심원 여러분께서는 이 세 가지 사실을 차례로 살펴 주시기 바랍니다.', '지하철이 지연되었다.
도착해서 사과했다.
가격을 2천 원 깎아 줬다.', NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -102 HOUR), INTERVAL 30 HOUR), INTERVAL 11 MINUTE)),
  (13, 'P', 2, '피고 측은 "지하철이 지연되었다."라고 주장합니다. 그러나 그 사정이 있었다고 해서 원고의 입장이 사라지지는 않습니다. 피고 측이 말한 "도착해서 사과했다." 역시 원고의 주장인 "다음 일정 때문에 택시를 탔다."을 반박하지 못합니다. 오히려 늦는다는 연락도 없었다.', '피고 주장: 지하철이 지연되었다.
그 사정만으로는 원고 입장을 뒤집지 못함
늦는다는 연락도 없었다.', NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -102 HOUR), INTERVAL 30 HOUR), INTERVAL 20 MINUTE)),
  (13, 'D', 2, '원고 측은 "약속 시간에 맞춰 나갔는데 30분을 기다렸다."라고 주장합니다. 그러나 그 사정이 있었다고 해서 피고의 입장이 사라지지는 않습니다. 원고 측이 말한 "다음 일정 때문에 택시를 탔다." 역시 피고의 주장인 "도착해서 사과했다."을 반박하지 못합니다. 오히려 가격을 2천 원 깎아 줬다.', '원고 주장: 약속 시간에 맞춰 나갔는데 30분을 기다렸다.
그 사정만으로는 피고 입장을 뒤집지 못함
가격을 2천 원 깎아 줬다.', NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -102 HOUR), INTERVAL 30 HOUR), INTERVAL 21 MINUTE)),
  (13, 'P', 3, '마지막으로 정리하겠습니다. 첫째, 약속 시간에 맞춰 나갔는데 30분을 기다렸다. 둘째, 다음 일정 때문에 택시를 탔다. 셋째, 피고 측의 주장은 사정 설명일 뿐 책임을 덜어 주지 않습니다. 배심원 여러분께서 상식에 비추어 원고의 손을 들어 주시기를 요청드립니다.', '약속 시간에 맞춰 나갔는데 30분을 기다렸다.
다음 일정 때문에 택시를 탔다.
원고 승소 요청', NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -102 HOUR), INTERVAL 30 HOUR), INTERVAL 30 MINUTE)),
  (13, 'D', 3, '마지막으로 정리하겠습니다. 첫째, 지하철이 지연되었다. 둘째, 도착해서 사과했다. 셋째, 원고 측의 주장은 사정 설명일 뿐 책임을 덜어 주지 않습니다. 배심원 여러분께서 상식에 비추어 피고의 손을 들어 주시기를 요청드립니다.', '지하철이 지연되었다.
도착해서 사과했다.
피고 승소 요청', NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -102 HOUR), INTERVAL 30 HOUR), INTERVAL 31 MINUTE)),
  (14, 'P', 1, '재판장님, 원고 측 변호인입니다. 이 사건의 핵심은 "아침 8시에 엘리베이터가 15분 동안 오지 않았다."라는 사실에서 출발합니다. 진술서에 적힌 대로 안내문도 없이 이사를 했다. 원고이 바라는 것은 분명합니다. 결국 계단으로 12층을 내려갔다. 배심원 여러분께서는 이 세 가지 사실을 차례로 살펴 주시기 바랍니다.', '아침 8시에 엘리베이터가 15분 동안 오지 않았다.
안내문도 없이 이사를 했다.
결국 계단으로 12층을 내려갔다.', NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -126 HOUR), INTERVAL 30 HOUR), INTERVAL 10 MINUTE)),
  (14, 'D', 1, '재판장님, 피고 측 변호인입니다. 이 사건의 핵심은 "관리사무소에 이사 신고를 했다."라는 사실에서 출발합니다. 진술서에 적힌 대로 아침 시간을 피하려 했지만 업체 일정이 그랬다. 피고이 바라는 것은 분명합니다. 중간중간 엘리베이터를 보내 주었다. 배심원 여러분께서는 이 세 가지 사실을 차례로 살펴 주시기 바랍니다.', '관리사무소에 이사 신고를 했다.
아침 시간을 피하려 했지만 업체 일정이 그랬다.
중간중간 엘리베이터를 보내 주었다.', NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -126 HOUR), INTERVAL 30 HOUR), INTERVAL 11 MINUTE)),
  (14, 'P', 2, '피고 측은 "관리사무소에 이사 신고를 했다."라고 주장합니다. 그러나 그 사정이 있었다고 해서 원고의 입장이 사라지지는 않습니다. 피고 측이 말한 "아침 시간을 피하려 했지만 업체 일정이 그랬다." 역시 원고의 주장인 "안내문도 없이 이사를 했다."을 반박하지 못합니다. 오히려 결국 계단으로 12층을 내려갔다.', '피고 주장: 관리사무소에 이사 신고를 했다.
그 사정만으로는 원고 입장을 뒤집지 못함
결국 계단으로 12층을 내려갔다.', NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -126 HOUR), INTERVAL 30 HOUR), INTERVAL 20 MINUTE)),
  (14, 'D', 2, '원고 측은 "아침 8시에 엘리베이터가 15분 동안 오지 않았다."라고 주장합니다. 그러나 그 사정이 있었다고 해서 피고의 입장이 사라지지는 않습니다. 원고 측이 말한 "안내문도 없이 이사를 했다." 역시 피고의 주장인 "아침 시간을 피하려 했지만 업체 일정이 그랬다."을 반박하지 못합니다. 오히려 중간중간 엘리베이터를 보내 주었다.', '원고 주장: 아침 8시에 엘리베이터가 15분 동안 오지 않았다.
그 사정만으로는 피고 입장을 뒤집지 못함
중간중간 엘리베이터를 보내 주었다.', NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -126 HOUR), INTERVAL 30 HOUR), INTERVAL 21 MINUTE)),
  (14, 'P', 3, '마지막으로 정리하겠습니다. 첫째, 아침 8시에 엘리베이터가 15분 동안 오지 않았다. 둘째, 안내문도 없이 이사를 했다. 셋째, 피고 측의 주장은 사정 설명일 뿐 책임을 덜어 주지 않습니다. 배심원 여러분께서 상식에 비추어 원고의 손을 들어 주시기를 요청드립니다.', '아침 8시에 엘리베이터가 15분 동안 오지 않았다.
안내문도 없이 이사를 했다.
원고 승소 요청', NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -126 HOUR), INTERVAL 30 HOUR), INTERVAL 30 MINUTE)),
  (14, 'D', 3, '마지막으로 정리하겠습니다. 첫째, 관리사무소에 이사 신고를 했다. 둘째, 아침 시간을 피하려 했지만 업체 일정이 그랬다. 셋째, 원고 측의 주장은 사정 설명일 뿐 책임을 덜어 주지 않습니다. 배심원 여러분께서 상식에 비추어 피고의 손을 들어 주시기를 요청드립니다.', '관리사무소에 이사 신고를 했다.
아침 시간을 피하려 했지만 업체 일정이 그랬다.
피고 승소 요청', NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -126 HOUR), INTERVAL 30 HOUR), INTERVAL 31 MINUTE)),
  (15, 'P', 1, '재판장님, 원고 측 변호인입니다. 이 사건의 핵심은 "3년 전 피고 결혼식에 10만 원을 냈다."라는 사실에서 출발합니다. 진술서에 적힌 대로 이번 내 결혼식에 피고는 5만 원을 냈다. 원고이 바라는 것은 분명합니다. 받은 만큼 돌려주는 게 상식이다. 배심원 여러분께서는 이 세 가지 사실을 차례로 살펴 주시기 바랍니다.', '3년 전 피고 결혼식에 10만 원을 냈다.
이번 내 결혼식에 피고는 5만 원을 냈다.
받은 만큼 돌려주는 게 상식이다.', NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -198 HOUR), INTERVAL 30 HOUR), INTERVAL 10 MINUTE)),
  (15, 'D', 1, '재판장님, 피고 측 변호인입니다. 이 사건의 핵심은 "육아휴직 중이라 수입이 줄었다."라는 사실에서 출발합니다. 진술서에 적힌 대로 가족 셋이 와서 밥을 먹지 않고 갔다. 피고이 바라는 것은 분명합니다. 축의금은 마음의 표시다. 배심원 여러분께서는 이 세 가지 사실을 차례로 살펴 주시기 바랍니다.', '육아휴직 중이라 수입이 줄었다.
가족 셋이 와서 밥을 먹지 않고 갔다.
축의금은 마음의 표시다.', NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -198 HOUR), INTERVAL 30 HOUR), INTERVAL 11 MINUTE)),
  (15, 'P', 2, '피고 측은 "육아휴직 중이라 수입이 줄었다."라고 주장합니다. 그러나 그 사정이 있었다고 해서 원고의 입장이 사라지지는 않습니다. 피고 측이 말한 "가족 셋이 와서 밥을 먹지 않고 갔다." 역시 원고의 주장인 "이번 내 결혼식에 피고는 5만 원을 냈다."을 반박하지 못합니다. 오히려 받은 만큼 돌려주는 게 상식이다.', '피고 주장: 육아휴직 중이라 수입이 줄었다.
그 사정만으로는 원고 입장을 뒤집지 못함
받은 만큼 돌려주는 게 상식이다.', NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -198 HOUR), INTERVAL 30 HOUR), INTERVAL 20 MINUTE)),
  (15, 'D', 2, '원고 측은 "3년 전 피고 결혼식에 10만 원을 냈다."라고 주장합니다. 그러나 그 사정이 있었다고 해서 피고의 입장이 사라지지는 않습니다. 원고 측이 말한 "이번 내 결혼식에 피고는 5만 원을 냈다." 역시 피고의 주장인 "가족 셋이 와서 밥을 먹지 않고 갔다."을 반박하지 못합니다. 오히려 축의금은 마음의 표시다.', '원고 주장: 3년 전 피고 결혼식에 10만 원을 냈다.
그 사정만으로는 피고 입장을 뒤집지 못함
축의금은 마음의 표시다.', NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -198 HOUR), INTERVAL 30 HOUR), INTERVAL 21 MINUTE)),
  (15, 'P', 3, '마지막으로 정리하겠습니다. 첫째, 3년 전 피고 결혼식에 10만 원을 냈다. 둘째, 이번 내 결혼식에 피고는 5만 원을 냈다. 셋째, 피고 측의 주장은 사정 설명일 뿐 책임을 덜어 주지 않습니다. 배심원 여러분께서 상식에 비추어 원고의 손을 들어 주시기를 요청드립니다.', '3년 전 피고 결혼식에 10만 원을 냈다.
이번 내 결혼식에 피고는 5만 원을 냈다.
원고 승소 요청', NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -198 HOUR), INTERVAL 30 HOUR), INTERVAL 30 MINUTE)),
  (15, 'D', 3, '마지막으로 정리하겠습니다. 첫째, 육아휴직 중이라 수입이 줄었다. 둘째, 가족 셋이 와서 밥을 먹지 않고 갔다. 셋째, 원고 측의 주장은 사정 설명일 뿐 책임을 덜어 주지 않습니다. 배심원 여러분께서 상식에 비추어 피고의 손을 들어 주시기를 요청드립니다.', '육아휴직 중이라 수입이 줄었다.
가족 셋이 와서 밥을 먹지 않고 갔다.
피고 승소 요청', NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -198 HOUR), INTERVAL 30 HOUR), INTERVAL 31 MINUTE)),
  (16, 'P', 1, '재판장님, 원고 측 변호인입니다. 이 사건의 핵심은 "벤치프레스를 쓰려고 20분을 기다렸다."라는 사실에서 출발합니다. 진술서에 적힌 대로 피고는 세트 사이에 계속 휴대폰을 봤다. 원고이 바라는 것은 분명합니다. 같이 쓰자고 물어봤는데 거절했다. 배심원 여러분께서는 이 세 가지 사실을 차례로 살펴 주시기 바랍니다.', '벤치프레스를 쓰려고 20분을 기다렸다.
피고는 세트 사이에 계속 휴대폰을 봤다.
같이 쓰자고 물어봤는데 거절했다.', NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -270 HOUR), INTERVAL 30 HOUR), INTERVAL 10 MINUTE)),
  (16, 'D', 1, '재판장님, 피고 측 변호인입니다. 이 사건의 핵심은 "세트 간 휴식 3분은 정상이다."라는 사실에서 출발합니다. 진술서에 적힌 대로 헬스장에 사용 시간 규칙이 없다. 피고이 바라는 것은 분명합니다. 원고가 너무 가까이서 기다려 불편했다. 배심원 여러분께서는 이 세 가지 사실을 차례로 살펴 주시기 바랍니다.', '세트 간 휴식 3분은 정상이다.
헬스장에 사용 시간 규칙이 없다.
원고가 너무 가까이서 기다려 불편했다.', NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -270 HOUR), INTERVAL 30 HOUR), INTERVAL 11 MINUTE)),
  (16, 'P', 2, '피고 측은 "세트 간 휴식 3분은 정상이다."라고 주장합니다. 그러나 그 사정이 있었다고 해서 원고의 입장이 사라지지는 않습니다. 피고 측이 말한 "헬스장에 사용 시간 규칙이 없다." 역시 원고의 주장인 "피고는 세트 사이에 계속 휴대폰을 봤다."을 반박하지 못합니다. 오히려 같이 쓰자고 물어봤는데 거절했다.', '피고 주장: 세트 간 휴식 3분은 정상이다.
그 사정만으로는 원고 입장을 뒤집지 못함
같이 쓰자고 물어봤는데 거절했다.', NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -270 HOUR), INTERVAL 30 HOUR), INTERVAL 20 MINUTE)),
  (16, 'D', 2, '원고 측은 "벤치프레스를 쓰려고 20분을 기다렸다."라고 주장합니다. 그러나 그 사정이 있었다고 해서 피고의 입장이 사라지지는 않습니다. 원고 측이 말한 "피고는 세트 사이에 계속 휴대폰을 봤다." 역시 피고의 주장인 "헬스장에 사용 시간 규칙이 없다."을 반박하지 못합니다. 오히려 원고가 너무 가까이서 기다려 불편했다.', '원고 주장: 벤치프레스를 쓰려고 20분을 기다렸다.
그 사정만으로는 피고 입장을 뒤집지 못함
원고가 너무 가까이서 기다려 불편했다.', NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -270 HOUR), INTERVAL 30 HOUR), INTERVAL 21 MINUTE)),
  (16, 'P', 3, '마지막으로 정리하겠습니다. 첫째, 벤치프레스를 쓰려고 20분을 기다렸다. 둘째, 피고는 세트 사이에 계속 휴대폰을 봤다. 셋째, 피고 측의 주장은 사정 설명일 뿐 책임을 덜어 주지 않습니다. 배심원 여러분께서 상식에 비추어 원고의 손을 들어 주시기를 요청드립니다.', '벤치프레스를 쓰려고 20분을 기다렸다.
피고는 세트 사이에 계속 휴대폰을 봤다.
원고 승소 요청', NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -270 HOUR), INTERVAL 30 HOUR), INTERVAL 30 MINUTE)),
  (16, 'D', 3, '마지막으로 정리하겠습니다. 첫째, 세트 간 휴식 3분은 정상이다. 둘째, 헬스장에 사용 시간 규칙이 없다. 셋째, 원고 측의 주장은 사정 설명일 뿐 책임을 덜어 주지 않습니다. 배심원 여러분께서 상식에 비추어 피고의 손을 들어 주시기를 요청드립니다.', '세트 간 휴식 3분은 정상이다.
헬스장에 사용 시간 규칙이 없다.
피고 승소 요청', NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -270 HOUR), INTERVAL 30 HOUR), INTERVAL 31 MINUTE)),
  (17, 'P', 1, '재판장님, 원고 측 변호인입니다. 이 사건의 핵심은 "피고의 강아지가 우리 집 화단에 들어가 튤립 세 송이를 꺾었다."라는 사실에서 출발합니다. 진술서에 적힌 대로 목줄이 너무 길었다. 원고이 바라는 것은 분명합니다. 꽃값 1만 5천 원을 받고 싶다. 배심원 여러분께서는 이 세 가지 사실을 차례로 살펴 주시기 바랍니다.', '피고의 강아지가 우리 집 화단에 들어가 튤립 세 송이를 꺾었다.
목줄이 너무 길었다.
꽃값 1만 5천 원을 받고 싶다.', NULL, DATE_ADD(DATE_SUB(NOW(), INTERVAL 26 HOUR), INTERVAL 10 MINUTE)),
  (17, 'D', 1, '재판장님, 피고 측 변호인입니다. 이 사건의 핵심은 "화단 울타리가 없어서 경계를 몰랐다."라는 사실에서 출발합니다. 진술서에 적힌 대로 바로 사과하고 흙을 정리했다. 피고이 바라는 것은 분명합니다. 꽃은 이미 시들어 가던 상태였다. 배심원 여러분께서는 이 세 가지 사실을 차례로 살펴 주시기 바랍니다.', '화단 울타리가 없어서 경계를 몰랐다.
바로 사과하고 흙을 정리했다.
꽃은 이미 시들어 가던 상태였다.', NULL, DATE_ADD(DATE_SUB(NOW(), INTERVAL 26 HOUR), INTERVAL 11 MINUTE)),
  (17, 'P', 2, '피고 측은 "화단 울타리가 없어서 경계를 몰랐다."라고 주장합니다. 그러나 그 사정이 있었다고 해서 원고의 입장이 사라지지는 않습니다. 피고 측이 말한 "바로 사과하고 흙을 정리했다." 역시 원고의 주장인 "목줄이 너무 길었다."을 반박하지 못합니다. 오히려 꽃값 1만 5천 원을 받고 싶다.', '피고 주장: 화단 울타리가 없어서 경계를 몰랐다.
그 사정만으로는 원고 입장을 뒤집지 못함
꽃값 1만 5천 원을 받고 싶다.', NULL, DATE_ADD(DATE_SUB(NOW(), INTERVAL 26 HOUR), INTERVAL 20 MINUTE)),
  (17, 'D', 2, '원고 측은 "피고의 강아지가 우리 집 화단에 들어가 튤립 세 송이를 꺾었다."라고 주장합니다. 그러나 그 사정이 있었다고 해서 피고의 입장이 사라지지는 않습니다. 원고 측이 말한 "목줄이 너무 길었다." 역시 피고의 주장인 "바로 사과하고 흙을 정리했다."을 반박하지 못합니다. 오히려 꽃은 이미 시들어 가던 상태였다.', '원고 주장: 피고의 강아지가 우리 집 화단에 들어가 튤립 세 송이를 꺾었다.
그 사정만으로는 피고 입장을 뒤집지 못함
꽃은 이미 시들어 가던 상태였다.', NULL, DATE_ADD(DATE_SUB(NOW(), INTERVAL 26 HOUR), INTERVAL 21 MINUTE)),
  (17, 'P', 3, '마지막으로 정리하겠습니다. 첫째, 피고의 강아지가 우리 집 화단에 들어가 튤립 세 송이를 꺾었다. 둘째, 목줄이 너무 길었다. 셋째, 피고 측의 주장은 사정 설명일 뿐 책임을 덜어 주지 않습니다. 배심원 여러분께서 상식에 비추어 원고의 손을 들어 주시기를 요청드립니다.', '피고의 강아지가 우리 집 화단에 들어가 튤립 세 송이를 꺾었다.
목줄이 너무 길었다.
원고 승소 요청', NULL, DATE_ADD(DATE_SUB(NOW(), INTERVAL 26 HOUR), INTERVAL 30 MINUTE)),
  (17, 'D', 3, '마지막으로 정리하겠습니다. 첫째, 화단 울타리가 없어서 경계를 몰랐다. 둘째, 바로 사과하고 흙을 정리했다. 셋째, 원고 측의 주장은 사정 설명일 뿐 책임을 덜어 주지 않습니다. 배심원 여러분께서 상식에 비추어 피고의 손을 들어 주시기를 요청드립니다.', '화단 울타리가 없어서 경계를 몰랐다.
바로 사과하고 흙을 정리했다.
피고 승소 요청', NULL, DATE_ADD(DATE_SUB(NOW(), INTERVAL 26 HOUR), INTERVAL 31 MINUTE)),
  (18, 'P', 1, '재판장님, 원고 측 변호인입니다. 이 사건의 핵심은 "피고는 회의에 4번 중 1번만 왔다."라는 사실에서 출발합니다. 진술서에 적힌 대로 맡은 자료 조사도 기한을 넘겼다. 원고이 바라는 것은 분명합니다. 이름을 빼는 게 공정하다. 배심원 여러분께서는 이 세 가지 사실을 차례로 살펴 주시기 바랍니다.', '피고는 회의에 4번 중 1번만 왔다.
맡은 자료 조사도 기한을 넘겼다.
이름을 빼는 게 공정하다.', NULL, DATE_ADD(DATE_SUB(NOW(), INTERVAL 26 HOUR), INTERVAL 10 MINUTE)),
  (18, 'D', 1, '재판장님, 피고 측 변호인입니다. 이 사건의 핵심은 "그 기간에 가족이 입원해 있었다."라는 사실에서 출발합니다. 진술서에 적힌 대로 발표 자료 디자인은 내가 다 했다. 피고이 바라는 것은 분명합니다. 이름을 빼면 성적에 큰 불이익이 있다. 배심원 여러분께서는 이 세 가지 사실을 차례로 살펴 주시기 바랍니다.', '그 기간에 가족이 입원해 있었다.
발표 자료 디자인은 내가 다 했다.
이름을 빼면 성적에 큰 불이익이 있다.', NULL, DATE_ADD(DATE_SUB(NOW(), INTERVAL 26 HOUR), INTERVAL 11 MINUTE)),
  (18, 'P', 2, '피고 측은 "그 기간에 가족이 입원해 있었다."라고 주장합니다. 그러나 그 사정이 있었다고 해서 원고의 입장이 사라지지는 않습니다. 피고 측이 말한 "발표 자료 디자인은 내가 다 했다." 역시 원고의 주장인 "맡은 자료 조사도 기한을 넘겼다."을 반박하지 못합니다. 오히려 이름을 빼는 게 공정하다.', '피고 주장: 그 기간에 가족이 입원해 있었다.
그 사정만으로는 원고 입장을 뒤집지 못함
이름을 빼는 게 공정하다.', NULL, DATE_ADD(DATE_SUB(NOW(), INTERVAL 26 HOUR), INTERVAL 20 MINUTE)),
  (18, 'D', 2, '원고 측은 "피고는 회의에 4번 중 1번만 왔다."라고 주장합니다. 그러나 그 사정이 있었다고 해서 피고의 입장이 사라지지는 않습니다. 원고 측이 말한 "맡은 자료 조사도 기한을 넘겼다." 역시 피고의 주장인 "발표 자료 디자인은 내가 다 했다."을 반박하지 못합니다. 오히려 이름을 빼면 성적에 큰 불이익이 있다.', '원고 주장: 피고는 회의에 4번 중 1번만 왔다.
그 사정만으로는 피고 입장을 뒤집지 못함
이름을 빼면 성적에 큰 불이익이 있다.', NULL, DATE_ADD(DATE_SUB(NOW(), INTERVAL 26 HOUR), INTERVAL 21 MINUTE)),
  (18, 'P', 3, '마지막으로 정리하겠습니다. 첫째, 피고는 회의에 4번 중 1번만 왔다. 둘째, 맡은 자료 조사도 기한을 넘겼다. 셋째, 피고 측의 주장은 사정 설명일 뿐 책임을 덜어 주지 않습니다. 배심원 여러분께서 상식에 비추어 원고의 손을 들어 주시기를 요청드립니다.', '피고는 회의에 4번 중 1번만 왔다.
맡은 자료 조사도 기한을 넘겼다.
원고 승소 요청', NULL, DATE_ADD(DATE_SUB(NOW(), INTERVAL 26 HOUR), INTERVAL 30 MINUTE)),
  (18, 'D', 3, '마지막으로 정리하겠습니다. 첫째, 그 기간에 가족이 입원해 있었다. 둘째, 발표 자료 디자인은 내가 다 했다. 셋째, 원고 측의 주장은 사정 설명일 뿐 책임을 덜어 주지 않습니다. 배심원 여러분께서 상식에 비추어 피고의 손을 들어 주시기를 요청드립니다.', '그 기간에 가족이 입원해 있었다.
발표 자료 디자인은 내가 다 했다.
피고 승소 요청', NULL, DATE_ADD(DATE_SUB(NOW(), INTERVAL 26 HOUR), INTERVAL 31 MINUTE)),
  (19, 'P', 1, '재판장님, 원고 측 변호인입니다. 이 사건의 핵심은 "커플링은 내가 40만 원을 주고 맞췄다."라는 사실에서 출발합니다. 진술서에 적힌 대로 헤어지면 돌려주기로 농담처럼 말한 적이 있다. 원고이 바라는 것은 분명합니다. 다른 선물은 괜찮지만 반지는 돌려받고 싶다. 배심원 여러분께서는 이 세 가지 사실을 차례로 살펴 주시기 바랍니다.', '커플링은 내가 40만 원을 주고 맞췄다.
헤어지면 돌려주기로 농담처럼 말한 적이 있다.
다른 선물은 괜찮지만 반지는 돌려받고 싶다.', NULL, DATE_ADD(DATE_SUB(NOW(), INTERVAL 26 HOUR), INTERVAL 10 MINUTE)),
  (19, 'D', 1, '재판장님, 피고 측 변호인입니다. 이 사건의 핵심은 "선물로 받은 것이니 내 것이다."라는 사실에서 출발합니다. 진술서에 적힌 대로 농담을 약속으로 볼 수는 없다. 피고이 바라는 것은 분명합니다. 나도 원고에게 시계를 선물했다. 배심원 여러분께서는 이 세 가지 사실을 차례로 살펴 주시기 바랍니다.', '선물로 받은 것이니 내 것이다.
농담을 약속으로 볼 수는 없다.
나도 원고에게 시계를 선물했다.', NULL, DATE_ADD(DATE_SUB(NOW(), INTERVAL 26 HOUR), INTERVAL 11 MINUTE)),
  (19, 'P', 2, '피고 측은 "선물로 받은 것이니 내 것이다."라고 주장합니다. 그러나 그 사정이 있었다고 해서 원고의 입장이 사라지지는 않습니다. 피고 측이 말한 "농담을 약속으로 볼 수는 없다." 역시 원고의 주장인 "헤어지면 돌려주기로 농담처럼 말한 적이 있다."을 반박하지 못합니다. 오히려 다른 선물은 괜찮지만 반지는 돌려받고 싶다.', '피고 주장: 선물로 받은 것이니 내 것이다.
그 사정만으로는 원고 입장을 뒤집지 못함
다른 선물은 괜찮지만 반지는 돌려받고 싶다.', NULL, DATE_ADD(DATE_SUB(NOW(), INTERVAL 26 HOUR), INTERVAL 20 MINUTE)),
  (19, 'D', 2, '원고 측은 "커플링은 내가 40만 원을 주고 맞췄다."라고 주장합니다. 그러나 그 사정이 있었다고 해서 피고의 입장이 사라지지는 않습니다. 원고 측이 말한 "헤어지면 돌려주기로 농담처럼 말한 적이 있다." 역시 피고의 주장인 "농담을 약속으로 볼 수는 없다."을 반박하지 못합니다. 오히려 나도 원고에게 시계를 선물했다.', '원고 주장: 커플링은 내가 40만 원을 주고 맞췄다.
그 사정만으로는 피고 입장을 뒤집지 못함
나도 원고에게 시계를 선물했다.', NULL, DATE_ADD(DATE_SUB(NOW(), INTERVAL 26 HOUR), INTERVAL 21 MINUTE)),
  (19, 'P', 3, '마지막으로 정리하겠습니다. 첫째, 커플링은 내가 40만 원을 주고 맞췄다. 둘째, 헤어지면 돌려주기로 농담처럼 말한 적이 있다. 셋째, 피고 측의 주장은 사정 설명일 뿐 책임을 덜어 주지 않습니다. 배심원 여러분께서 상식에 비추어 원고의 손을 들어 주시기를 요청드립니다.', '커플링은 내가 40만 원을 주고 맞췄다.
헤어지면 돌려주기로 농담처럼 말한 적이 있다.
원고 승소 요청', NULL, DATE_ADD(DATE_SUB(NOW(), INTERVAL 26 HOUR), INTERVAL 30 MINUTE)),
  (19, 'D', 3, '마지막으로 정리하겠습니다. 첫째, 선물로 받은 것이니 내 것이다. 둘째, 농담을 약속으로 볼 수는 없다. 셋째, 원고 측의 주장은 사정 설명일 뿐 책임을 덜어 주지 않습니다. 배심원 여러분께서 상식에 비추어 피고의 손을 들어 주시기를 요청드립니다.', '선물로 받은 것이니 내 것이다.
농담을 약속으로 볼 수는 없다.
피고 승소 요청', NULL, DATE_ADD(DATE_SUB(NOW(), INTERVAL 26 HOUR), INTERVAL 31 MINUTE)),
  (20, 'P', 1, '재판장님, 원고 측 변호인입니다. 캡슐이 매주 화요일이면 바닥난다. 피고가 하루 여섯 개씩 가져가는 걸 봤다. 1인 하루 두 개 정도로 정하자.', '캡슐이 매주 화요일이면 바닥난다.
피고가 하루 여섯 개씩 가져가는 걸 봤다.
1인 하루 두 개 정도로 정하자.', NULL, DATE_SUB(NOW(), INTERVAL 60 MINUTE)),
  (20, 'D', 1, '재판장님, 피고 측 변호인입니다. 회사 복지라 개수 제한 공지가 없었다. 야근이 많아 커피가 필요했다. 규칙이 생기면 따르겠다.', '회사 복지라 개수 제한 공지가 없었다.
야근이 많아 커피가 필요했다.
규칙이 생기면 따르겠다.', NULL, DATE_SUB(NOW(), INTERVAL 59 MINUTE));

INSERT INTO jury_vote (vote_id, case_id, member_id, choice, opinion, like_count, dislike_count, wilson_score, created_at) VALUES
  (1, 1, 30, 'P', '원고가 손해를 본 게 분명하다', 2, 1, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 18 HOUR), INTERVAL 30 HOUR), INTERVAL 60 MINUTE)),
  (2, 1, 7, 'P', '원고 쪽 사정이 더 구체적이다', 5, 2, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 18 HOUR), INTERVAL 30 HOUR), INTERVAL 67 MINUTE)),
  (3, 1, 3, 'P', '먼저 물어보는 게 기본이라고 본다', 6, 3, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 18 HOUR), INTERVAL 30 HOUR), INTERVAL 74 MINUTE)),
  (4, 1, 9, 'P', '원고 쪽 사정이 더 구체적이다', 9, 1, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 18 HOUR), INTERVAL 30 HOUR), INTERVAL 81 MINUTE)),
  (5, 1, 16, 'P', '반복된 행동이라 원고 편', 8, 2, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 18 HOUR), INTERVAL 30 HOUR), INTERVAL 88 MINUTE)),
  (6, 1, 24, 'P', '원고 쪽 사정이 더 구체적이다', 0, 1, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 18 HOUR), INTERVAL 30 HOUR), INTERVAL 95 MINUTE)),
  (7, 1, 19, 'P', '원고 쪽 사정이 더 구체적이다', 6, 0, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 18 HOUR), INTERVAL 30 HOUR), INTERVAL 102 MINUTE)),
  (8, 1, 23, 'P', '먼저 물어보는 게 기본이라고 본다', 11, 2, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 18 HOUR), INTERVAL 30 HOUR), INTERVAL 109 MINUTE)),
  (9, 1, 36, 'P', '원고 쪽 사정이 더 구체적이다', 7, 1, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 18 HOUR), INTERVAL 30 HOUR), INTERVAL 116 MINUTE)),
  (10, 1, 12, 'D', '사전 합의를 따랐으니 피고 편', 1, 3, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 18 HOUR), INTERVAL 30 HOUR), INTERVAL 123 MINUTE)),
  (11, 1, 14, 'D', '피고에게 납득할 사정이 있었다', 1, 1, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 18 HOUR), INTERVAL 30 HOUR), INTERVAL 130 MINUTE)),
  (12, 1, 41, 'D', '피고에게 납득할 사정이 있었다', 1, 0, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 18 HOUR), INTERVAL 30 HOUR), INTERVAL 137 MINUTE)),
  (13, 1, 6, 'D', '피고에게 납득할 사정이 있었다', 0, 0, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 18 HOUR), INTERVAL 30 HOUR), INTERVAL 144 MINUTE)),
  (14, 1, 10, 'D', '피고가 이미 사과했다', 0, 1, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 18 HOUR), INTERVAL 30 HOUR), INTERVAL 151 MINUTE)),
  (15, 1, 31, 'D', '원고가 너무 예민한 것 같다', 10, 0, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 18 HOUR), INTERVAL 30 HOUR), INTERVAL 158 MINUTE)),
  (16, 1, 35, 'SETTLE', '규칙을 새로 정하는 게 답', 8, 1, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 18 HOUR), INTERVAL 30 HOUR), INTERVAL 165 MINUTE)),
  (17, 1, 2, 'SETTLE', '반반 책임이라고 본다', 2, 1, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 18 HOUR), INTERVAL 30 HOUR), INTERVAL 172 MINUTE)),
  (18, 1, 39, 'SETTLE', '규칙을 새로 정하는 게 답', 1, 0, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 18 HOUR), INTERVAL 30 HOUR), INTERVAL 179 MINUTE)),
  (19, 2, 20, 'P', '먼저 물어보는 게 기본이라고 본다', 11, 1, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 42 HOUR), INTERVAL 30 HOUR), INTERVAL 60 MINUTE)),
  (20, 2, 17, 'P', '반복된 행동이라 원고 편', 2, 1, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 42 HOUR), INTERVAL 30 HOUR), INTERVAL 67 MINUTE)),
  (21, 2, 8, 'P', '원고가 손해를 본 게 분명하다', 5, 0, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 42 HOUR), INTERVAL 30 HOUR), INTERVAL 74 MINUTE)),
  (22, 2, 16, 'P', '반복된 행동이라 원고 편', 8, 1, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 42 HOUR), INTERVAL 30 HOUR), INTERVAL 81 MINUTE)),
  (23, 2, 22, 'P', '반복된 행동이라 원고 편', 6, 3, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 42 HOUR), INTERVAL 30 HOUR), INTERVAL 88 MINUTE)),
  (24, 2, 12, 'P', '원고 쪽 사정이 더 구체적이다', 2, 0, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 42 HOUR), INTERVAL 30 HOUR), INTERVAL 95 MINUTE)),
  (25, 2, 13, 'P', '반복된 행동이라 원고 편', 6, 1, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 42 HOUR), INTERVAL 30 HOUR), INTERVAL 102 MINUTE)),
  (26, 2, 30, 'P', '먼저 물어보는 게 기본이라고 본다', 11, 3, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 42 HOUR), INTERVAL 30 HOUR), INTERVAL 109 MINUTE)),
  (27, 2, 26, 'P', '반복된 행동이라 원고 편', 5, 3, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 42 HOUR), INTERVAL 30 HOUR), INTERVAL 116 MINUTE)),
  (28, 2, 37, 'P', '약속을 어긴 쪽 책임이 크다', 1, 3, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 42 HOUR), INTERVAL 30 HOUR), INTERVAL 123 MINUTE)),
  (29, 2, 33, 'P', '원고 쪽 사정이 더 구체적이다', 11, 0, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 42 HOUR), INTERVAL 30 HOUR), INTERVAL 130 MINUTE)),
  (30, 2, 23, 'P', '원고 쪽 사정이 더 구체적이다', 1, 2, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 42 HOUR), INTERVAL 30 HOUR), INTERVAL 137 MINUTE)),
  (31, 2, 29, 'D', '사전 합의를 따랐으니 피고 편', 9, 1, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 42 HOUR), INTERVAL 30 HOUR), INTERVAL 144 MINUTE)),
  (32, 2, 6, 'D', '피고에게 납득할 사정이 있었다', 1, 0, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 42 HOUR), INTERVAL 30 HOUR), INTERVAL 151 MINUTE)),
  (33, 2, 27, 'D', '피고에게 납득할 사정이 있었다', 3, 3, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 42 HOUR), INTERVAL 30 HOUR), INTERVAL 158 MINUTE)),
  (34, 2, 7, 'D', '피고가 이미 사과했다', 6, 0, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 42 HOUR), INTERVAL 30 HOUR), INTERVAL 165 MINUTE)),
  (35, 2, 31, 'SETTLE', '반반 책임이라고 본다', 8, 1, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 42 HOUR), INTERVAL 30 HOUR), INTERVAL 172 MINUTE)),
  (36, 2, 5, 'SETTLE', '규칙을 새로 정하는 게 답', 5, 0, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 42 HOUR), INTERVAL 30 HOUR), INTERVAL 179 MINUTE)),
  (37, 3, 13, 'P', '약속을 어긴 쪽 책임이 크다', 10, 2, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 42 HOUR), INTERVAL 30 HOUR), INTERVAL 60 MINUTE)),
  (38, 3, 5, 'P', '약속을 어긴 쪽 책임이 크다', 11, 1, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 42 HOUR), INTERVAL 30 HOUR), INTERVAL 67 MINUTE)),
  (39, 3, 30, 'P', '먼저 물어보는 게 기본이라고 본다', 4, 0, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 42 HOUR), INTERVAL 30 HOUR), INTERVAL 74 MINUTE)),
  (40, 3, 12, 'P', '먼저 물어보는 게 기본이라고 본다', 2, 3, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 42 HOUR), INTERVAL 30 HOUR), INTERVAL 81 MINUTE)),
  (41, 3, 4, 'P', '반복된 행동이라 원고 편', 10, 0, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 42 HOUR), INTERVAL 30 HOUR), INTERVAL 88 MINUTE)),
  (42, 3, 24, 'P', '원고 쪽 사정이 더 구체적이다', 6, 1, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 42 HOUR), INTERVAL 30 HOUR), INTERVAL 95 MINUTE)),
  (43, 3, 39, 'P', '먼저 물어보는 게 기본이라고 본다', 11, 2, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 42 HOUR), INTERVAL 30 HOUR), INTERVAL 102 MINUTE)),
  (44, 3, 25, 'P', '반복된 행동이라 원고 편', 8, 0, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 42 HOUR), INTERVAL 30 HOUR), INTERVAL 109 MINUTE)),
  (45, 3, 22, 'D', '피고가 이미 사과했다', 5, 0, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 42 HOUR), INTERVAL 30 HOUR), INTERVAL 116 MINUTE)),
  (46, 3, 14, 'D', '사전 합의를 따랐으니 피고 편', 2, 0, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 42 HOUR), INTERVAL 30 HOUR), INTERVAL 123 MINUTE)),
  (47, 3, 26, 'D', '피고에게 납득할 사정이 있었다', 9, 3, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 42 HOUR), INTERVAL 30 HOUR), INTERVAL 130 MINUTE)),
  (48, 3, 35, 'SETTLE', '서로 사정이 있으니 화해 권고', 3, 1, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 42 HOUR), INTERVAL 30 HOUR), INTERVAL 137 MINUTE)),
  (49, 3, 19, 'SETTLE', '규칙을 새로 정하는 게 답', 10, 0, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 42 HOUR), INTERVAL 30 HOUR), INTERVAL 144 MINUTE)),
  (50, 3, 41, 'SETTLE', '둘 다 조금씩 양보하면 될 일', 1, 0, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 42 HOUR), INTERVAL 30 HOUR), INTERVAL 151 MINUTE)),
  (51, 3, 28, 'SETTLE', '누가 이겨도 관계만 상한다', 7, 2, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 42 HOUR), INTERVAL 30 HOUR), INTERVAL 158 MINUTE)),
  (52, 3, 32, 'SETTLE', '누가 이겨도 관계만 상한다', 3, 2, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 42 HOUR), INTERVAL 30 HOUR), INTERVAL 165 MINUTE)),
  (53, 3, 20, 'SETTLE', '누가 이겨도 관계만 상한다', 1, 1, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 42 HOUR), INTERVAL 30 HOUR), INTERVAL 172 MINUTE)),
  (54, 3, 10, 'SETTLE', '반반 책임이라고 본다', 3, 0, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 42 HOUR), INTERVAL 30 HOUR), INTERVAL 179 MINUTE)),
  (55, 3, 9, 'SETTLE', '반반 책임이라고 본다', 2, 3, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 42 HOUR), INTERVAL 30 HOUR), INTERVAL 186 MINUTE)),
  (56, 3, 37, 'SETTLE', '둘 다 조금씩 양보하면 될 일', 9, 2, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 42 HOUR), INTERVAL 30 HOUR), INTERVAL 193 MINUTE)),
  (57, 4, 39, 'P', '원고 쪽 사정이 더 구체적이다', 8, 1, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 66 HOUR), INTERVAL 30 HOUR), INTERVAL 60 MINUTE)),
  (58, 4, 15, 'P', '먼저 물어보는 게 기본이라고 본다', 6, 1, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 66 HOUR), INTERVAL 30 HOUR), INTERVAL 67 MINUTE)),
  (59, 4, 14, 'P', '약속을 어긴 쪽 책임이 크다', 3, 3, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 66 HOUR), INTERVAL 30 HOUR), INTERVAL 74 MINUTE)),
  (60, 4, 26, 'P', '약속을 어긴 쪽 책임이 크다', 0, 2, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 66 HOUR), INTERVAL 30 HOUR), INTERVAL 81 MINUTE)),
  (61, 4, 31, 'P', '원고 쪽 사정이 더 구체적이다', 4, 3, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 66 HOUR), INTERVAL 30 HOUR), INTERVAL 88 MINUTE)),
  (62, 4, 36, 'P', '반복된 행동이라 원고 편', 0, 0, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 66 HOUR), INTERVAL 30 HOUR), INTERVAL 95 MINUTE)),
  (63, 4, 22, 'P', '약속을 어긴 쪽 책임이 크다', 5, 2, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 66 HOUR), INTERVAL 30 HOUR), INTERVAL 102 MINUTE)),
  (64, 4, 6, 'P', '약속을 어긴 쪽 책임이 크다', 0, 3, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 66 HOUR), INTERVAL 30 HOUR), INTERVAL 109 MINUTE)),
  (65, 4, 40, 'P', '반복된 행동이라 원고 편', 5, 0, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 66 HOUR), INTERVAL 30 HOUR), INTERVAL 116 MINUTE)),
  (66, 4, 10, 'P', '원고 쪽 사정이 더 구체적이다', 11, 3, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 66 HOUR), INTERVAL 30 HOUR), INTERVAL 123 MINUTE)),
  (67, 4, 4, 'P', '원고 쪽 사정이 더 구체적이다', 11, 3, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 66 HOUR), INTERVAL 30 HOUR), INTERVAL 130 MINUTE)),
  (68, 4, 32, 'D', '피고가 이미 사과했다', 6, 1, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 66 HOUR), INTERVAL 30 HOUR), INTERVAL 137 MINUTE)),
  (69, 4, 5, 'D', '피고가 이미 사과했다', 11, 1, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 66 HOUR), INTERVAL 30 HOUR), INTERVAL 144 MINUTE)),
  (70, 4, 20, 'D', '사전 합의를 따랐으니 피고 편', 4, 1, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 66 HOUR), INTERVAL 30 HOUR), INTERVAL 151 MINUTE)),
  (71, 4, 33, 'D', '이 정도는 서로 이해할 일', 8, 3, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 66 HOUR), INTERVAL 30 HOUR), INTERVAL 158 MINUTE)),
  (72, 4, 23, 'D', '사전 합의를 따랐으니 피고 편', 9, 0, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 66 HOUR), INTERVAL 30 HOUR), INTERVAL 165 MINUTE)),
  (73, 4, 8, 'SETTLE', '누가 이겨도 관계만 상한다', 1, 0, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 66 HOUR), INTERVAL 30 HOUR), INTERVAL 172 MINUTE)),
  (74, 4, 34, 'SETTLE', '서로 사정이 있으니 화해 권고', 5, 3, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 66 HOUR), INTERVAL 30 HOUR), INTERVAL 179 MINUTE)),
  (75, 5, 21, 'P', '반복된 행동이라 원고 편', 10, 2, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 66 HOUR), INTERVAL 30 HOUR), INTERVAL 60 MINUTE)),
  (76, 5, 4, 'P', '약속을 어긴 쪽 책임이 크다', 6, 0, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 66 HOUR), INTERVAL 30 HOUR), INTERVAL 67 MINUTE)),
  (77, 5, 38, 'P', '반복된 행동이라 원고 편', 9, 3, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 66 HOUR), INTERVAL 30 HOUR), INTERVAL 74 MINUTE)),
  (78, 5, 9, 'P', '원고가 손해를 본 게 분명하다', 10, 2, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 66 HOUR), INTERVAL 30 HOUR), INTERVAL 81 MINUTE)),
  (79, 5, 11, 'P', '약속을 어긴 쪽 책임이 크다', 10, 2, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 66 HOUR), INTERVAL 30 HOUR), INTERVAL 88 MINUTE)),
  (80, 5, 2, 'P', '원고가 손해를 본 게 분명하다', 7, 0, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 66 HOUR), INTERVAL 30 HOUR), INTERVAL 95 MINUTE)),
  (81, 5, 40, 'P', '원고가 손해를 본 게 분명하다', 5, 1, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 66 HOUR), INTERVAL 30 HOUR), INTERVAL 102 MINUTE)),
  (82, 5, 23, 'P', '원고가 손해를 본 게 분명하다', 6, 0, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 66 HOUR), INTERVAL 30 HOUR), INTERVAL 109 MINUTE)),
  (83, 5, 28, 'P', '먼저 물어보는 게 기본이라고 본다', 2, 2, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 66 HOUR), INTERVAL 30 HOUR), INTERVAL 116 MINUTE)),
  (84, 5, 12, 'P', '원고 쪽 사정이 더 구체적이다', 2, 0, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 66 HOUR), INTERVAL 30 HOUR), INTERVAL 123 MINUTE)),
  (85, 5, 24, 'D', '피고가 이미 사과했다', 7, 0, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 66 HOUR), INTERVAL 30 HOUR), INTERVAL 130 MINUTE)),
  (86, 5, 36, 'D', '원고가 너무 예민한 것 같다', 8, 2, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 66 HOUR), INTERVAL 30 HOUR), INTERVAL 137 MINUTE)),
  (87, 5, 35, 'D', '사전 합의를 따랐으니 피고 편', 1, 1, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 66 HOUR), INTERVAL 30 HOUR), INTERVAL 144 MINUTE)),
  (88, 5, 41, 'D', '피고가 이미 사과했다', 9, 2, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 66 HOUR), INTERVAL 30 HOUR), INTERVAL 151 MINUTE)),
  (89, 5, 3, 'D', '원고가 너무 예민한 것 같다', 0, 2, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 66 HOUR), INTERVAL 30 HOUR), INTERVAL 158 MINUTE)),
  (90, 5, 33, 'D', '사전 합의를 따랐으니 피고 편', 4, 2, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 66 HOUR), INTERVAL 30 HOUR), INTERVAL 165 MINUTE)),
  (91, 5, 25, 'SETTLE', '누가 이겨도 관계만 상한다', 5, 2, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 66 HOUR), INTERVAL 30 HOUR), INTERVAL 172 MINUTE)),
  (92, 5, 16, 'SETTLE', '둘 다 조금씩 양보하면 될 일', 5, 2, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 66 HOUR), INTERVAL 30 HOUR), INTERVAL 179 MINUTE)),
  (93, 5, 31, 'SETTLE', '누가 이겨도 관계만 상한다', 10, 2, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 66 HOUR), INTERVAL 30 HOUR), INTERVAL 186 MINUTE)),
  (94, 6, 11, 'P', '원고가 손해를 본 게 분명하다', 10, 1, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 90 HOUR), INTERVAL 30 HOUR), INTERVAL 60 MINUTE)),
  (95, 6, 28, 'P', '원고 쪽 사정이 더 구체적이다', 0, 3, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 90 HOUR), INTERVAL 30 HOUR), INTERVAL 67 MINUTE)),
  (96, 6, 7, 'P', '약속을 어긴 쪽 책임이 크다', 8, 2, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 90 HOUR), INTERVAL 30 HOUR), INTERVAL 74 MINUTE)),
  (97, 6, 13, 'P', '약속을 어긴 쪽 책임이 크다', 1, 2, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 90 HOUR), INTERVAL 30 HOUR), INTERVAL 81 MINUTE)),
  (98, 6, 8, 'P', '원고 쪽 사정이 더 구체적이다', 10, 1, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 90 HOUR), INTERVAL 30 HOUR), INTERVAL 88 MINUTE)),
  (99, 6, 31, 'P', '반복된 행동이라 원고 편', 6, 1, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 90 HOUR), INTERVAL 30 HOUR), INTERVAL 95 MINUTE)),
  (100, 6, 35, 'D', '사전 합의를 따랐으니 피고 편', 3, 0, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 90 HOUR), INTERVAL 30 HOUR), INTERVAL 102 MINUTE)),
  (101, 6, 12, 'D', '피고에게 납득할 사정이 있었다', 6, 2, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 90 HOUR), INTERVAL 30 HOUR), INTERVAL 109 MINUTE)),
  (102, 6, 29, 'D', '사전 합의를 따랐으니 피고 편', 6, 0, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 90 HOUR), INTERVAL 30 HOUR), INTERVAL 116 MINUTE)),
  (103, 6, 27, 'D', '원고가 너무 예민한 것 같다', 0, 1, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 90 HOUR), INTERVAL 30 HOUR), INTERVAL 123 MINUTE)),
  (104, 6, 21, 'D', '이 정도는 서로 이해할 일', 3, 1, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 90 HOUR), INTERVAL 30 HOUR), INTERVAL 130 MINUTE)),
  (105, 6, 4, 'D', '사전 합의를 따랐으니 피고 편', 6, 0, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 90 HOUR), INTERVAL 30 HOUR), INTERVAL 137 MINUTE)),
  (106, 6, 25, 'D', '피고가 이미 사과했다', 11, 2, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 90 HOUR), INTERVAL 30 HOUR), INTERVAL 144 MINUTE)),
  (107, 6, 17, 'D', '원고가 너무 예민한 것 같다', 6, 2, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 90 HOUR), INTERVAL 30 HOUR), INTERVAL 151 MINUTE)),
  (108, 6, 39, 'D', '피고에게 납득할 사정이 있었다', 8, 2, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 90 HOUR), INTERVAL 30 HOUR), INTERVAL 158 MINUTE)),
  (109, 6, 20, 'D', '원고가 너무 예민한 것 같다', 0, 0, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 90 HOUR), INTERVAL 30 HOUR), INTERVAL 165 MINUTE)),
  (110, 6, 22, 'SETTLE', '누가 이겨도 관계만 상한다', 2, 1, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 90 HOUR), INTERVAL 30 HOUR), INTERVAL 172 MINUTE)),
  (111, 6, 14, 'SETTLE', '둘 다 조금씩 양보하면 될 일', 3, 3, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 90 HOUR), INTERVAL 30 HOUR), INTERVAL 179 MINUTE)),
  (112, 6, 18, 'SETTLE', '누가 이겨도 관계만 상한다', 4, 1, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 90 HOUR), INTERVAL 30 HOUR), INTERVAL 186 MINUTE)),
  (113, 7, 27, 'P', '원고가 손해를 본 게 분명하다', 2, 1, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 90 HOUR), INTERVAL 30 HOUR), INTERVAL 60 MINUTE)),
  (114, 7, 34, 'P', '원고가 손해를 본 게 분명하다', 7, 1, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 90 HOUR), INTERVAL 30 HOUR), INTERVAL 67 MINUTE)),
  (115, 7, 16, 'P', '반복된 행동이라 원고 편', 11, 2, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 90 HOUR), INTERVAL 30 HOUR), INTERVAL 74 MINUTE)),
  (116, 7, 33, 'P', '반복된 행동이라 원고 편', 4, 0, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 90 HOUR), INTERVAL 30 HOUR), INTERVAL 81 MINUTE)),
  (117, 7, 3, 'P', '약속을 어긴 쪽 책임이 크다', 7, 1, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 90 HOUR), INTERVAL 30 HOUR), INTERVAL 88 MINUTE)),
  (118, 7, 29, 'D', '사전 합의를 따랐으니 피고 편', 4, 0, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 90 HOUR), INTERVAL 30 HOUR), INTERVAL 95 MINUTE)),
  (119, 7, 25, 'D', '이 정도는 서로 이해할 일', 10, 2, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 90 HOUR), INTERVAL 30 HOUR), INTERVAL 102 MINUTE)),
  (120, 7, 22, 'D', '피고가 이미 사과했다', 7, 1, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 90 HOUR), INTERVAL 30 HOUR), INTERVAL 109 MINUTE)),
  (121, 7, 8, 'D', '이 정도는 서로 이해할 일', 3, 1, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 90 HOUR), INTERVAL 30 HOUR), INTERVAL 116 MINUTE)),
  (122, 7, 24, 'SETTLE', '반반 책임이라고 본다', 9, 2, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 90 HOUR), INTERVAL 30 HOUR), INTERVAL 123 MINUTE)),
  (123, 7, 41, 'SETTLE', '둘 다 조금씩 양보하면 될 일', 1, 0, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 90 HOUR), INTERVAL 30 HOUR), INTERVAL 130 MINUTE)),
  (124, 7, 23, 'SETTLE', '규칙을 새로 정하는 게 답', 1, 0, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 90 HOUR), INTERVAL 30 HOUR), INTERVAL 137 MINUTE)),
  (125, 7, 30, 'SETTLE', '반반 책임이라고 본다', 0, 0, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 90 HOUR), INTERVAL 30 HOUR), INTERVAL 144 MINUTE)),
  (126, 7, 12, 'SETTLE', '둘 다 조금씩 양보하면 될 일', 4, 2, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 90 HOUR), INTERVAL 30 HOUR), INTERVAL 151 MINUTE)),
  (127, 7, 11, 'SETTLE', '반반 책임이라고 본다', 1, 1, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 90 HOUR), INTERVAL 30 HOUR), INTERVAL 158 MINUTE)),
  (128, 7, 31, 'SETTLE', '반반 책임이라고 본다', 8, 1, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 90 HOUR), INTERVAL 30 HOUR), INTERVAL 165 MINUTE)),
  (129, 7, 4, 'SETTLE', '반반 책임이라고 본다', 2, 0, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 90 HOUR), INTERVAL 30 HOUR), INTERVAL 172 MINUTE)),
  (130, 7, 37, 'SETTLE', '서로 사정이 있으니 화해 권고', 8, 2, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 90 HOUR), INTERVAL 30 HOUR), INTERVAL 179 MINUTE)),
  (131, 7, 5, 'SETTLE', '규칙을 새로 정하는 게 답', 3, 3, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 90 HOUR), INTERVAL 30 HOUR), INTERVAL 186 MINUTE)),
  (132, 8, 17, 'P', '먼저 물어보는 게 기본이라고 본다', 8, 0, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 114 HOUR), INTERVAL 30 HOUR), INTERVAL 60 MINUTE)),
  (133, 8, 19, 'P', '약속을 어긴 쪽 책임이 크다', 5, 1, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 114 HOUR), INTERVAL 30 HOUR), INTERVAL 67 MINUTE)),
  (134, 8, 30, 'P', '약속을 어긴 쪽 책임이 크다', 4, 0, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 114 HOUR), INTERVAL 30 HOUR), INTERVAL 74 MINUTE)),
  (135, 8, 39, 'P', '원고가 손해를 본 게 분명하다', 11, 3, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 114 HOUR), INTERVAL 30 HOUR), INTERVAL 81 MINUTE)),
  (136, 8, 31, 'P', '약속을 어긴 쪽 책임이 크다', 1, 1, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 114 HOUR), INTERVAL 30 HOUR), INTERVAL 88 MINUTE)),
  (137, 8, 13, 'P', '원고가 손해를 본 게 분명하다', 3, 0, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 114 HOUR), INTERVAL 30 HOUR), INTERVAL 95 MINUTE)),
  (138, 8, 2, 'D', '이 정도는 서로 이해할 일', 2, 2, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 114 HOUR), INTERVAL 30 HOUR), INTERVAL 102 MINUTE)),
  (139, 8, 34, 'D', '피고가 이미 사과했다', 11, 0, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 114 HOUR), INTERVAL 30 HOUR), INTERVAL 109 MINUTE)),
  (140, 8, 36, 'D', '사전 합의를 따랐으니 피고 편', 5, 1, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 114 HOUR), INTERVAL 30 HOUR), INTERVAL 116 MINUTE)),
  (141, 8, 4, 'D', '이 정도는 서로 이해할 일', 7, 0, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 114 HOUR), INTERVAL 30 HOUR), INTERVAL 123 MINUTE)),
  (142, 8, 40, 'D', '피고가 이미 사과했다', 0, 3, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 114 HOUR), INTERVAL 30 HOUR), INTERVAL 130 MINUTE)),
  (143, 8, 33, 'SETTLE', '서로 사정이 있으니 화해 권고', 6, 1, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 114 HOUR), INTERVAL 30 HOUR), INTERVAL 137 MINUTE)),
  (144, 8, 23, 'SETTLE', '누가 이겨도 관계만 상한다', 10, 0, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 114 HOUR), INTERVAL 30 HOUR), INTERVAL 144 MINUTE)),
  (145, 8, 15, 'SETTLE', '서로 사정이 있으니 화해 권고', 4, 2, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 114 HOUR), INTERVAL 30 HOUR), INTERVAL 151 MINUTE)),
  (146, 8, 7, 'SETTLE', '규칙을 새로 정하는 게 답', 0, 2, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 114 HOUR), INTERVAL 30 HOUR), INTERVAL 158 MINUTE)),
  (147, 8, 10, 'SETTLE', '둘 다 조금씩 양보하면 될 일', 1, 1, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 114 HOUR), INTERVAL 30 HOUR), INTERVAL 165 MINUTE)),
  (148, 8, 37, 'SETTLE', '둘 다 조금씩 양보하면 될 일', 8, 2, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 114 HOUR), INTERVAL 30 HOUR), INTERVAL 172 MINUTE)),
  (149, 8, 9, 'SETTLE', '서로 사정이 있으니 화해 권고', 7, 0, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 114 HOUR), INTERVAL 30 HOUR), INTERVAL 179 MINUTE)),
  (150, 8, 3, 'SETTLE', '둘 다 조금씩 양보하면 될 일', 7, 3, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 114 HOUR), INTERVAL 30 HOUR), INTERVAL 186 MINUTE)),
  (151, 8, 8, 'SETTLE', '누가 이겨도 관계만 상한다', 5, 2, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 114 HOUR), INTERVAL 30 HOUR), INTERVAL 193 MINUTE)),
  (152, 9, 25, 'P', '먼저 물어보는 게 기본이라고 본다', 8, 2, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 114 HOUR), INTERVAL 30 HOUR), INTERVAL 60 MINUTE)),
  (153, 9, 36, 'P', '원고가 손해를 본 게 분명하다', 4, 2, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 114 HOUR), INTERVAL 30 HOUR), INTERVAL 67 MINUTE)),
  (154, 9, 4, 'P', '반복된 행동이라 원고 편', 7, 1, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 114 HOUR), INTERVAL 30 HOUR), INTERVAL 74 MINUTE)),
  (155, 9, 6, 'P', '약속을 어긴 쪽 책임이 크다', 10, 3, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 114 HOUR), INTERVAL 30 HOUR), INTERVAL 81 MINUTE)),
  (156, 9, 37, 'P', '원고가 손해를 본 게 분명하다', 6, 0, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 114 HOUR), INTERVAL 30 HOUR), INTERVAL 88 MINUTE)),
  (157, 9, 22, 'P', '반복된 행동이라 원고 편', 7, 1, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 114 HOUR), INTERVAL 30 HOUR), INTERVAL 95 MINUTE)),
  (158, 9, 41, 'P', '원고가 손해를 본 게 분명하다', 1, 2, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 114 HOUR), INTERVAL 30 HOUR), INTERVAL 102 MINUTE)),
  (159, 9, 8, 'P', '약속을 어긴 쪽 책임이 크다', 10, 1, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 114 HOUR), INTERVAL 30 HOUR), INTERVAL 109 MINUTE)),
  (160, 9, 7, 'P', '먼저 물어보는 게 기본이라고 본다', 8, 0, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 114 HOUR), INTERVAL 30 HOUR), INTERVAL 116 MINUTE)),
  (161, 9, 3, 'P', '반복된 행동이라 원고 편', 6, 2, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 114 HOUR), INTERVAL 30 HOUR), INTERVAL 123 MINUTE)),
  (162, 9, 35, 'P', '반복된 행동이라 원고 편', 1, 2, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 114 HOUR), INTERVAL 30 HOUR), INTERVAL 130 MINUTE)),
  (163, 9, 27, 'P', '반복된 행동이라 원고 편', 4, 0, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 114 HOUR), INTERVAL 30 HOUR), INTERVAL 137 MINUTE)),
  (164, 9, 19, 'P', '약속을 어긴 쪽 책임이 크다', 11, 0, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 114 HOUR), INTERVAL 30 HOUR), INTERVAL 144 MINUTE)),
  (165, 9, 29, 'P', '약속을 어긴 쪽 책임이 크다', 10, 0, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 114 HOUR), INTERVAL 30 HOUR), INTERVAL 151 MINUTE)),
  (166, 9, 39, 'P', '약속을 어긴 쪽 책임이 크다', 11, 3, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 114 HOUR), INTERVAL 30 HOUR), INTERVAL 158 MINUTE)),
  (167, 9, 31, 'D', '이 정도는 서로 이해할 일', 3, 1, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 114 HOUR), INTERVAL 30 HOUR), INTERVAL 165 MINUTE)),
  (168, 9, 30, 'D', '피고가 이미 사과했다', 4, 1, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 114 HOUR), INTERVAL 30 HOUR), INTERVAL 172 MINUTE)),
  (169, 9, 14, 'SETTLE', '규칙을 새로 정하는 게 답', 1, 3, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 114 HOUR), INTERVAL 30 HOUR), INTERVAL 179 MINUTE)),
  (170, 10, 37, 'P', '먼저 물어보는 게 기본이라고 본다', 1, 1, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 138 HOUR), INTERVAL 30 HOUR), INTERVAL 60 MINUTE)),
  (171, 10, 21, 'P', '원고 쪽 사정이 더 구체적이다', 8, 0, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 138 HOUR), INTERVAL 30 HOUR), INTERVAL 67 MINUTE)),
  (172, 10, 29, 'P', '반복된 행동이라 원고 편', 0, 0, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 138 HOUR), INTERVAL 30 HOUR), INTERVAL 74 MINUTE)),
  (173, 10, 22, 'P', '원고가 손해를 본 게 분명하다', 5, 2, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 138 HOUR), INTERVAL 30 HOUR), INTERVAL 81 MINUTE)),
  (174, 10, 28, 'P', '먼저 물어보는 게 기본이라고 본다', 5, 2, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 138 HOUR), INTERVAL 30 HOUR), INTERVAL 88 MINUTE)),
  (175, 10, 5, 'P', '원고 쪽 사정이 더 구체적이다', 0, 2, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 138 HOUR), INTERVAL 30 HOUR), INTERVAL 95 MINUTE)),
  (176, 10, 11, 'P', '약속을 어긴 쪽 책임이 크다', 3, 0, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 138 HOUR), INTERVAL 30 HOUR), INTERVAL 102 MINUTE)),
  (177, 10, 10, 'P', '원고 쪽 사정이 더 구체적이다', 10, 1, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 138 HOUR), INTERVAL 30 HOUR), INTERVAL 109 MINUTE)),
  (178, 10, 16, 'P', '원고가 손해를 본 게 분명하다', 0, 1, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 138 HOUR), INTERVAL 30 HOUR), INTERVAL 116 MINUTE)),
  (179, 10, 31, 'D', '원고가 너무 예민한 것 같다', 5, 0, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 138 HOUR), INTERVAL 30 HOUR), INTERVAL 123 MINUTE)),
  (180, 10, 9, 'D', '원고가 너무 예민한 것 같다', 7, 3, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 138 HOUR), INTERVAL 30 HOUR), INTERVAL 130 MINUTE)),
  (181, 10, 8, 'D', '원고가 너무 예민한 것 같다', 11, 1, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 138 HOUR), INTERVAL 30 HOUR), INTERVAL 137 MINUTE)),
  (182, 10, 18, 'D', '원고가 너무 예민한 것 같다', 3, 0, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 138 HOUR), INTERVAL 30 HOUR), INTERVAL 144 MINUTE)),
  (183, 10, 27, 'SETTLE', '서로 사정이 있으니 화해 권고', 5, 0, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 138 HOUR), INTERVAL 30 HOUR), INTERVAL 151 MINUTE)),
  (184, 10, 7, 'SETTLE', '누가 이겨도 관계만 상한다', 10, 1, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 138 HOUR), INTERVAL 30 HOUR), INTERVAL 158 MINUTE)),
  (185, 10, 34, 'SETTLE', '규칙을 새로 정하는 게 답', 11, 1, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 138 HOUR), INTERVAL 30 HOUR), INTERVAL 165 MINUTE)),
  (186, 10, 26, 'SETTLE', '누가 이겨도 관계만 상한다', 8, 0, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 138 HOUR), INTERVAL 30 HOUR), INTERVAL 172 MINUTE)),
  (187, 10, 30, 'SETTLE', '둘 다 조금씩 양보하면 될 일', 4, 2, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 138 HOUR), INTERVAL 30 HOUR), INTERVAL 179 MINUTE)),
  (188, 10, 17, 'SETTLE', '규칙을 새로 정하는 게 답', 7, 3, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 138 HOUR), INTERVAL 30 HOUR), INTERVAL 186 MINUTE)),
  (189, 10, 35, 'SETTLE', '누가 이겨도 관계만 상한다', 2, 0, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 138 HOUR), INTERVAL 30 HOUR), INTERVAL 193 MINUTE)),
  (190, 11, 18, 'P', '약속을 어긴 쪽 책임이 크다', 7, 0, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 138 HOUR), INTERVAL 30 HOUR), INTERVAL 60 MINUTE)),
  (191, 11, 14, 'P', '반복된 행동이라 원고 편', 8, 1, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 138 HOUR), INTERVAL 30 HOUR), INTERVAL 67 MINUTE)),
  (192, 11, 9, 'P', '반복된 행동이라 원고 편', 10, 2, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 138 HOUR), INTERVAL 30 HOUR), INTERVAL 74 MINUTE)),
  (193, 11, 17, 'P', '먼저 물어보는 게 기본이라고 본다', 7, 0, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 138 HOUR), INTERVAL 30 HOUR), INTERVAL 81 MINUTE)),
  (194, 11, 26, 'P', '반복된 행동이라 원고 편', 4, 3, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 138 HOUR), INTERVAL 30 HOUR), INTERVAL 88 MINUTE)),
  (195, 11, 5, 'D', '피고에게 납득할 사정이 있었다', 0, 2, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 138 HOUR), INTERVAL 30 HOUR), INTERVAL 95 MINUTE)),
  (196, 11, 6, 'D', '피고가 이미 사과했다', 6, 3, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 138 HOUR), INTERVAL 30 HOUR), INTERVAL 102 MINUTE)),
  (197, 11, 33, 'D', '이 정도는 서로 이해할 일', 5, 0, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 138 HOUR), INTERVAL 30 HOUR), INTERVAL 109 MINUTE)),
  (198, 11, 10, 'D', '원고가 너무 예민한 것 같다', 10, 2, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 138 HOUR), INTERVAL 30 HOUR), INTERVAL 116 MINUTE)),
  (199, 11, 4, 'D', '사전 합의를 따랐으니 피고 편', 6, 1, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 138 HOUR), INTERVAL 30 HOUR), INTERVAL 123 MINUTE)),
  (200, 11, 2, 'D', '원고가 너무 예민한 것 같다', 9, 2, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 138 HOUR), INTERVAL 30 HOUR), INTERVAL 130 MINUTE)),
  (201, 11, 21, 'D', '피고가 이미 사과했다', 5, 0, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 138 HOUR), INTERVAL 30 HOUR), INTERVAL 137 MINUTE)),
  (202, 11, 35, 'D', '피고가 이미 사과했다', 4, 0, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 138 HOUR), INTERVAL 30 HOUR), INTERVAL 144 MINUTE)),
  (203, 11, 8, 'D', '이 정도는 서로 이해할 일', 6, 0, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 138 HOUR), INTERVAL 30 HOUR), INTERVAL 151 MINUTE)),
  (204, 11, 29, 'D', '원고가 너무 예민한 것 같다', 9, 2, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 138 HOUR), INTERVAL 30 HOUR), INTERVAL 158 MINUTE)),
  (205, 11, 37, 'D', '피고가 이미 사과했다', 3, 2, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 138 HOUR), INTERVAL 30 HOUR), INTERVAL 165 MINUTE)),
  (206, 11, 12, 'SETTLE', '누가 이겨도 관계만 상한다', 7, 3, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 138 HOUR), INTERVAL 30 HOUR), INTERVAL 172 MINUTE)),
  (207, 11, 11, 'SETTLE', '규칙을 새로 정하는 게 답', 7, 3, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 138 HOUR), INTERVAL 30 HOUR), INTERVAL 179 MINUTE)),
  (208, 12, 30, 'P', '반복된 행동이라 원고 편', 2, 0, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 162 HOUR), INTERVAL 30 HOUR), INTERVAL 60 MINUTE)),
  (209, 12, 25, 'P', '원고가 손해를 본 게 분명하다', 1, 1, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 162 HOUR), INTERVAL 30 HOUR), INTERVAL 67 MINUTE)),
  (210, 12, 39, 'P', '먼저 물어보는 게 기본이라고 본다', 6, 3, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 162 HOUR), INTERVAL 30 HOUR), INTERVAL 74 MINUTE)),
  (211, 12, 2, 'P', '먼저 물어보는 게 기본이라고 본다', 0, 2, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 162 HOUR), INTERVAL 30 HOUR), INTERVAL 81 MINUTE)),
  (212, 12, 38, 'P', '약속을 어긴 쪽 책임이 크다', 11, 3, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 162 HOUR), INTERVAL 30 HOUR), INTERVAL 88 MINUTE)),
  (213, 12, 6, 'P', '원고 쪽 사정이 더 구체적이다', 6, 0, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 162 HOUR), INTERVAL 30 HOUR), INTERVAL 95 MINUTE)),
  (214, 12, 7, 'P', '원고 쪽 사정이 더 구체적이다', 0, 0, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 162 HOUR), INTERVAL 30 HOUR), INTERVAL 102 MINUTE)),
  (215, 12, 22, 'P', '원고 쪽 사정이 더 구체적이다', 5, 3, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 162 HOUR), INTERVAL 30 HOUR), INTERVAL 109 MINUTE)),
  (216, 12, 29, 'P', '약속을 어긴 쪽 책임이 크다', 8, 0, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 162 HOUR), INTERVAL 30 HOUR), INTERVAL 116 MINUTE)),
  (217, 12, 12, 'D', '사전 합의를 따랐으니 피고 편', 11, 3, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 162 HOUR), INTERVAL 30 HOUR), INTERVAL 123 MINUTE)),
  (218, 12, 40, 'D', '원고가 너무 예민한 것 같다', 0, 0, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 162 HOUR), INTERVAL 30 HOUR), INTERVAL 130 MINUTE)),
  (219, 12, 37, 'D', '사전 합의를 따랐으니 피고 편', 11, 2, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 162 HOUR), INTERVAL 30 HOUR), INTERVAL 137 MINUTE)),
  (220, 12, 3, 'D', '피고에게 납득할 사정이 있었다', 3, 1, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 162 HOUR), INTERVAL 30 HOUR), INTERVAL 144 MINUTE)),
  (221, 12, 16, 'D', '이 정도는 서로 이해할 일', 6, 2, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 162 HOUR), INTERVAL 30 HOUR), INTERVAL 151 MINUTE)),
  (222, 12, 34, 'D', '이 정도는 서로 이해할 일', 11, 0, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 162 HOUR), INTERVAL 30 HOUR), INTERVAL 158 MINUTE)),
  (223, 12, 35, 'SETTLE', '서로 사정이 있으니 화해 권고', 5, 1, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 162 HOUR), INTERVAL 30 HOUR), INTERVAL 165 MINUTE)),
  (224, 12, 26, 'SETTLE', '누가 이겨도 관계만 상한다', 1, 0, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 162 HOUR), INTERVAL 30 HOUR), INTERVAL 172 MINUTE)),
  (225, 12, 5, 'SETTLE', '둘 다 조금씩 양보하면 될 일', 6, 2, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 162 HOUR), INTERVAL 30 HOUR), INTERVAL 179 MINUTE)),
  (226, 13, 26, 'P', '약속을 어긴 쪽 책임이 크다', 11, 3, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -102 HOUR), INTERVAL 30 HOUR), INTERVAL 60 MINUTE)),
  (227, 13, 35, 'P', '약속을 어긴 쪽 책임이 크다', 11, 2, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -102 HOUR), INTERVAL 30 HOUR), INTERVAL 67 MINUTE)),
  (228, 13, 10, 'P', '원고가 손해를 본 게 분명하다', 3, 1, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -102 HOUR), INTERVAL 30 HOUR), INTERVAL 74 MINUTE)),
  (229, 13, 29, 'P', '원고 쪽 사정이 더 구체적이다', 1, 2, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -102 HOUR), INTERVAL 30 HOUR), INTERVAL 81 MINUTE)),
  (230, 13, 38, 'P', '먼저 물어보는 게 기본이라고 본다', 5, 1, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -102 HOUR), INTERVAL 30 HOUR), INTERVAL 88 MINUTE)),
  (231, 13, 33, 'P', '약속을 어긴 쪽 책임이 크다', 8, 0, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -102 HOUR), INTERVAL 30 HOUR), INTERVAL 95 MINUTE)),
  (232, 13, 22, 'P', '반복된 행동이라 원고 편', 3, 2, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -102 HOUR), INTERVAL 30 HOUR), INTERVAL 102 MINUTE)),
  (233, 13, 21, 'P', '반복된 행동이라 원고 편', 1, 2, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -102 HOUR), INTERVAL 30 HOUR), INTERVAL 109 MINUTE)),
  (234, 13, 12, 'P', '원고 쪽 사정이 더 구체적이다', 6, 1, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -102 HOUR), INTERVAL 30 HOUR), INTERVAL 116 MINUTE)),
  (235, 13, 27, 'P', '약속을 어긴 쪽 책임이 크다', 4, 1, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -102 HOUR), INTERVAL 30 HOUR), INTERVAL 123 MINUTE)),
  (236, 13, 36, 'D', '피고에게 납득할 사정이 있었다', 11, 0, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -102 HOUR), INTERVAL 30 HOUR), INTERVAL 130 MINUTE)),
  (237, 13, 13, 'D', '피고가 이미 사과했다', 8, 1, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -102 HOUR), INTERVAL 30 HOUR), INTERVAL 137 MINUTE)),
  (238, 13, 14, 'D', '피고가 이미 사과했다', 4, 0, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -102 HOUR), INTERVAL 30 HOUR), INTERVAL 144 MINUTE)),
  (239, 13, 9, 'D', '피고가 이미 사과했다', 0, 0, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -102 HOUR), INTERVAL 30 HOUR), INTERVAL 151 MINUTE)),
  (240, 13, 16, 'D', '피고가 이미 사과했다', 2, 1, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -102 HOUR), INTERVAL 30 HOUR), INTERVAL 158 MINUTE)),
  (241, 13, 34, 'SETTLE', '반반 책임이라고 본다', 8, 0, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -102 HOUR), INTERVAL 30 HOUR), INTERVAL 165 MINUTE)),
  (242, 13, 41, 'SETTLE', '서로 사정이 있으니 화해 권고', 0, 0, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -102 HOUR), INTERVAL 30 HOUR), INTERVAL 172 MINUTE)),
  (243, 13, 4, 'SETTLE', '누가 이겨도 관계만 상한다', 8, 1, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -102 HOUR), INTERVAL 30 HOUR), INTERVAL 179 MINUTE)),
  (244, 14, 6, 'P', '먼저 물어보는 게 기본이라고 본다', 5, 0, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -126 HOUR), INTERVAL 30 HOUR), INTERVAL 60 MINUTE)),
  (245, 14, 21, 'P', '약속을 어긴 쪽 책임이 크다', 11, 1, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -126 HOUR), INTERVAL 30 HOUR), INTERVAL 67 MINUTE)),
  (246, 14, 19, 'P', '약속을 어긴 쪽 책임이 크다', 6, 1, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -126 HOUR), INTERVAL 30 HOUR), INTERVAL 74 MINUTE)),
  (247, 14, 40, 'P', '원고 쪽 사정이 더 구체적이다', 4, 3, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -126 HOUR), INTERVAL 30 HOUR), INTERVAL 81 MINUTE)),
  (248, 14, 22, 'P', '약속을 어긴 쪽 책임이 크다', 9, 1, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -126 HOUR), INTERVAL 30 HOUR), INTERVAL 88 MINUTE)),
  (249, 14, 16, 'P', '먼저 물어보는 게 기본이라고 본다', 0, 2, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -126 HOUR), INTERVAL 30 HOUR), INTERVAL 95 MINUTE)),
  (250, 14, 10, 'D', '피고에게 납득할 사정이 있었다', 3, 0, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -126 HOUR), INTERVAL 30 HOUR), INTERVAL 102 MINUTE)),
  (251, 14, 5, 'D', '원고가 너무 예민한 것 같다', 9, 1, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -126 HOUR), INTERVAL 30 HOUR), INTERVAL 109 MINUTE)),
  (252, 14, 3, 'D', '피고가 이미 사과했다', 11, 1, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -126 HOUR), INTERVAL 30 HOUR), INTERVAL 116 MINUTE)),
  (253, 14, 13, 'D', '사전 합의를 따랐으니 피고 편', 4, 1, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -126 HOUR), INTERVAL 30 HOUR), INTERVAL 123 MINUTE)),
  (254, 14, 2, 'SETTLE', '누가 이겨도 관계만 상한다', 2, 3, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -126 HOUR), INTERVAL 30 HOUR), INTERVAL 130 MINUTE)),
  (255, 14, 7, 'SETTLE', '둘 다 조금씩 양보하면 될 일', 1, 0, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -126 HOUR), INTERVAL 30 HOUR), INTERVAL 137 MINUTE)),
  (256, 14, 12, 'SETTLE', '규칙을 새로 정하는 게 답', 4, 3, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -126 HOUR), INTERVAL 30 HOUR), INTERVAL 144 MINUTE)),
  (257, 14, 20, 'SETTLE', '규칙을 새로 정하는 게 답', 5, 3, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -126 HOUR), INTERVAL 30 HOUR), INTERVAL 151 MINUTE)),
  (258, 14, 23, 'SETTLE', '반반 책임이라고 본다', 1, 0, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -126 HOUR), INTERVAL 30 HOUR), INTERVAL 158 MINUTE)),
  (259, 14, 33, 'SETTLE', '반반 책임이라고 본다', 3, 3, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -126 HOUR), INTERVAL 30 HOUR), INTERVAL 165 MINUTE)),
  (260, 14, 26, 'SETTLE', '둘 다 조금씩 양보하면 될 일', 3, 3, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -126 HOUR), INTERVAL 30 HOUR), INTERVAL 172 MINUTE)),
  (261, 14, 41, 'SETTLE', '규칙을 새로 정하는 게 답', 8, 1, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -126 HOUR), INTERVAL 30 HOUR), INTERVAL 179 MINUTE)),
  (262, 15, 39, 'P', '원고가 손해를 본 게 분명하다', 1, 1, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -198 HOUR), INTERVAL 30 HOUR), INTERVAL 60 MINUTE)),
  (263, 15, 10, 'P', '원고 쪽 사정이 더 구체적이다', 4, 0, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -198 HOUR), INTERVAL 30 HOUR), INTERVAL 67 MINUTE)),
  (264, 15, 33, 'P', '먼저 물어보는 게 기본이라고 본다', 7, 2, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -198 HOUR), INTERVAL 30 HOUR), INTERVAL 74 MINUTE)),
  (265, 15, 17, 'P', '원고가 손해를 본 게 분명하다', 1, 0, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -198 HOUR), INTERVAL 30 HOUR), INTERVAL 81 MINUTE)),
  (266, 15, 32, 'P', '원고 쪽 사정이 더 구체적이다', 10, 2, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -198 HOUR), INTERVAL 30 HOUR), INTERVAL 88 MINUTE)),
  (267, 15, 23, 'P', '원고 쪽 사정이 더 구체적이다', 5, 1, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -198 HOUR), INTERVAL 30 HOUR), INTERVAL 95 MINUTE)),
  (268, 15, 36, 'P', '반복된 행동이라 원고 편', 10, 0, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -198 HOUR), INTERVAL 30 HOUR), INTERVAL 102 MINUTE)),
  (269, 15, 25, 'P', '원고 쪽 사정이 더 구체적이다', 4, 1, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -198 HOUR), INTERVAL 30 HOUR), INTERVAL 109 MINUTE)),
  (270, 15, 11, 'P', '원고가 손해를 본 게 분명하다', 4, 2, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -198 HOUR), INTERVAL 30 HOUR), INTERVAL 116 MINUTE)),
  (271, 15, 21, 'P', '원고 쪽 사정이 더 구체적이다', 7, 3, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -198 HOUR), INTERVAL 30 HOUR), INTERVAL 123 MINUTE)),
  (272, 15, 22, 'P', '반복된 행동이라 원고 편', 7, 2, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -198 HOUR), INTERVAL 30 HOUR), INTERVAL 130 MINUTE)),
  (273, 15, 26, 'D', '피고가 이미 사과했다', 11, 2, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -198 HOUR), INTERVAL 30 HOUR), INTERVAL 137 MINUTE)),
  (274, 15, 38, 'D', '피고가 이미 사과했다', 3, 3, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -198 HOUR), INTERVAL 30 HOUR), INTERVAL 144 MINUTE)),
  (275, 15, 12, 'D', '이 정도는 서로 이해할 일', 11, 0, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -198 HOUR), INTERVAL 30 HOUR), INTERVAL 151 MINUTE)),
  (276, 15, 34, 'D', '이 정도는 서로 이해할 일', 5, 1, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -198 HOUR), INTERVAL 30 HOUR), INTERVAL 158 MINUTE)),
  (277, 15, 40, 'D', '이 정도는 서로 이해할 일', 6, 2, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -198 HOUR), INTERVAL 30 HOUR), INTERVAL 165 MINUTE)),
  (278, 15, 41, 'D', '이 정도는 서로 이해할 일', 1, 3, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -198 HOUR), INTERVAL 30 HOUR), INTERVAL 172 MINUTE)),
  (279, 15, 37, 'SETTLE', '둘 다 조금씩 양보하면 될 일', 11, 2, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -198 HOUR), INTERVAL 30 HOUR), INTERVAL 179 MINUTE)),
  (280, 15, 6, 'SETTLE', '규칙을 새로 정하는 게 답', 8, 2, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -198 HOUR), INTERVAL 30 HOUR), INTERVAL 186 MINUTE)),
  (281, 16, 28, 'P', '반복된 행동이라 원고 편', 9, 2, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -270 HOUR), INTERVAL 30 HOUR), INTERVAL 60 MINUTE)),
  (282, 16, 3, 'P', '먼저 물어보는 게 기본이라고 본다', 6, 0, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -270 HOUR), INTERVAL 30 HOUR), INTERVAL 67 MINUTE)),
  (283, 16, 8, 'P', '원고가 손해를 본 게 분명하다', 1, 1, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -270 HOUR), INTERVAL 30 HOUR), INTERVAL 74 MINUTE)),
  (284, 16, 32, 'P', '원고가 손해를 본 게 분명하다', 8, 2, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -270 HOUR), INTERVAL 30 HOUR), INTERVAL 81 MINUTE)),
  (285, 16, 34, 'P', '반복된 행동이라 원고 편', 10, 1, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -270 HOUR), INTERVAL 30 HOUR), INTERVAL 88 MINUTE)),
  (286, 16, 33, 'P', '반복된 행동이라 원고 편', 7, 0, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -270 HOUR), INTERVAL 30 HOUR), INTERVAL 95 MINUTE)),
  (287, 16, 26, 'P', '반복된 행동이라 원고 편', 10, 3, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -270 HOUR), INTERVAL 30 HOUR), INTERVAL 102 MINUTE)),
  (288, 16, 14, 'P', '반복된 행동이라 원고 편', 1, 1, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -270 HOUR), INTERVAL 30 HOUR), INTERVAL 109 MINUTE)),
  (289, 16, 20, 'P', '먼저 물어보는 게 기본이라고 본다', 10, 3, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -270 HOUR), INTERVAL 30 HOUR), INTERVAL 116 MINUTE)),
  (290, 16, 6, 'P', '원고가 손해를 본 게 분명하다', 10, 3, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -270 HOUR), INTERVAL 30 HOUR), INTERVAL 123 MINUTE)),
  (291, 16, 40, 'P', '먼저 물어보는 게 기본이라고 본다', 0, 2, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -270 HOUR), INTERVAL 30 HOUR), INTERVAL 130 MINUTE)),
  (292, 16, 21, 'P', '약속을 어긴 쪽 책임이 크다', 10, 0, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -270 HOUR), INTERVAL 30 HOUR), INTERVAL 137 MINUTE)),
  (293, 16, 10, 'D', '피고가 이미 사과했다', 4, 2, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -270 HOUR), INTERVAL 30 HOUR), INTERVAL 144 MINUTE)),
  (294, 16, 24, 'D', '피고가 이미 사과했다', 9, 3, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -270 HOUR), INTERVAL 30 HOUR), INTERVAL 151 MINUTE)),
  (295, 16, 5, 'D', '피고에게 납득할 사정이 있었다', 6, 0, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -270 HOUR), INTERVAL 30 HOUR), INTERVAL 158 MINUTE)),
  (296, 16, 25, 'D', '원고가 너무 예민한 것 같다', 10, 1, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -270 HOUR), INTERVAL 30 HOUR), INTERVAL 165 MINUTE)),
  (297, 16, 17, 'D', '사전 합의를 따랐으니 피고 편', 6, 0, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -270 HOUR), INTERVAL 30 HOUR), INTERVAL 172 MINUTE)),
  (298, 16, 18, 'SETTLE', '규칙을 새로 정하는 게 답', 4, 1, 0, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -270 HOUR), INTERVAL 30 HOUR), INTERVAL 179 MINUTE)),
  (299, 17, 41, 'P', '원고 쪽 사정이 더 구체적이다', 1, 0, 0, DATE_ADD(DATE_SUB(NOW(), INTERVAL 26 HOUR), INTERVAL 60 MINUTE)),
  (300, 17, 38, 'P', '원고 쪽 사정이 더 구체적이다', 3, 2, 0, DATE_ADD(DATE_SUB(NOW(), INTERVAL 26 HOUR), INTERVAL 67 MINUTE)),
  (301, 17, 11, 'P', '반복된 행동이라 원고 편', 6, 3, 0, DATE_ADD(DATE_SUB(NOW(), INTERVAL 26 HOUR), INTERVAL 74 MINUTE)),
  (302, 17, 31, 'P', '먼저 물어보는 게 기본이라고 본다', 1, 0, 0, DATE_ADD(DATE_SUB(NOW(), INTERVAL 26 HOUR), INTERVAL 81 MINUTE)),
  (303, 17, 9, 'P', '원고 쪽 사정이 더 구체적이다', 3, 3, 0, DATE_ADD(DATE_SUB(NOW(), INTERVAL 26 HOUR), INTERVAL 88 MINUTE)),
  (304, 17, 24, 'P', '약속을 어긴 쪽 책임이 크다', 9, 1, 0, DATE_ADD(DATE_SUB(NOW(), INTERVAL 26 HOUR), INTERVAL 95 MINUTE)),
  (305, 17, 3, 'P', '약속을 어긴 쪽 책임이 크다', 0, 0, 0, DATE_ADD(DATE_SUB(NOW(), INTERVAL 26 HOUR), INTERVAL 102 MINUTE)),
  (306, 17, 27, 'D', '이 정도는 서로 이해할 일', 4, 1, 0, DATE_ADD(DATE_SUB(NOW(), INTERVAL 26 HOUR), INTERVAL 109 MINUTE)),
  (307, 17, 18, 'D', '피고가 이미 사과했다', 9, 3, 0, DATE_ADD(DATE_SUB(NOW(), INTERVAL 26 HOUR), INTERVAL 116 MINUTE)),
  (308, 17, 20, 'D', '사전 합의를 따랐으니 피고 편', 5, 1, 0, DATE_ADD(DATE_SUB(NOW(), INTERVAL 26 HOUR), INTERVAL 123 MINUTE)),
  (309, 17, 6, 'D', '피고가 이미 사과했다', 1, 0, 0, DATE_ADD(DATE_SUB(NOW(), INTERVAL 26 HOUR), INTERVAL 130 MINUTE)),
  (310, 17, 39, 'SETTLE', '둘 다 조금씩 양보하면 될 일', 5, 3, 0, DATE_ADD(DATE_SUB(NOW(), INTERVAL 26 HOUR), INTERVAL 137 MINUTE)),
  (311, 17, 30, 'SETTLE', '규칙을 새로 정하는 게 답', 10, 1, 0, DATE_ADD(DATE_SUB(NOW(), INTERVAL 26 HOUR), INTERVAL 144 MINUTE)),
  (312, 17, 32, 'SETTLE', '반반 책임이라고 본다', 11, 0, 0, DATE_ADD(DATE_SUB(NOW(), INTERVAL 26 HOUR), INTERVAL 151 MINUTE)),
  (313, 18, 15, 'P', '원고가 손해를 본 게 분명하다', 1, 3, 0, DATE_ADD(DATE_SUB(NOW(), INTERVAL 26 HOUR), INTERVAL 60 MINUTE)),
  (314, 18, 8, 'P', '먼저 물어보는 게 기본이라고 본다', 4, 0, 0, DATE_ADD(DATE_SUB(NOW(), INTERVAL 26 HOUR), INTERVAL 67 MINUTE)),
  (315, 18, 40, 'P', '원고가 손해를 본 게 분명하다', 1, 2, 0, DATE_ADD(DATE_SUB(NOW(), INTERVAL 26 HOUR), INTERVAL 74 MINUTE)),
  (316, 18, 29, 'P', '약속을 어긴 쪽 책임이 크다', 1, 3, 0, DATE_ADD(DATE_SUB(NOW(), INTERVAL 26 HOUR), INTERVAL 81 MINUTE)),
  (317, 18, 20, 'P', '원고가 손해를 본 게 분명하다', 4, 2, 0, DATE_ADD(DATE_SUB(NOW(), INTERVAL 26 HOUR), INTERVAL 88 MINUTE)),
  (318, 18, 6, 'P', '반복된 행동이라 원고 편', 0, 0, 0, DATE_ADD(DATE_SUB(NOW(), INTERVAL 26 HOUR), INTERVAL 95 MINUTE)),
  (319, 18, 35, 'D', '피고가 이미 사과했다', 11, 3, 0, DATE_ADD(DATE_SUB(NOW(), INTERVAL 26 HOUR), INTERVAL 102 MINUTE)),
  (320, 18, 13, 'D', '이 정도는 서로 이해할 일', 5, 2, 0, DATE_ADD(DATE_SUB(NOW(), INTERVAL 26 HOUR), INTERVAL 109 MINUTE)),
  (321, 18, 32, 'D', '사전 합의를 따랐으니 피고 편', 7, 0, 0, DATE_ADD(DATE_SUB(NOW(), INTERVAL 26 HOUR), INTERVAL 116 MINUTE)),
  (322, 18, 39, 'SETTLE', '누가 이겨도 관계만 상한다', 11, 3, 0, DATE_ADD(DATE_SUB(NOW(), INTERVAL 26 HOUR), INTERVAL 123 MINUTE)),
  (323, 18, 18, 'SETTLE', '반반 책임이라고 본다', 3, 0, 0, DATE_ADD(DATE_SUB(NOW(), INTERVAL 26 HOUR), INTERVAL 130 MINUTE)),
  (324, 18, 30, 'SETTLE', '서로 사정이 있으니 화해 권고', 7, 0, 0, DATE_ADD(DATE_SUB(NOW(), INTERVAL 26 HOUR), INTERVAL 137 MINUTE)),
  (325, 18, 5, 'SETTLE', '둘 다 조금씩 양보하면 될 일', 4, 3, 0, DATE_ADD(DATE_SUB(NOW(), INTERVAL 26 HOUR), INTERVAL 144 MINUTE)),
  (326, 18, 14, 'SETTLE', '서로 사정이 있으니 화해 권고', 0, 2, 0, DATE_ADD(DATE_SUB(NOW(), INTERVAL 26 HOUR), INTERVAL 151 MINUTE)),
  (327, 18, 33, 'SETTLE', '서로 사정이 있으니 화해 권고', 11, 0, 0, DATE_ADD(DATE_SUB(NOW(), INTERVAL 26 HOUR), INTERVAL 158 MINUTE)),
  (328, 19, 14, 'P', '원고가 손해를 본 게 분명하다', 4, 3, 0, DATE_ADD(DATE_SUB(NOW(), INTERVAL 26 HOUR), INTERVAL 60 MINUTE)),
  (329, 19, 17, 'P', '먼저 물어보는 게 기본이라고 본다', 0, 1, 0, DATE_ADD(DATE_SUB(NOW(), INTERVAL 26 HOUR), INTERVAL 67 MINUTE)),
  (330, 19, 41, 'P', '원고가 손해를 본 게 분명하다', 10, 0, 0, DATE_ADD(DATE_SUB(NOW(), INTERVAL 26 HOUR), INTERVAL 74 MINUTE)),
  (331, 19, 36, 'D', '피고가 이미 사과했다', 1, 0, 0, DATE_ADD(DATE_SUB(NOW(), INTERVAL 26 HOUR), INTERVAL 81 MINUTE)),
  (332, 19, 3, 'D', '피고가 이미 사과했다', 1, 0, 0, DATE_ADD(DATE_SUB(NOW(), INTERVAL 26 HOUR), INTERVAL 88 MINUTE)),
  (333, 19, 19, 'D', '사전 합의를 따랐으니 피고 편', 11, 0, 0, DATE_ADD(DATE_SUB(NOW(), INTERVAL 26 HOUR), INTERVAL 95 MINUTE)),
  (334, 19, 34, 'D', '이 정도는 서로 이해할 일', 10, 1, 0, DATE_ADD(DATE_SUB(NOW(), INTERVAL 26 HOUR), INTERVAL 102 MINUTE)),
  (335, 19, 32, 'SETTLE', '반반 책임이라고 본다', 9, 0, 0, DATE_ADD(DATE_SUB(NOW(), INTERVAL 26 HOUR), INTERVAL 109 MINUTE)),
  (336, 23, 11, 'D', '밥 산다고 했고 밥 샀음', 6, 4, 0.312670, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -26160 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 67 MINUTE)),
  (337, 23, 28, 'SETTLE', '30%는 과하고 밥 한 번 더 쏘자', 16, 3, 0.624341, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -26160 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 134 MINUTE)),
  (338, 23, 41, 'SETTLE', '법보다 마음의 문제네', 4, 2, 0.299988, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -26160 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 202 MINUTE)),
  (339, 23, 21, 'P', '새벽 4시간이면 일당 받아도 됨', 10, 1, 0.622635, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -26160 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 269 MINUTE)),
  (340, 23, 7, 'P', '10배 남겼으면 좀 나눠야지', 13, 4, 0.527378, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -26160 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 336 MINUTE)),
  (341, 23, 13, 'D', '팔지 말지는 산 사람 마음', 15, 2, 0.656632, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -26160 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 403 MINUTE)),
  (342, 23, 15, 'D', '값 떨어졌으면 원고가 손해 나눠 줌?', 6, 2, 0.409270, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -26160 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 470 MINUTE)),
  (343, 23, 3, 'D', '피고에게 납득할 만한 사정이 있었어요', 3, 0, 0.438494, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -26160 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 538 MINUTE)),
  (344, 23, 34, 'P', '팔 거였으면 처음부터 말했어야', 6, 2, 0.409270, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -26160 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 605 MINUTE)),
  (345, 23, 5, 'P', '저라도 원고처럼 서운했을 것 같아요', 4, 1, 0.375528, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -26160 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 672 MINUTE)),
  (346, 23, 23, 'P', '피고 사정은 알겠는데 그래도 선은 넘었음', 0, 0, 0.000000, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -26160 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 739 MINUTE)),
  (347, 23, 36, 'D', '원고 주장은 결과론 같아요', 3, 1, 0.300636, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -26160 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 806 MINUTE)),
  (348, 23, 8, 'SETTLE', '둘 다 조금씩 양보하면 끝날 일', 0, 2, 0.000000, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -26160 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 874 MINUTE)),
  (349, 23, 14, 'SETTLE', '반반 책임이라고 봅니다', 3, 2, 0.230720, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -26160 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 941 MINUTE)),
  (350, 23, 26, 'D', '피고 쪽 반박이 설득력 있었습니다', 4, 0, 0.510100, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -26160 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1008 MINUTE)),
  (351, 23, 24, 'P', '상식적으로 원고 편입니다', 0, 2, 0.000000, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -26160 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1075 MINUTE)),
  (352, 23, 12, 'D', '피고 편입니다', 3, 2, 0.230720, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -26160 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1142 MINUTE)),
  (353, 23, 22, 'D', '최종변론 듣고 피고로 마음 굳힘', 2, 0, 0.342372, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -26160 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1210 MINUTE)),
  (354, 23, 40, 'D', '이 정도는 서로 이해하고 넘어갈 일', 2, 1, 0.207655, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -26160 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1277 MINUTE)),
  (355, 23, 17, 'P', '원고 측 진술이 더 구체적이었어요', 3, 0, 0.438494, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -26160 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1344 MINUTE)),
  (356, 23, 2, 'D', '원고가 조금 예민하게 받아들인 듯', 3, 2, 0.230720, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -26160 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1411 MINUTE)),
  (357, 23, 35, 'P', '피고 측 반박이 핵심을 비껴갔다고 봅니다', 3, 1, 0.300636, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -26160 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1478 MINUTE)),
  (358, 23, 32, 'D', '저도 피고처럼 했을 것 같아요', 4, 0, 0.510100, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -26160 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1546 MINUTE)),
  (359, 23, 9, 'SETTLE', '서로 사정이 있으니 화해 권고', 0, 2, 0.000000, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -26160 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1613 MINUTE)),
  (360, 24, 34, 'D', '버린다고 직접 말했잖아요', 5, 0, 0.565509, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -23220 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 67 MINUTE)),
  (361, 24, 33, 'D', '스티커 붙인 순간 끝', 15, 1, 0.716707, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -23220 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 134 MINUTE)),
  (362, 24, 5, 'D', '고친 것도 피고', 5, 3, 0.305738, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -23220 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 202 MINUTE)),
  (363, 24, 23, 'P', '알게 됐으면 말은 해 줬어야지', 7, 0, 0.645661, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -23220 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 269 MINUTE)),
  (364, 24, 32, 'D', '버린 물건 수익 나누면 끝이 없음', 4, 2, 0.299988, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -23220 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 336 MINUTE)),
  (365, 24, 21, 'D', '저도 피고처럼 했을 것 같아요', 4, 1, 0.375528, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -23220 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 403 MINUTE)),
  (366, 24, 18, 'SETTLE', '수리비 빼고 조금 나누면 깔끔', 12, 1, 0.666855, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -23220 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 470 MINUTE)),
  (367, 24, 39, 'D', '최종변론 듣고 피고로 마음 굳힘', 0, 2, 0.000000, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -23220 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 538 MINUTE)),
  (368, 24, 11, 'D', '피고 편입니다', 3, 1, 0.300636, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -23220 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 605 MINUTE)),
  (369, 24, 14, 'D', '이 정도는 서로 이해하고 넘어갈 일', 3, 1, 0.300636, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -23220 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 672 MINUTE)),
  (370, 24, 15, 'D', '원고가 조금 예민하게 받아들인 듯', 4, 0, 0.510100, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -23220 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 739 MINUTE)),
  (371, 24, 30, 'SETTLE', '밥 한 번 사고 끝내자', 12, 0, 0.757499, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -23220 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 806 MINUTE)),
  (372, 24, 28, 'D', '피고 쪽 반박이 설득력 있었습니다', 1, 2, 0.061490, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -23220 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 874 MINUTE)),
  (373, 24, 2, 'D', '원고 주장은 결과론 같아요', 4, 2, 0.299988, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -23220 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 941 MINUTE)),
  (374, 24, 36, 'SETTLE', '다음부터 미리 말하기로 하면 될 듯', 0, 1, 0.000000, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -23220 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1008 MINUTE)),
  (375, 24, 17, 'P', '친구 실수로 돈 버는 건 좀...', 9, 1, 0.595844, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -23220 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1075 MINUTE)),
  (376, 24, 35, 'SETTLE', '규칙을 새로 정하는 게 답이에요', 0, 0, 0.000000, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -23220 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1142 MINUTE)),
  (377, 24, 38, 'P', '원고 말에 한 표', 2, 2, 0.150036, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -23220 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1210 MINUTE)),
  (378, 24, 10, 'P', '저라도 원고처럼 서운했을 것 같아요', 1, 2, 0.061490, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -23220 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1277 MINUTE)),
  (379, 24, 7, 'P', '원고 측 진술이 더 구체적이었어요', 0, 2, 0.000000, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -23220 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1344 MINUTE)),
  (380, 24, 3, 'D', '피고에게 납득할 만한 사정이 있었어요', 0, 1, 0.000000, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -23220 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1411 MINUTE)),
  (381, 24, 6, 'D', '저도 피고처럼 했을 것 같아요', 2, 1, 0.207655, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -23220 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1478 MINUTE)),
  (382, 24, 9, 'D', '최종변론 듣고 피고로 마음 굳힘', 4, 0, 0.510100, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -23220 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1546 MINUTE)),
  (383, 24, 31, 'P', '피고 측 반박이 핵심을 비껴갔다고 봅니다', 4, 0, 0.510100, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -23220 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1613 MINUTE)),
  (384, 25, 36, 'D', '다들 웃었다잖아요', 12, 1, 0.666855, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -21900 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 67 MINUTE)),
  (385, 25, 2, 'P', '200명 앞은 선 넘음', 16, 0, 0.806387, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -21900 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 134 MINUTE)),
  (386, 25, 24, 'P', '직장 동료까지 있었다니 끔찍', 14, 0, 0.784683, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -21900 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 202 MINUTE)),
  (387, 25, 5, 'P', '공유 앨범이 공개 앨범은 아니죠', 3, 0, 0.438494, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -21900 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 269 MINUTE)),
  (388, 25, 17, 'P', '웃은 건 예의였을 듯', 16, 1, 0.730175, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -21900 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 336 MINUTE)),
  (389, 25, 39, 'P', '물어보기만 했어도', 16, 2, 0.671998, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -21900 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 403 MINUTE)),
  (390, 25, 40, 'P', '원고 말에 한 표', 3, 1, 0.300636, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -21900 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 470 MINUTE)),
  (391, 25, 32, 'P', '원고 측 진술이 더 구체적이었어요', 4, 0, 0.510100, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -21900 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 538 MINUTE)),
  (392, 25, 27, 'P', '원고가 먼저 배려를 받았어야 하는 상황', 0, 2, 0.000000, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -21900 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 605 MINUTE)),
  (393, 25, 38, 'P', '피고 측 반박이 핵심을 비껴갔다고 봅니다', 0, 0, 0.000000, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -21900 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 672 MINUTE)),
  (394, 25, 18, 'P', '최종변론에서 원고 쪽이 확실히 앞섰어요', 0, 2, 0.000000, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -21900 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 739 MINUTE)),
  (395, 25, 15, 'D', '축하 자리인데 너무 진지함', 15, 4, 0.566653, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -21900 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 806 MINUTE)),
  (396, 25, 41, 'D', '원고 주장은 결과론 같아요', 1, 0, 0.206543, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -21900 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 874 MINUTE)),
  (397, 25, 20, 'SETTLE', '원본 삭제하고 개인 사과면 충분', 16, 2, 0.671998, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -21900 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 941 MINUTE)),
  (398, 25, 6, 'P', '저라도 원고처럼 서운했을 것 같아요', 1, 1, 0.094529, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -21900 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1008 MINUTE)),
  (399, 25, 21, 'P', '피고 사정은 알겠는데 그래도 선은 넘었음', 1, 2, 0.061490, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -21900 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1075 MINUTE)),
  (400, 25, 35, 'P', '상식적으로 원고 편입니다', 0, 1, 0.000000, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -21900 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1142 MINUTE)),
  (401, 25, 29, 'SETTLE', '공개 사과까지는...', 4, 4, 0.215213, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -21900 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1210 MINUTE)),
  (402, 25, 10, 'P', '원고 말에 한 표', 4, 2, 0.299988, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -21900 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1277 MINUTE)),
  (403, 25, 4, 'P', '원고 측 진술이 더 구체적이었어요', 1, 1, 0.094529, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -21900 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1344 MINUTE)),
  (404, 25, 23, 'P', '원고가 먼저 배려를 받았어야 하는 상황', 0, 2, 0.000000, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -21900 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1411 MINUTE)),
  (405, 25, 14, 'SETTLE', '다음부터 미리 말하기로 하면 될 듯', 1, 2, 0.061490, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -21900 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1478 MINUTE)),
  (406, 25, 8, 'SETTLE', '이건 승패보다 대화가 먼저', 1, 1, 0.094529, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -21900 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1546 MINUTE)),
  (407, 25, 37, 'SETTLE', '서로 사정이 있으니 화해 권고', 3, 1, 0.300636, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -21900 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1613 MINUTE)),
  (408, 26, 14, 'SETTLE', '둘 다 조금씩 날이 서 있었음', 15, 0, 0.796111, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -18870 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 70 MINUTE)),
  (409, 26, 20, 'P', '네고 사절 써놨는데 네고하는 게 먼저 비매너', 6, 4, 0.312670, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -18870 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 140 MINUTE)),
  (410, 26, 31, 'D', '말투가 문제인 건 맞아요', 8, 4, 0.390618, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -18870 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 210 MINUTE)),
  (411, 26, 17, 'P', '본문 안 읽으셨어요? 정도면 양반', 7, 0, 0.645661, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -18870 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 280 MINUTE)),
  (412, 26, 32, 'SETTLE', '후기만 순화하면 될 듯', 12, 4, 0.505012, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -18870 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 350 MINUTE)),
  (413, 26, 27, 'P', '정가에 사놓고 비매너 주는 건 뒤끝이죠', 16, 0, 0.806387, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -18870 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 420 MINUTE)),
  (414, 26, 21, 'P', '조건 지킨 판매자가 왜 평판을 잃어요', 15, 0, 0.796111, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -18870 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 490 MINUTE)),
  (415, 26, 5, 'P', '피고 측 반박이 핵심을 비껴갔다고 봅니다', 1, 2, 0.061490, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -18870 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 560 MINUTE)),
  (416, 26, 41, 'SETTLE', '양쪽 다 일리가 있어요', 4, 1, 0.375528, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -18870 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 630 MINUTE)),
  (417, 26, 37, 'P', '피고 사정은 알겠는데 그래도 선은 넘었음', 3, 2, 0.230720, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -18870 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 700 MINUTE)),
  (418, 26, 6, 'P', '최종변론에서 원고 쪽이 확실히 앞섰어요', 0, 1, 0.000000, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -18870 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 770 MINUTE)),
  (419, 26, 15, 'P', '저라도 원고처럼 서운했을 것 같아요', 0, 0, 0.000000, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -18870 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 840 MINUTE)),
  (420, 26, 16, 'D', '본문 안 읽으셨어요?는 좀 띠꺼움', 12, 0, 0.757499, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -18870 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 910 MINUTE)),
  (421, 26, 26, 'P', '상식적으로 원고 편입니다', 0, 0, 0.000000, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -18870 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 980 MINUTE)),
  (422, 26, 2, 'P', '원고가 먼저 배려를 받았어야 하는 상황', 2, 1, 0.207655, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -18870 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1050 MINUTE)),
  (423, 26, 3, 'SETTLE', '규칙을 새로 정하는 게 답이에요', 0, 2, 0.000000, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -18870 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1120 MINUTE)),
  (424, 26, 36, 'D', '후기는 느낀 대로 쓰는 거니까', 3, 4, 0.158217, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -18870 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1190 MINUTE)),
  (425, 26, 22, 'P', '원고 말에 한 표', 0, 0, 0.000000, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -18870 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1260 MINUTE)),
  (426, 26, 13, 'P', '원고 측 진술이 더 구체적이었어요', 3, 1, 0.300636, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -18870 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1330 MINUTE)),
  (427, 26, 33, 'P', '피고 측 반박이 핵심을 비껴갔다고 봅니다', 2, 1, 0.207655, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -18870 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1400 MINUTE)),
  (428, 26, 9, 'D', '이 정도는 서로 이해하고 넘어갈 일', 0, 1, 0.000000, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -18870 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1470 MINUTE)),
  (429, 26, 40, 'D', '피고 편입니다', 3, 0, 0.438494, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -18870 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1540 MINUTE)),
  (430, 26, 39, 'P', '피고 사정은 알겠는데 그래도 선은 넘었음', 1, 1, 0.094529, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -18870 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1610 MINUTE)),
  (431, 27, 19, 'P', '0 하나 더 누른 건 당연히 돌려받아야', 13, 2, 0.621175, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -17580 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 65 MINUTE)),
  (432, 27, 21, 'SETTLE', '나눠서 돌려주면 될 듯', 4, 4, 0.215213, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -17580 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 129 MINUTE)),
  (433, 27, 7, 'P', '실수로 보낸 돈은 축하금이 아님', 14, 3, 0.589701, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -17580 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 194 MINUTE)),
  (434, 27, 10, 'P', '다음 결혼식 때는 날짜 없는 약속', 14, 1, 0.701829, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -17580 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 258 MINUTE)),
  (435, 27, 12, 'P', '2주나 기다려준 원고가 천사', 9, 4, 0.423689, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -17580 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 323 MINUTE)),
  (436, 27, 28, 'SETTLE', '분할 상환 정하면 끝', 3, 4, 0.158217, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -17580 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 388 MINUTE)),
  (437, 27, 17, 'P', '이건 부당이득 교과서 사례', 9, 0, 0.700847, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -17580 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 452 MINUTE)),
  (438, 27, 26, 'P', '원고가 먼저 배려를 받았어야 하는 상황', 2, 0, 0.342372, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -17580 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 517 MINUTE)),
  (439, 27, 27, 'P', '원고 말에 한 표', 3, 1, 0.300636, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -17580 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 582 MINUTE)),
  (440, 27, 23, 'P', '원고 측 진술이 더 구체적이었어요', 1, 2, 0.061490, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -17580 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 646 MINUTE)),
  (441, 27, 2, 'P', '피고 측 반박이 핵심을 비껴갔다고 봅니다', 3, 1, 0.300636, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -17580 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 711 MINUTE)),
  (442, 27, 30, 'P', '최종변론에서 원고 쪽이 확실히 앞섰어요', 1, 0, 0.206543, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -17580 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 775 MINUTE)),
  (443, 27, 40, 'P', '피고 사정은 알겠는데 그래도 선은 넘었음', 1, 1, 0.094529, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -17580 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 840 MINUTE)),
  (444, 27, 4, 'P', '저라도 원고처럼 서운했을 것 같아요', 4, 1, 0.375528, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -17580 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 905 MINUTE)),
  (445, 27, 8, 'P', '상식적으로 원고 편입니다', 2, 1, 0.207655, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -17580 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 969 MINUTE)),
  (446, 27, 41, 'D', '식대로 이미 썼다는데...', 12, 2, 0.600581, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -17580 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1034 MINUTE)),
  (447, 27, 18, 'P', '원고가 먼저 배려를 받았어야 하는 상황', 0, 0, 0.000000, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -17580 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1098 MINUTE)),
  (448, 27, 31, 'P', '원고 말에 한 표', 4, 0, 0.510100, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -17580 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1163 MINUTE)),
  (449, 27, 22, 'P', '원고 측 진술이 더 구체적이었어요', 4, 1, 0.375528, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -17580 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1228 MINUTE)),
  (450, 27, 34, 'D', '최종변론 듣고 피고로 마음 굳힘', 0, 1, 0.000000, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -17580 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1292 MINUTE)),
  (451, 27, 9, 'P', '피고 측 반박이 핵심을 비껴갔다고 봅니다', 4, 0, 0.510100, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -17580 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1357 MINUTE)),
  (452, 27, 5, 'P', '최종변론에서 원고 쪽이 확실히 앞섰어요', 3, 0, 0.438494, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -17580 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1422 MINUTE)),
  (453, 27, 15, 'SETTLE', '다음부터 미리 말하기로 하면 될 듯', 3, 1, 0.300636, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -17580 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1486 MINUTE)),
  (454, 27, 32, 'SETTLE', '규칙을 새로 정하는 게 답이에요', 2, 2, 0.150036, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -17580 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1551 MINUTE)),
  (455, 27, 33, 'P', '피고 사정은 알겠는데 그래도 선은 넘었음', 3, 2, 0.230720, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -17580 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1615 MINUTE)),
  (456, 27, 14, 'P', '원고가 날짜만 정하면 된다고 했음', 2, 2, 0, DATE_ADD(DATE_ADD(DATE_ADD(@lw, INTERVAL -17580 MINUTE), INTERVAL 180 MINUTE), INTERVAL 30 MINUTE)),
  (457, 27, 36, 'SETTLE', '분할이면 원고도 괜찮다고 했잖아요', 0, 2, 0, DATE_ADD(DATE_ADD(DATE_ADD(@lw, INTERVAL -17580 MINUTE), INTERVAL 180 MINUTE), INTERVAL 70 MINUTE)),
  (458, 27, 29, 'P', '피고 측 반박이 핵심을 비껴갔다고 봅니다', 2, 0, 0, DATE_ADD(DATE_ADD(DATE_ADD(@lw, INTERVAL -17580 MINUTE), INTERVAL 180 MINUTE), INTERVAL 110 MINUTE)),
  (459, 27, 3, 'P', '최종변론에서 원고 쪽이 확실히 앞섰어요', 1, 1, 0, DATE_ADD(DATE_ADD(DATE_ADD(@lw, INTERVAL -17580 MINUTE), INTERVAL 180 MINUTE), INTERVAL 150 MINUTE)),
  (460, 27, 39, 'SETTLE', '세 번 나눠 주는 거 합리적', 0, 1, 0, DATE_ADD(DATE_ADD(DATE_ADD(@lw, INTERVAL -17580 MINUTE), INTERVAL 180 MINUTE), INTERVAL 190 MINUTE)),
  (461, 27, 16, 'SETTLE', '둘 다 조금씩 양보하면 끝날 일', 2, 2, 0, DATE_ADD(DATE_ADD(DATE_ADD(@lw, INTERVAL -17580 MINUTE), INTERVAL 180 MINUTE), INTERVAL 230 MINUTE)),
  (462, 27, 24, 'D', '피고 편입니다', 1, 0, 0, DATE_ADD(DATE_ADD(DATE_ADD(@lw, INTERVAL -17580 MINUTE), INTERVAL 180 MINUTE), INTERVAL 270 MINUTE)),
  (463, 27, 38, 'SETTLE', '누가 이겨도 관계만 상할 듯', 3, 2, 0, DATE_ADD(DATE_ADD(DATE_ADD(@lw, INTERVAL -17580 MINUTE), INTERVAL 180 MINUTE), INTERVAL 310 MINUTE)),
  (464, 27, 11, 'P', '피고 사정은 알겠는데 그래도 선은 넘었음', 2, 0, 0, DATE_ADD(DATE_ADD(DATE_ADD(@lw, INTERVAL -17580 MINUTE), INTERVAL 180 MINUTE), INTERVAL 350 MINUTE)),
  (465, 27, 20, 'P', '저라도 원고처럼 서운했을 것 같아요', 4, 2, 0, DATE_ADD(DATE_ADD(DATE_ADD(@lw, INTERVAL -17580 MINUTE), INTERVAL 180 MINUTE), INTERVAL 390 MINUTE)),
  (466, 27, 37, 'SETTLE', '이건 승패보다 대화가 먼저', 0, 1, 0, DATE_ADD(DATE_ADD(DATE_ADD(@lw, INTERVAL -17580 MINUTE), INTERVAL 180 MINUTE), INTERVAL 430 MINUTE)),
  (467, 27, 13, 'P', '상식적으로 원고 편입니다', 4, 2, 0, DATE_ADD(DATE_ADD(DATE_ADD(@lw, INTERVAL -17580 MINUTE), INTERVAL 180 MINUTE), INTERVAL 470 MINUTE)),
  (468, 28, 18, 'P', '축의금은 축의금, 선물은 선물', 6, 3, 0.354197, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -15960 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 67 MINUTE)),
  (469, 28, 14, 'P', '방명록에 이름은 남겨야지', 3, 0, 0.438494, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -15960 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 134 MINUTE)),
  (470, 28, 3, 'D', '50만 원짜리 촬영을 공짜로 해 줬는데?', 16, 3, 0.624341, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -15960 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 202 MINUTE)),
  (471, 28, 31, 'D', '장비 대여비까지 냈으면 충분', 4, 3, 0.250454, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -15960 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 269 MINUTE)),
  (472, 28, 37, 'SETTLE', '나중에 피고 결혼식 때 원고가 똑같이 해 주면 됨', 3, 3, 0.187613, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -15960 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 336 MINUTE)),
  (473, 28, 41, 'SETTLE', '기준만 정하면 끝날 일', 6, 4, 0.312670, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -15960 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 403 MINUTE)),
  (474, 28, 19, 'D', '"그게 내 선물이야"라고 했잖아요', 15, 2, 0.656632, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -15960 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 470 MINUTE)),
  (475, 28, 38, 'D', '피고에게 납득할 만한 사정이 있었어요', 4, 2, 0.299988, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -15960 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 538 MINUTE)),
  (476, 28, 17, 'D', '원고 주장은 결과론 같아요', 3, 0, 0.438494, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -15960 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 605 MINUTE)),
  (477, 28, 21, 'SETTLE', '10만 원은 좀 아닌데 서운한 건 이해', 15, 4, 0.566653, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -15960 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 672 MINUTE)),
  (478, 28, 5, 'SETTLE', '서로 마음은 충분히 오갔음', 14, 4, 0.547850, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -15960 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 739 MINUTE)),
  (479, 28, 20, 'SETTLE', '서로 사정이 있으니 화해 권고', 4, 0, 0.510100, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -15960 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 806 MINUTE)),
  (480, 28, 12, 'D', '피고 쪽 반박이 설득력 있었습니다', 3, 2, 0.230720, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -15960 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 874 MINUTE)),
  (481, 28, 39, 'D', '이 정도는 서로 이해하고 넘어갈 일', 2, 1, 0.207655, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -15960 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 941 MINUTE)),
  (482, 28, 33, 'SETTLE', '반반 책임이라고 봅니다', 4, 0, 0.510100, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -15960 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1008 MINUTE)),
  (483, 28, 7, 'P', '피고 사정은 알겠는데 그래도 선은 넘었음', 0, 1, 0.000000, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -15960 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1075 MINUTE)),
  (484, 28, 16, 'SETTLE', '이건 승패보다 대화가 먼저', 3, 2, 0.230720, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -15960 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1142 MINUTE)),
  (485, 28, 25, 'D', '피고 편입니다', 3, 2, 0.230720, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -15960 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1210 MINUTE)),
  (486, 28, 4, 'P', '최종변론에서 원고 쪽이 확실히 앞섰어요', 0, 1, 0.000000, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -15960 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1277 MINUTE)),
  (487, 28, 28, 'SETTLE', '양쪽 다 일리가 있어요', 2, 0, 0.342372, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -15960 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1344 MINUTE)),
  (488, 28, 10, 'P', '원고가 먼저 배려를 받았어야 하는 상황', 3, 0, 0.438494, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -15960 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1411 MINUTE)),
  (489, 28, 11, 'SETTLE', '다음부터 미리 말하기로 하면 될 듯', 2, 2, 0.150036, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -15960 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1478 MINUTE)),
  (490, 28, 29, 'SETTLE', '누가 이겨도 관계만 상할 듯', 4, 1, 0.375528, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -15960 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1546 MINUTE)),
  (491, 28, 8, 'SETTLE', '규칙을 새로 정하는 게 답이에요', 2, 0, 0.342372, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -15960 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1613 MINUTE)),
  (492, 29, 21, 'SETTLE', '대형견 주인한테 같이 청구하자', 14, 1, 0.701829, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -14640 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 67 MINUTE)),
  (493, 29, 10, 'SETTLE', '피고가 증인 서 주면 끝', 11, 2, 0.577648, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -14640 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 134 MINUTE)),
  (494, 29, 15, 'D', '문 개 주인이 내는 게 맞음', 5, 4, 0.266647, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -14640 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 202 MINUTE)),
  (495, 29, 11, 'D', '공짜로 산책해 줬는데 40만 원은 너무함', 9, 1, 0.595844, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -14640 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 269 MINUTE)),
  (496, 29, 32, 'D', '목줄 잘 잡고 있었다잖아요', 5, 1, 0.436491, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -14640 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 336 MINUTE)),
  (497, 29, 37, 'P', '맡았으면 책임도 맡은 거', 8, 3, 0.434350, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -14640 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 403 MINUTE)),
  (498, 29, 25, 'P', '병원비는 일단 나눠 내야지', 12, 2, 0.600581, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -14640 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 470 MINUTE)),
  (499, 29, 33, 'D', '이러면 아무도 부탁 안 들어줌', 12, 3, 0.548141, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -14640 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 538 MINUTE)),
  (500, 29, 16, 'P', '상식적으로 원고 편입니다', 1, 0, 0.206543, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -14640 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 605 MINUTE)),
  (501, 29, 31, 'SETTLE', '서로 사정이 있으니 화해 권고', 3, 1, 0.300636, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -14640 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 672 MINUTE)),
  (502, 29, 39, 'D', '이 정도는 서로 이해하고 넘어갈 일', 3, 0, 0.438494, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -14640 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 739 MINUTE)),
  (503, 29, 40, 'D', '최종변론 듣고 피고로 마음 굳힘', 2, 0, 0.342372, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -14640 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 806 MINUTE)),
  (504, 29, 28, 'D', '피고 편입니다', 2, 0, 0.342372, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -14640 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 874 MINUTE)),
  (505, 29, 13, 'D', '원고가 조금 예민하게 받아들인 듯', 2, 0, 0.342372, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -14640 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 941 MINUTE)),
  (506, 29, 36, 'SETTLE', '누가 이겨도 관계만 상할 듯', 1, 1, 0.094529, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -14640 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1008 MINUTE)),
  (507, 29, 41, 'SETTLE', '둘 다 조금씩 양보하면 끝날 일', 0, 0, 0.000000, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -14640 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1075 MINUTE)),
  (508, 29, 30, 'D', '피고에게 납득할 만한 사정이 있었어요', 0, 1, 0.000000, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -14640 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1142 MINUTE)),
  (509, 29, 14, 'D', '피고 쪽 반박이 설득력 있었습니다', 1, 0, 0.206543, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -14640 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1210 MINUTE)),
  (510, 29, 2, 'D', '원고 주장은 결과론 같아요', 4, 0, 0.510100, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -14640 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1277 MINUTE)),
  (511, 29, 12, 'P', '피고 측 반박이 핵심을 비껴갔다고 봅니다', 4, 0, 0.510100, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -14640 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1344 MINUTE)),
  (512, 29, 26, 'D', '저도 피고처럼 했을 것 같아요', 3, 1, 0.300636, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -14640 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1411 MINUTE)),
  (513, 29, 35, 'P', '피고 사정은 알겠는데 그래도 선은 넘었음', 1, 1, 0.094529, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -14640 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1478 MINUTE)),
  (514, 29, 29, 'D', '이 정도는 서로 이해하고 넘어갈 일', 2, 1, 0.207655, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -14640 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1546 MINUTE)),
  (515, 29, 9, 'D', '최종변론 듣고 피고로 마음 굳힘', 3, 1, 0.300636, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -14640 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1613 MINUTE)),
  (516, 30, 37, 'D', '배부르다고 했으면 가져가도 되지', 16, 0, 0.806387, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -13050 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 76 MINUTE)),
  (517, 30, 35, 'P', '반반 냈으면 물어보는 게 기본', 13, 2, 0.621175, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -13050 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 153 MINUTE)),
  (518, 30, 24, 'P', '배부르다 ≠ 내 몫 포기', 14, 3, 0.589701, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -13050 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 229 MINUTE)),
  (519, 30, 3, 'D', '쓰레기 치워준 거라고 봄', 13, 1, 0.685307, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -13050 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 305 MINUTE)),
  (520, 30, 5, 'P', '3초면 물어볼 수 있잖아요', 6, 4, 0.312670, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -13050 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 382 MINUTE)),
  (521, 30, 12, 'P', '자취생한테 피자 네 조각은 한 끼임', 7, 4, 0.353797, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -13050 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 458 MINUTE)),
  (522, 30, 39, 'SETTLE', '다음 피자 때 선택권 주면 끝', 9, 4, 0.423689, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -13050 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 535 MINUTE)),
  (523, 30, 15, 'SETTLE', '서로 말 안 한 오해', 15, 0, 0.796111, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -13050 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 611 MINUTE)),
  (524, 30, 20, 'D', '저도 피고처럼 했을 것 같아요', 1, 1, 0.094529, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -13050 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 687 MINUTE)),
  (525, 30, 21, 'D', '원고 주장은 결과론 같아요', 3, 1, 0.300636, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -13050 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 764 MINUTE)),
  (526, 30, 34, 'P', '피고 사정은 알겠는데 그래도 선은 넘었음', 3, 2, 0.230720, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -13050 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 840 MINUTE)),
  (527, 30, 18, 'SETTLE', '규칙을 새로 정하는 게 답이에요', 2, 1, 0.207655, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -13050 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 916 MINUTE)),
  (528, 30, 36, 'P', '원고 측 진술이 더 구체적이었어요', 3, 2, 0.230720, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -13050 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 993 MINUTE)),
  (529, 30, 14, 'SETTLE', '다음부터 미리 말하기로 하면 될 듯', 1, 2, 0.061490, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -13050 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1069 MINUTE)),
  (530, 30, 4, 'P', '최종변론에서 원고 쪽이 확실히 앞섰어요', 0, 1, 0.000000, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -13050 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1145 MINUTE)),
  (531, 30, 13, 'P', '저라도 원고처럼 서운했을 것 같아요', 0, 0, 0.000000, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -13050 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1222 MINUTE)),
  (532, 30, 2, 'P', '피고 측 반박이 핵심을 비껴갔다고 봅니다', 2, 1, 0.207655, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -13050 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1298 MINUTE)),
  (533, 30, 41, 'P', '원고 말에 한 표', 4, 2, 0.299988, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -13050 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1375 MINUTE)),
  (534, 30, 22, 'P', '상식적으로 원고 편입니다', 3, 1, 0.300636, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -13050 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1451 MINUTE)),
  (535, 30, 23, 'D', '최종변론 듣고 피고로 마음 굳힘', 4, 1, 0.375528, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -13050 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1527 MINUTE)),
  (536, 30, 11, 'P', '원고가 먼저 배려를 받았어야 하는 상황', 3, 1, 0.300636, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -13050 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1604 MINUTE)),
  (537, 31, 40, 'D', '표값 낸 사람 표 맞음', 5, 4, 0.266647, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -11700 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 67 MINUTE)),
  (538, 31, 7, 'D', '출근 지시면 어쩔 수 없지', 16, 4, 0.583978, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -11700 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 134 MINUTE)),
  (539, 31, 11, 'P', '잡아 준 표로 웃돈은 좀', 10, 0, 0.722460, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -11700 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 202 MINUTE)),
  (540, 31, 16, 'SETTLE', '차익 반반이 깔끔', 3, 2, 0.230720, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -11700 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 269 MINUTE)),
  (541, 31, 18, 'P', '최소한 먼저 물어봤어야', 10, 0, 0.722460, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -11700 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 336 MINUTE)),
  (542, 31, 31, 'P', '취켓팅 2시간은 노동임', 10, 2, 0.551964, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -11700 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 403 MINUTE)),
  (543, 31, 25, 'P', '피고 측 반박이 핵심을 비껴갔다고 봅니다', 2, 0, 0.342372, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -11700 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 470 MINUTE)),
  (544, 31, 17, 'SETTLE', '다음 표는 피고가 잡는 걸로', 8, 1, 0.564994, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -11700 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 538 MINUTE)),
  (545, 31, 41, 'D', '피고 쪽 반박이 설득력 있었습니다', 4, 0, 0.510100, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -11700 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 605 MINUTE)),
  (546, 31, 29, 'SETTLE', '둘 다 일리 있음', 4, 4, 0.215213, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -11700 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 672 MINUTE)),
  (547, 31, 14, 'P', '최종변론에서 원고 쪽이 확실히 앞섰어요', 3, 1, 0.300636, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -11700 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 739 MINUTE)),
  (548, 31, 5, 'P', '상식적으로 원고 편입니다', 3, 0, 0.438494, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -11700 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 806 MINUTE)),
  (549, 31, 39, 'P', '원고 측 진술이 더 구체적이었어요', 2, 1, 0.207655, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -11700 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 874 MINUTE)),
  (550, 31, 19, 'D', '이 정도는 서로 이해하고 넘어갈 일', 3, 2, 0.230720, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -11700 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 941 MINUTE)),
  (551, 31, 34, 'D', '피고 편입니다', 2, 2, 0.150036, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -11700 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1008 MINUTE)),
  (552, 31, 15, 'P', '피고 사정은 알겠는데 그래도 선은 넘었음', 4, 1, 0.375528, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -11700 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1075 MINUTE)),
  (553, 31, 38, 'SETTLE', '이건 승패보다 대화가 먼저', 3, 1, 0.300636, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -11700 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1142 MINUTE)),
  (554, 31, 24, 'SETTLE', '둘 다 조금씩 양보하면 끝날 일', 4, 1, 0.375528, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -11700 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1210 MINUTE)),
  (555, 31, 27, 'P', '저라도 원고처럼 서운했을 것 같아요', 4, 2, 0.299988, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -11700 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1277 MINUTE)),
  (556, 31, 13, 'SETTLE', '서로 사정이 있으니 화해 권고', 0, 2, 0.000000, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -11700 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1344 MINUTE)),
  (557, 31, 6, 'D', '최종변론 듣고 피고로 마음 굳힘', 2, 0, 0.342372, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -11700 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1411 MINUTE)),
  (558, 31, 21, 'SETTLE', '누가 이겨도 관계만 상할 듯', 4, 2, 0.299988, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -11700 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1478 MINUTE)),
  (559, 31, 26, 'SETTLE', '양쪽 다 일리가 있어요', 3, 2, 0.230720, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -11700 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1546 MINUTE)),
  (560, 31, 8, 'SETTLE', '규칙을 새로 정하는 게 답이에요', 0, 2, 0.000000, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -11700 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1613 MINUTE)),
  (561, 32, 30, 'P', '그래도 가져가기 전에 메모라도 남겼어야', 3, 1, 0.300636, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -10620 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 73 MINUTE)),
  (562, 32, 38, 'SETTLE', '확정 내역 보고 정산하면 끝', 9, 1, 0.595844, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -10620 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 146 MINUTE)),
  (563, 32, 7, 'P', '알림 두 번은 승인-취소일 때도 많아요', 4, 4, 0.215213, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -10620 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 219 MINUTE)),
  (564, 32, 15, 'D', '연락처 없는 가게가 잘못', 8, 2, 0.490157, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -10620 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 292 MINUTE)),
  (565, 32, 17, 'SETTLE', '사장님 연락처 붙이고 손님은 메모 남기기', 3, 3, 0.187613, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -10620 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 365 MINUTE)),
  (566, 32, 2, 'P', '무인 가게는 신뢰로 돌아가는 곳', 7, 0, 0.645661, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -10620 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 438 MINUTE)),
  (567, 32, 32, 'P', '피고 사정은 알겠는데 그래도 선은 넘었음', 0, 2, 0.000000, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -10620 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 511 MINUTE)),
  (568, 32, 31, 'SETTLE', '둘 다 서툴렀을 뿐 악의는 없음', 10, 3, 0.497431, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -10620 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 584 MINUTE)),
  (569, 32, 21, 'D', '낸 만큼 가져간 거면 이해함', 16, 3, 0.624341, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -10620 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 657 MINUTE)),
  (570, 32, 29, 'SETTLE', '카드사 확인이 먼저', 8, 4, 0.390618, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -10620 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 730 MINUTE)),
  (571, 32, 24, 'D', '밤 10시에 채팅 찾으라는 건 무리', 13, 0, 0.771898, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -10620 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 803 MINUTE)),
  (572, 32, 4, 'SETTLE', '이건 승패보다 대화가 먼저', 4, 2, 0.299988, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -10620 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 877 MINUTE)),
  (573, 32, 3, 'P', '원고 말에 한 표', 2, 0, 0.342372, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -10620 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 950 MINUTE)),
  (574, 32, 23, 'SETTLE', '규칙을 새로 정하는 게 답이에요', 1, 2, 0.061490, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -10620 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1023 MINUTE)),
  (575, 32, 27, 'SETTLE', '누가 이겨도 관계만 상할 듯', 4, 2, 0.299988, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -10620 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1096 MINUTE)),
  (576, 32, 41, 'SETTLE', '서로 사정이 있으니 화해 권고', 3, 0, 0.438494, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -10620 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1169 MINUTE)),
  (577, 32, 20, 'SETTLE', '다음부터 미리 말하기로 하면 될 듯', 4, 2, 0.299988, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -10620 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1242 MINUTE)),
  (578, 32, 18, 'D', '피고에게 납득할 만한 사정이 있었어요', 1, 0, 0.206543, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -10620 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1315 MINUTE)),
  (579, 32, 36, 'P', '최종변론에서 원고 쪽이 확실히 앞섰어요', 0, 2, 0.000000, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -10620 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1388 MINUTE)),
  (580, 32, 40, 'SETTLE', '반반 책임이라고 봅니다', 2, 1, 0.207655, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -10620 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1461 MINUTE)),
  (581, 32, 25, 'D', '원고 주장은 결과론 같아요', 3, 1, 0.300636, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -10620 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1534 MINUTE)),
  (582, 32, 22, 'SETTLE', '양쪽 다 일리가 있어요', 3, 1, 0.300636, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -10620 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1607 MINUTE)),
  (583, 33, 14, 'D', '미리 결제한 여행이면 어쩔 수 없음', 13, 2, 0.621175, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -8880 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 62 MINUTE)),
  (584, 33, 3, 'SETTLE', '매달 나눠 갚는 게 서로 편함', 16, 0, 0.806387, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -8880 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 124 MINUTE)),
  (585, 33, 2, 'D', '날짜 지키면 되는 거 아님?', 11, 1, 0.646114, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -8880 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 187 MINUTE)),
  (586, 33, 18, 'D', '갚기 전에 숨만 쉬어야 함?', 9, 3, 0.467690, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -8880 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 249 MINUTE)),
  (587, 33, 6, 'D', '약속은 약속', 10, 1, 0.622635, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -8880 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 311 MINUTE)),
  (588, 33, 23, 'SETTLE', '여행 말 안 한 건 아쉽', 6, 1, 0.486865, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -8880 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 373 MINUTE)),
  (589, 33, 33, 'D', '최종변론 듣고 피고로 마음 굳힘', 2, 1, 0.207655, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -8880 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 436 MINUTE)),
  (590, 33, 22, 'D', '피고에게 납득할 만한 사정이 있었어요', 3, 2, 0.230720, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -8880 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 498 MINUTE)),
  (591, 33, 39, 'D', '저도 피고처럼 했을 것 같아요', 0, 1, 0.000000, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -8880 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 560 MINUTE)),
  (592, 33, 4, 'P', '월세 급하다면서 여행은 좀', 13, 4, 0.527378, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -8880 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 622 MINUTE)),
  (593, 33, 10, 'SETTLE', '반반 책임이라고 봅니다', 4, 0, 0.510100, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -8880 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 684 MINUTE)),
  (594, 33, 5, 'P', '빌린 사람이 먼저 말했어야', 11, 0, 0.741160, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -8880 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 747 MINUTE)),
  (595, 33, 19, 'P', '여행 가서 쓴 30만 원부터 갚지', 11, 0, 0.741160, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -8880 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 809 MINUTE)),
  (596, 33, 25, 'D', '원고가 조금 예민하게 받아들인 듯', 4, 2, 0.299988, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -8880 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 871 MINUTE)),
  (597, 33, 12, 'P', '원고 측 진술이 더 구체적이었어요', 1, 2, 0.061490, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -8880 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 933 MINUTE)),
  (598, 33, 21, 'P', '피고 사정은 알겠는데 그래도 선은 넘었음', 1, 1, 0.094529, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -8880 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 996 MINUTE)),
  (599, 33, 26, 'P', '저라도 원고처럼 서운했을 것 같아요', 1, 1, 0.094529, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -8880 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1058 MINUTE)),
  (600, 33, 9, 'D', '피고 쪽 반박이 설득력 있었습니다', 1, 0, 0.206543, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -8880 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1120 MINUTE)),
  (601, 33, 27, 'SETTLE', '둘 다 조금씩 양보하면 끝날 일', 4, 0, 0.510100, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -8880 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1182 MINUTE)),
  (602, 33, 41, 'D', '이 정도는 서로 이해하고 넘어갈 일', 4, 1, 0.375528, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -8880 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1244 MINUTE)),
  (603, 33, 32, 'SETTLE', '규칙을 새로 정하는 게 답이에요', 4, 0, 0.510100, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -8880 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1307 MINUTE)),
  (604, 33, 16, 'P', '최종변론에서 원고 쪽이 확실히 앞섰어요', 2, 0, 0.342372, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -8880 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1369 MINUTE)),
  (605, 33, 8, 'D', '피고 편입니다', 4, 0, 0.510100, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -8880 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1431 MINUTE)),
  (606, 33, 15, 'SETTLE', '서로 사정이 있으니 화해 권고', 4, 0, 0.510100, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -8880 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1493 MINUTE)),
  (607, 33, 13, 'P', '원고 말에 한 표', 2, 0, 0.342372, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -8880 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1556 MINUTE)),
  (608, 33, 30, 'P', '원고가 먼저 배려를 받았어야 하는 상황', 3, 0, 0.438494, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -8880 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1618 MINUTE)),
  (609, 34, 23, 'SETTLE', '피고 세트 주면 끝나는 일', 6, 4, 0.312670, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -7590 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 70 MINUTE)),
  (610, 34, 27, 'SETTLE', '서로 웃고 넘길 수 있는 일', 12, 3, 0.548141, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -7590 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 140 MINUTE)),
  (611, 34, 35, 'P', '이름 스티커 붙어 있었으면 확인했어야죠', 12, 0, 0.757499, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -7590 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 210 MINUTE)),
  (612, 34, 9, 'P', '회사가 준 거니까는 핑계', 10, 2, 0.551964, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -7590 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 280 MINUTE)),
  (613, 34, 10, 'SETTLE', '반반 책임이라고 봅니다', 2, 0, 0.342372, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -7590 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 350 MINUTE)),
  (614, 34, 2, 'P', '반쯤 쓴 샴푸를 누가 받고 싶어요', 15, 4, 0.566653, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -7590 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 420 MINUTE)),
  (615, 34, 29, 'SETTLE', '누가 이겨도 관계만 상할 듯', 0, 0, 0.000000, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -7590 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 490 MINUTE)),
  (616, 34, 18, 'P', '첫마디가 총무팀이면 서운할 만함', 5, 3, 0.305738, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -7590 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 560 MINUTE)),
  (617, 34, 24, 'P', '피고 측 반박이 핵심을 비껴갔다고 봅니다', 2, 0, 0.342372, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -7590 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 630 MINUTE)),
  (618, 34, 14, 'D', '착각은 누구나 하죠', 7, 2, 0.452583, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -7590 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 700 MINUTE)),
  (619, 34, 25, 'SETTLE', '둘 다 조금씩 양보하면 끝날 일', 4, 2, 0.299988, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -7590 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 770 MINUTE)),
  (620, 34, 11, 'P', '저라도 원고처럼 서운했을 것 같아요', 0, 2, 0.000000, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -7590 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 840 MINUTE)),
  (621, 34, 15, 'P', '최종변론에서 원고 쪽이 확실히 앞섰어요', 4, 0, 0.510100, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -7590 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 910 MINUTE)),
  (622, 34, 21, 'P', '피고 사정은 알겠는데 그래도 선은 넘었음', 0, 1, 0.000000, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -7590 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 980 MINUTE)),
  (623, 34, 33, 'P', '상식적으로 원고 편입니다', 4, 0, 0.510100, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -7590 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1050 MINUTE)),
  (624, 34, 34, 'P', '원고 측 진술이 더 구체적이었어요', 3, 2, 0.230720, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -7590 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1120 MINUTE)),
  (625, 34, 38, 'P', '원고 말에 한 표', 3, 0, 0.438494, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -7590 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1190 MINUTE)),
  (626, 34, 36, 'SETTLE', '다음부터 미리 말하기로 하면 될 듯', 0, 1, 0.000000, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -7590 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1260 MINUTE)),
  (627, 34, 26, 'P', '원고가 먼저 배려를 받았어야 하는 상황', 4, 2, 0.299988, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -7590 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1330 MINUTE)),
  (628, 34, 22, 'D', '원고가 조금 예민하게 받아들인 듯', 2, 1, 0.207655, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -7590 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1400 MINUTE)),
  (629, 34, 41, 'P', '피고 측 반박이 핵심을 비껴갔다고 봅니다', 0, 1, 0.000000, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -7590 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1470 MINUTE)),
  (630, 34, 4, 'P', '저라도 원고처럼 서운했을 것 같아요', 4, 1, 0.375528, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -7590 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1540 MINUTE)),
  (631, 34, 28, 'P', '최종변론에서 원고 쪽이 확실히 앞섰어요', 1, 2, 0.061490, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -7590 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1610 MINUTE)),
  (632, 35, 7, 'SETTLE', '앞으로 묻기로 했으면 됐다', 12, 1, 0.666855, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -6030 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 67 MINUTE)),
  (633, 35, 27, 'SETTLE', '후배들한테만 말해 주면 끝', 7, 1, 0.529105, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -6030 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 134 MINUTE)),
  (634, 35, 3, 'D', '경험은 피고 거잖아요', 4, 2, 0.299988, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -6030 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 202 MINUTE)),
  (635, 35, 38, 'P', '절반 넘게 고쳤으면 공동 작품', 16, 2, 0.671998, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -6030 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 269 MINUTE)),
  (636, 35, 29, 'P', '"합격 자소서"로 도는 건 선 넘음', 4, 1, 0.375528, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -6030 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 336 MINUTE)),
  (637, 35, 24, 'P', '최소한 물어봤어야', 15, 0, 0.796111, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -6030 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 403 MINUTE)),
  (638, 35, 19, 'P', '밤샘 첨삭은 아무나 못 함', 12, 2, 0.600581, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -6030 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 470 MINUTE)),
  (639, 35, 36, 'P', '상식적으로 원고 편입니다', 0, 0, 0.000000, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -6030 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 538 MINUTE)),
  (640, 35, 4, 'D', '후배들 도와준 건데', 6, 0, 0.609657, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -6030 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 605 MINUTE)),
  (641, 35, 23, 'SETTLE', '서로 사정이 있으니 화해 권고', 3, 0, 0.438494, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -6030 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 672 MINUTE)),
  (642, 35, 17, 'SETTLE', '둘 다 조금씩 양보하면 끝날 일', 3, 0, 0.438494, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -6030 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 739 MINUTE)),
  (643, 35, 8, 'P', '최종변론에서 원고 쪽이 확실히 앞섰어요', 1, 1, 0.094529, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -6030 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 806 MINUTE)),
  (644, 35, 13, 'SETTLE', '규칙을 새로 정하는 게 답이에요', 4, 2, 0.299988, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -6030 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 874 MINUTE)),
  (645, 35, 33, 'P', '원고가 먼저 배려를 받았어야 하는 상황', 1, 2, 0.061490, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -6030 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 941 MINUTE)),
  (646, 35, 12, 'D', '피고에게 납득할 만한 사정이 있었어요', 3, 0, 0.438494, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -6030 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1008 MINUTE)),
  (647, 35, 6, 'P', '저라도 원고처럼 서운했을 것 같아요', 1, 1, 0.094529, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -6030 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1075 MINUTE)),
  (648, 35, 5, 'P', '원고 측 진술이 더 구체적이었어요', 3, 1, 0.300636, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -6030 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1142 MINUTE)),
  (649, 35, 25, 'D', '원고 주장은 결과론 같아요', 0, 1, 0.000000, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -6030 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1210 MINUTE)),
  (650, 35, 10, 'P', '피고 측 반박이 핵심을 비껴갔다고 봅니다', 1, 2, 0.061490, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -6030 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1277 MINUTE)),
  (651, 35, 22, 'SETTLE', '이건 승패보다 대화가 먼저', 1, 2, 0.061490, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -6030 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1344 MINUTE)),
  (652, 35, 32, 'D', '피고 쪽 반박이 설득력 있었습니다', 0, 1, 0.000000, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -6030 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1411 MINUTE)),
  (653, 35, 2, 'P', '원고 말에 한 표', 3, 0, 0.438494, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -6030 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1478 MINUTE)),
  (654, 35, 41, 'SETTLE', '반반 책임이라고 봅니다', 0, 2, 0.000000, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -6030 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1546 MINUTE)),
  (655, 35, 20, 'SETTLE', '다음부터 미리 말하기로 하면 될 듯', 2, 0, 0.342372, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -6030 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1613 MINUTE)),
  (656, 36, 33, 'P', '과일로 끝낼 문제가 아님', 6, 3, 0.354197, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -5940 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 67 MINUTE)),
  (657, 36, 25, 'P', '밤 10시 넘으면 매트 필수', 5, 4, 0.266647, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -5940 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 134 MINUTE)),
  (658, 36, 11, 'P', '1.5cm 매트는 거의 효과 없어요', 3, 1, 0.300636, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -5940 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 202 MINUTE)),
  (659, 36, 17, 'P', '소음 기록까지 있으면 원고 승', 11, 0, 0.741160, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -5940 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 269 MINUTE)),
  (660, 36, 8, 'D', '아이 키우는 집 사정도 이해해야', 10, 3, 0.497431, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -5940 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 336 MINUTE)),
  (661, 36, 27, 'P', '관리사무소 통해 말한 원고가 매너 있음', 8, 0, 0.675584, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -5940 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 403 MINUTE)),
  (662, 36, 41, 'P', '최종변론에서 원고 쪽이 확실히 앞섰어요', 3, 0, 0.438494, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -5940 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 470 MINUTE)),
  (663, 36, 23, 'SETTLE', '매트 깔고 한 달 지켜보기', 15, 4, 0.566653, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -5940 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 538 MINUTE)),
  (664, 36, 19, 'D', '일주일은 너무 짧아요', 9, 1, 0.595844, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -5940 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 605 MINUTE)),
  (665, 36, 2, 'P', '원고가 먼저 배려를 받았어야 하는 상황', 4, 0, 0.510100, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -5940 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 672 MINUTE)),
  (666, 36, 16, 'SETTLE', '서로 노력하면 될 듯', 4, 1, 0.375528, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -5940 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 739 MINUTE)),
  (667, 36, 15, 'P', '원고 측 진술이 더 구체적이었어요', 3, 0, 0.438494, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -5940 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 806 MINUTE)),
  (668, 36, 4, 'P', '저라도 원고처럼 서운했을 것 같아요', 4, 0, 0.510100, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -5940 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 874 MINUTE)),
  (669, 36, 13, 'SETTLE', '누가 이겨도 관계만 상할 듯', 0, 1, 0.000000, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -5940 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 941 MINUTE)),
  (670, 36, 28, 'P', '상식적으로 원고 편입니다', 4, 0, 0.510100, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -5940 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1008 MINUTE)),
  (671, 36, 12, 'P', '피고 사정은 알겠는데 그래도 선은 넘었음', 4, 0, 0.510100, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -5940 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1075 MINUTE)),
  (672, 36, 24, 'P', '원고 말에 한 표', 1, 1, 0.094529, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -5940 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1142 MINUTE)),
  (673, 36, 18, 'P', '피고 측 반박이 핵심을 비껴갔다고 봅니다', 3, 0, 0.438494, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -5940 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1210 MINUTE)),
  (674, 36, 32, 'SETTLE', '다음부터 미리 말하기로 하면 될 듯', 3, 1, 0.300636, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -5940 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1277 MINUTE)),
  (675, 36, 14, 'P', '최종변론에서 원고 쪽이 확실히 앞섰어요', 4, 1, 0.375528, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -5940 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1344 MINUTE)),
  (676, 36, 21, 'P', '원고가 먼저 배려를 받았어야 하는 상황', 2, 0, 0.342372, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -5940 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1411 MINUTE)),
  (677, 36, 35, 'SETTLE', '이건 승패보다 대화가 먼저', 4, 1, 0.375528, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -5940 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1478 MINUTE)),
  (678, 36, 30, 'D', '피고 쪽 반박이 설득력 있었습니다', 4, 2, 0.299988, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -5940 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1546 MINUTE)),
  (679, 36, 38, 'SETTLE', '둘 다 조금씩 양보하면 끝날 일', 4, 0, 0.510100, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -5940 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1613 MINUTE)),
  (680, 37, 27, 'SETTLE', '같이 정리하면 끝', 6, 4, 0.312670, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -4650 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 65 MINUTE)),
  (681, 37, 20, 'P', '한 달은 너무 빨라요', 15, 1, 0.716707, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -4650 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 129 MINUTE)),
  (682, 37, 36, 'D', '부모님 집이니 부모님 마음', 5, 0, 0.565509, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -4650 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 194 MINUTE)),
  (683, 37, 14, 'P', '전화 한 통이면 됐을 텐데', 9, 4, 0.423689, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -4650 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 258 MINUTE)),
  (684, 37, 39, 'P', '20년 산 방인데 정리할 기회는 줘야', 5, 0, 0.565509, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -4650 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 323 MINUTE)),
  (685, 37, 26, 'P', '편지 상자 어딨는지도 모르는 건 슬픔', 4, 4, 0.215213, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -4650 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 388 MINUTE)),
  (686, 37, 24, 'D', '독립했으면 방은 정리되는 거', 4, 4, 0.215213, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -4650 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 452 MINUTE)),
  (687, 37, 37, 'D', '김장철이면 이해됨', 12, 4, 0.505012, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -4650 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 517 MINUTE)),
  (688, 37, 2, 'D', '저도 피고처럼 했을 것 같아요', 3, 1, 0.300636, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -4650 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 582 MINUTE)),
  (689, 37, 3, 'SETTLE', '서로 섭섭한 거 풀면 될 듯', 15, 4, 0.566653, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -4650 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 646 MINUTE)),
  (690, 37, 40, 'P', '원고 측 진술이 더 구체적이었어요', 2, 2, 0.150036, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -4650 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 711 MINUTE)),
  (691, 37, 17, 'SETTLE', '둘 다 조금씩 양보하면 끝날 일', 2, 1, 0.207655, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -4650 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 775 MINUTE)),
  (692, 37, 19, 'P', '원고 말에 한 표', 1, 0, 0.206543, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -4650 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 840 MINUTE)),
  (693, 37, 16, 'D', '원고 주장은 결과론 같아요', 2, 2, 0.150036, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -4650 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 905 MINUTE)),
  (694, 37, 31, 'D', '피고에게 납득할 만한 사정이 있었어요', 2, 1, 0.207655, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -4650 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 969 MINUTE)),
  (695, 37, 29, 'P', '원고가 먼저 배려를 받았어야 하는 상황', 1, 1, 0.094529, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -4650 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1034 MINUTE)),
  (696, 37, 22, 'P', '피고 사정은 알겠는데 그래도 선은 넘었음', 1, 1, 0.094529, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -4650 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1098 MINUTE)),
  (697, 37, 25, 'SETTLE', '규칙을 새로 정하는 게 답이에요', 2, 2, 0.150036, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -4650 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1163 MINUTE)),
  (698, 37, 13, 'P', '상식적으로 원고 편입니다', 1, 1, 0.094529, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -4650 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1228 MINUTE)),
  (699, 37, 10, 'P', '저라도 원고처럼 서운했을 것 같아요', 4, 2, 0.299988, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -4650 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1292 MINUTE)),
  (700, 37, 33, 'P', '피고 측 반박이 핵심을 비껴갔다고 봅니다', 4, 1, 0.375528, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -4650 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1357 MINUTE)),
  (701, 37, 18, 'D', '원고가 조금 예민하게 받아들인 듯', 0, 1, 0.000000, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -4650 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1422 MINUTE)),
  (702, 37, 8, 'SETTLE', '반반 책임이라고 봅니다', 0, 0, 0.000000, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -4650 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1486 MINUTE)),
  (703, 37, 35, 'P', '최종변론에서 원고 쪽이 확실히 앞섰어요', 2, 2, 0.150036, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -4650 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1551 MINUTE)),
  (704, 37, 15, 'P', '원고 측 진술이 더 구체적이었어요', 3, 0, 0.438494, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -4650 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1615 MINUTE)),
  (705, 38, 25, 'SETTLE', '반반 나누면 깔끔', 10, 2, 0.551964, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -3120 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 67 MINUTE)),
  (706, 38, 8, 'SETTLE', '7만 5천 원이 딱 맞는 듯', 5, 1, 0.436491, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -3120 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 134 MINUTE)),
  (707, 38, 33, 'SETTLE', '위험은 넷이 같이 진 거', 5, 0, 0.565509, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -3120 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 202 MINUTE)),
  (708, 38, 2, 'SETTLE', '피고가 먼저 말했으면 좋았을 텐데', 5, 4, 0.266647, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -3120 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 269 MINUTE)),
  (709, 38, 32, 'D', '출장 지시는 어쩔 수 없음', 10, 3, 0.497431, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -3120 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 336 MINUTE)),
  (710, 38, 34, 'D', '방 넓게 썼잖아요', 14, 1, 0.701829, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -3120 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 403 MINUTE)),
  (711, 38, 23, 'SETTLE', '다음 여행 숙소 예약 피고가 하는 걸로', 5, 2, 0.358929, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -3120 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 470 MINUTE)),
  (712, 38, 7, 'D', '이 정도는 서로 이해하고 넘어갈 일', 0, 0, 0.000000, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -3120 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 538 MINUTE)),
  (713, 38, 27, 'P', '환불 안 되는 거 알고 예약했잖아', 8, 4, 0.390618, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -3120 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 605 MINUTE)),
  (714, 38, 36, 'P', '셋이 5만 원씩 떠안은 건 사실', 8, 0, 0.675584, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -3120 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 672 MINUTE)),
  (715, 38, 5, 'SETTLE', '누가 이겨도 관계만 상할 듯', 0, 2, 0.000000, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -3120 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 739 MINUTE)),
  (716, 38, 17, 'SETTLE', '양쪽 다 일리가 있어요', 1, 2, 0.061490, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -3120 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 806 MINUTE)),
  (717, 38, 14, 'D', '피고 쪽 반박이 설득력 있었습니다', 1, 0, 0.206543, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -3120 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 874 MINUTE)),
  (718, 38, 4, 'P', '출장은 안타깝지만 돈은 돈', 8, 2, 0.490157, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -3120 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 941 MINUTE)),
  (719, 38, 30, 'P', '원고 측 진술이 더 구체적이었어요', 4, 2, 0.299988, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -3120 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1008 MINUTE)),
  (720, 38, 26, 'SETTLE', '이건 승패보다 대화가 먼저', 2, 2, 0.150036, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -3120 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1075 MINUTE)),
  (721, 38, 22, 'D', '피고에게 납득할 만한 사정이 있었어요', 3, 1, 0.300636, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -3120 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1142 MINUTE)),
  (722, 38, 24, 'SETTLE', '다음부터 미리 말하기로 하면 될 듯', 2, 0, 0.342372, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -3120 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1210 MINUTE)),
  (723, 38, 21, 'P', '원고 말에 한 표', 0, 2, 0.000000, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -3120 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1277 MINUTE)),
  (724, 38, 29, 'P', '최종변론에서 원고 쪽이 확실히 앞섰어요', 2, 2, 0.150036, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -3120 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1344 MINUTE)),
  (725, 38, 31, 'SETTLE', '반반 책임이라고 봅니다', 0, 1, 0.000000, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -3120 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1411 MINUTE)),
  (726, 38, 6, 'SETTLE', '둘 다 조금씩 양보하면 끝날 일', 3, 0, 0.438494, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -3120 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1478 MINUTE)),
  (727, 38, 18, 'P', '피고 사정은 알겠는데 그래도 선은 넘었음', 2, 1, 0.207655, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -3120 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1546 MINUTE)),
  (728, 38, 15, 'SETTLE', '서로 사정이 있으니 화해 권고', 3, 1, 0.300636, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -3120 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1613 MINUTE)),
  (729, 39, 18, 'P', '시청 기록 남는 거 생각하면 끊어야죠', 9, 1, 0.595844, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -3000 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 67 MINUTE)),
  (730, 39, 30, 'P', '그게 뭐가 문제냐는 반응이 문제', 14, 4, 0.547850, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -3000 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 134 MINUTE)),
  (731, 39, 2, 'P', '돈 아끼려고 전 애인 계정 쓰는 건 좀...', 8, 3, 0.434350, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -3000 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 202 MINUTE)),
  (732, 39, 32, 'P', '프로필 선택할 때마다 그 이름 보는 거 싫을 듯', 15, 3, 0.607775, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -3000 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 269 MINUTE)),
  (733, 39, 37, 'SETTLE', '구독료 반반으로 해결', 13, 1, 0.685307, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -3000 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 336 MINUTE)),
  (734, 39, 22, 'P', '반반 내자는 원고가 천사', 14, 2, 0.639767, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -3000 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 403 MINUTE)),
  (735, 39, 8, 'P', '원고 측 진술이 더 구체적이었어요', 3, 1, 0.300636, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -3000 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 470 MINUTE)),
  (736, 39, 29, 'D', '계정은 그냥 계정', 14, 3, 0.589701, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -3000 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 538 MINUTE)),
  (737, 39, 38, 'P', '원고가 먼저 배려를 받았어야 하는 상황', 2, 0, 0.342372, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -3000 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 605 MINUTE)),
  (738, 39, 20, 'P', '원고 말에 한 표', 2, 1, 0.207655, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -3000 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 672 MINUTE)),
  (739, 39, 9, 'SETTLE', '새 계정 만들고 끝내자', 15, 2, 0.656632, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -3000 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 739 MINUTE)),
  (740, 39, 33, 'P', '피고 사정은 알겠는데 그래도 선은 넘었음', 3, 0, 0.438494, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -3000 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 806 MINUTE)),
  (741, 39, 5, 'P', '저라도 원고처럼 서운했을 것 같아요', 4, 2, 0.299988, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -3000 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 874 MINUTE)),
  (742, 39, 40, 'P', '최종변론에서 원고 쪽이 확실히 앞섰어요', 4, 0, 0.510100, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -3000 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 941 MINUTE)),
  (743, 39, 10, 'P', '상식적으로 원고 편입니다', 3, 2, 0.230720, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -3000 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1008 MINUTE)),
  (744, 39, 25, 'P', '피고 측 반박이 핵심을 비껴갔다고 봅니다', 2, 0, 0.342372, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -3000 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1075 MINUTE)),
  (745, 39, 39, 'P', '원고 측 진술이 더 구체적이었어요', 2, 1, 0.207655, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -3000 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1142 MINUTE)),
  (746, 39, 16, 'SETTLE', '둘 다 조금씩 양보하면 끝날 일', 2, 0, 0.342372, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -3000 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1210 MINUTE)),
  (747, 39, 31, 'D', '연락 안 하면 된 거 아닌가', 9, 4, 0.423689, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -3000 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1277 MINUTE)),
  (748, 39, 23, 'D', '저도 피고처럼 했을 것 같아요', 0, 2, 0.000000, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -3000 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1344 MINUTE)),
  (749, 39, 13, 'SETTLE', '다음부터 미리 말하기로 하면 될 듯', 4, 0, 0.510100, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -3000 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1411 MINUTE)),
  (750, 39, 36, 'P', '원고가 먼저 배려를 받았어야 하는 상황', 3, 0, 0.438494, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -3000 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1478 MINUTE)),
  (751, 39, 24, 'P', '원고 말에 한 표', 4, 1, 0.375528, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -3000 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1546 MINUTE)),
  (752, 39, 17, 'SETTLE', '서로 사정이 있으니 화해 권고', 0, 1, 0.000000, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -3000 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1613 MINUTE)),
  (753, 40, 3, 'SETTLE', '물어보기만 했으면 끝', 8, 4, 0.390618, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -1500 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 67 MINUTE)),
  (754, 40, 14, 'P', '내 소식은 내가 말하는 거', 5, 2, 0.358929, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -1500 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 134 MINUTE)),
  (755, 40, 34, 'SETTLE', '서로 미안하다 하고 끝내자', 11, 1, 0.646114, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -1500 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 202 MINUTE)),
  (756, 40, 27, 'P', '회사에 말하기 전이면 큰일 날 뻔', 9, 1, 0.595844, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -1500 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 269 MINUTE)),
  (757, 40, 15, 'P', '한 명한테만 말한 게 신호잖아요', 3, 0, 0.438494, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -1500 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 336 MINUTE)),
  (758, 40, 25, 'P', '좋은 소식도 알리는 순서가 있음', 4, 0, 0.510100, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -1500 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 403 MINUTE)),
  (759, 40, 22, 'SETTLE', '규칙을 새로 정하는 게 답이에요', 1, 2, 0.061490, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -1500 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 470 MINUTE)),
  (760, 40, 2, 'P', '상식적으로 원고 편입니다', 4, 2, 0.299988, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -1500 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 538 MINUTE)),
  (761, 40, 6, 'P', '원고 측 진술이 더 구체적이었어요', 2, 1, 0.207655, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -1500 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 605 MINUTE)),
  (762, 40, 17, 'P', '최종변론에서 원고 쪽이 확실히 앞섰어요', 1, 2, 0.061490, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -1500 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 672 MINUTE)),
  (763, 40, 23, 'SETTLE', '서로 사정이 있으니 화해 권고', 4, 2, 0.299988, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -1500 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 739 MINUTE)),
  (764, 40, 38, 'P', '저라도 원고처럼 서운했을 것 같아요', 4, 1, 0.375528, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -1500 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 806 MINUTE)),
  (765, 40, 7, 'D', '축하하려던 건데...', 6, 0, 0.609657, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -1500 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 874 MINUTE)),
  (766, 40, 35, 'P', '피고 사정은 알겠는데 그래도 선은 넘었음', 2, 0, 0.342372, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -1500 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 941 MINUTE)),
  (767, 40, 41, 'D', '비밀이라고 안 했으면 모를 수도', 15, 2, 0.656632, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -1500 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1008 MINUTE)),
  (768, 40, 4, 'D', '최종변론 듣고 피고로 마음 굳힘', 4, 1, 0.375528, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -1500 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1075 MINUTE)),
  (769, 40, 39, 'P', '피고 측 반박이 핵심을 비껴갔다고 봅니다', 2, 0, 0.342372, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -1500 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1142 MINUTE)),
  (770, 40, 18, 'D', '피고에게 납득할 만한 사정이 있었어요', 3, 2, 0.230720, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -1500 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1210 MINUTE)),
  (771, 40, 20, 'P', '원고 말에 한 표', 4, 0, 0.510100, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -1500 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1277 MINUTE)),
  (772, 40, 5, 'P', '원고가 먼저 배려를 받았어야 하는 상황', 2, 0, 0.342372, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -1500 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1344 MINUTE)),
  (773, 40, 10, 'P', '상식적으로 원고 편입니다', 2, 2, 0.150036, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -1500 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1411 MINUTE)),
  (774, 40, 21, 'P', '원고 측 진술이 더 구체적이었어요', 1, 0, 0.206543, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -1500 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1478 MINUTE)),
  (775, 40, 24, 'P', '최종변론에서 원고 쪽이 확실히 앞섰어요', 2, 1, 0.207655, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -1500 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1546 MINUTE)),
  (776, 40, 36, 'P', '저라도 원고처럼 서운했을 것 같아요', 2, 1, 0.207655, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -1500 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1613 MINUTE)),
  (777, 41, 9, 'SETTLE', '카드 한 장이랑 같이 주면 됨', 10, 0, 0.722460, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -180 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 67 MINUTE)),
  (778, 41, 33, 'P', '현금 달라는 순간 선물이 아니라 송금', 7, 3, 0.396773, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -180 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 134 MINUTE)),
  (779, 41, 41, 'P', '사정 말 안 하고 계좌번호 내민 게 문제', 12, 4, 0.505012, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -180 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 202 MINUTE)),
  (780, 41, 22, 'P', '선물은 주는 사람이 고르는 거', 5, 3, 0.305738, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -180 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 269 MINUTE)),
  (781, 41, 34, 'D', '필요한 거 받는 게 최고의 선물', 9, 1, 0.595844, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -180 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 336 MINUTE)),
  (782, 41, 32, 'SETTLE', '절충안 좋네요', 4, 3, 0.250454, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -180 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 403 MINUTE)),
  (783, 41, 27, 'D', '안 쓰는 선물보다 현금이 낫지', 14, 4, 0.547850, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -180 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 470 MINUTE)),
  (784, 41, 36, 'D', '노트북 고장 났으면 이해함', 10, 0, 0.722460, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -180 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 538 MINUTE)),
  (785, 41, 37, 'P', '작년 선물 안 쓴다는 말은 서운하다', 15, 4, 0.566653, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -180 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 605 MINUTE)),
  (786, 41, 31, 'D', '피고에게 납득할 만한 사정이 있었어요', 4, 2, 0.299988, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -180 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 672 MINUTE)),
  (787, 41, 4, 'SETTLE', '다음부터 미리 말하기로 하면 될 듯', 1, 0, 0.206543, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -180 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 739 MINUTE)),
  (788, 41, 20, 'P', '원고가 먼저 배려를 받았어야 하는 상황', 0, 0, 0.000000, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -180 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 806 MINUTE)),
  (789, 41, 8, 'D', '원고가 조금 예민하게 받아들인 듯', 4, 0, 0.510100, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -180 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 874 MINUTE)),
  (790, 41, 16, 'SETTLE', '누가 이겨도 관계만 상할 듯', 2, 1, 0.207655, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -180 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 941 MINUTE)),
  (791, 41, 6, 'P', '원고 측 진술이 더 구체적이었어요', 3, 2, 0.230720, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -180 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1008 MINUTE)),
  (792, 41, 35, 'SETTLE', '둘 다 조금씩 양보하면 끝날 일', 1, 1, 0.094529, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -180 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1075 MINUTE)),
  (793, 41, 23, 'P', '원고 말에 한 표', 1, 2, 0.061490, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -180 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1142 MINUTE)),
  (794, 41, 12, 'SETTLE', '양쪽 다 일리가 있어요', 2, 0, 0.342372, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -180 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1210 MINUTE)),
  (795, 41, 39, 'P', '피고 사정은 알겠는데 그래도 선은 넘었음', 0, 2, 0.000000, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -180 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1277 MINUTE)),
  (796, 41, 40, 'P', '저라도 원고처럼 서운했을 것 같아요', 4, 2, 0.299988, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -180 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1344 MINUTE)),
  (797, 41, 25, 'P', '상식적으로 원고 편입니다', 2, 1, 0.207655, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -180 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1411 MINUTE)),
  (798, 41, 2, 'P', '최종변론에서 원고 쪽이 확실히 앞섰어요', 1, 1, 0.094529, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -180 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1478 MINUTE)),
  (799, 41, 17, 'D', '피고 쪽 반박이 설득력 있었습니다', 3, 1, 0.300636, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -180 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1546 MINUTE)),
  (800, 41, 7, 'SETTLE', '반반 책임이라고 봅니다', 3, 0, 0.438494, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -180 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1613 MINUTE)),
  (801, 42, 25, 'SETTLE', '만나는 날 정하면 됨', 12, 1, 0.666855, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -90 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 62 MINUTE)),
  (802, 42, 41, 'SETTLE', '공동 양육 가능?', 15, 1, 0.716707, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -90 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 124 MINUTE)),
  (803, 42, 14, 'P', '실제로 키운 사람이 원고', 6, 1, 0.486865, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -90 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 187 MINUTE)),
  (804, 42, 24, 'SETTLE', '둘 다 조금씩 양보하면 끝날 일', 2, 2, 0.150036, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -90 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 249 MINUTE)),
  (805, 42, 15, 'D', '입양 서류는 피고 이름', 11, 1, 0.646114, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -90 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 311 MINUTE)),
  (806, 42, 18, 'D', '병원비 180만 원은 피고가 냄', 9, 2, 0.523014, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -90 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 373 MINUTE)),
  (807, 42, 37, 'P', '고양이가 원고 방에서 잔다잖아요', 5, 0, 0.565509, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -90 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 436 MINUTE)),
  (808, 42, 33, 'P', '매일 밥 주는 게 진짜 육묘', 6, 0, 0.609657, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -90 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 498 MINUTE)),
  (809, 42, 38, 'P', '시간도 돈만큼 중요', 3, 4, 0.158217, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -90 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 560 MINUTE)),
  (810, 42, 35, 'D', '주말엔 피고가 돌봤음', 14, 4, 0.547850, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -90 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 622 MINUTE)),
  (811, 42, 36, 'D', '저도 피고처럼 했을 것 같아요', 1, 1, 0.094529, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -90 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 684 MINUTE)),
  (812, 42, 8, 'SETTLE', '반반 책임이라고 봅니다', 3, 1, 0.300636, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -90 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 747 MINUTE)),
  (813, 42, 27, 'SETTLE', '규칙을 새로 정하는 게 답이에요', 2, 1, 0.207655, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -90 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 809 MINUTE)),
  (814, 42, 23, 'P', '원고 측 진술이 더 구체적이었어요', 2, 0, 0.342372, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -90 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 871 MINUTE)),
  (815, 42, 2, 'P', '피고 사정은 알겠는데 그래도 선은 넘었음', 2, 0, 0.342372, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -90 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 933 MINUTE)),
  (816, 42, 9, 'P', '상식적으로 원고 편입니다', 2, 2, 0.150036, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -90 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 996 MINUTE)),
  (817, 42, 7, 'D', '피고 편입니다', 1, 1, 0.094529, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -90 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1058 MINUTE)),
  (818, 42, 34, 'P', '피고 측 반박이 핵심을 비껴갔다고 봅니다', 4, 2, 0.299988, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -90 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1120 MINUTE)),
  (819, 42, 13, 'P', '저라도 원고처럼 서운했을 것 같아요', 4, 2, 0.299988, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -90 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1182 MINUTE)),
  (820, 42, 31, 'D', '원고가 조금 예민하게 받아들인 듯', 0, 0, 0.000000, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -90 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1244 MINUTE)),
  (821, 42, 28, 'P', '최종변론에서 원고 쪽이 확실히 앞섰어요', 4, 2, 0.299988, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -90 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1307 MINUTE)),
  (822, 42, 39, 'D', '피고 쪽 반박이 설득력 있었습니다', 4, 2, 0.299988, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -90 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1369 MINUTE)),
  (823, 42, 11, 'SETTLE', '다음부터 미리 말하기로 하면 될 듯', 0, 1, 0.000000, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -90 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1431 MINUTE)),
  (824, 42, 6, 'D', '이 정도는 서로 이해하고 넘어갈 일', 2, 0, 0.342372, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -90 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1493 MINUTE)),
  (825, 42, 29, 'P', '원고가 먼저 배려를 받았어야 하는 상황', 0, 0, 0.000000, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -90 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1556 MINUTE)),
  (826, 42, 21, 'D', '원고 주장은 결과론 같아요', 0, 1, 0.000000, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -90 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1618 MINUTE)),
  (827, 43, 23, 'P', '번호가 핵심이지', 16, 0, 0.806387, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 1200 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 67 MINUTE)),
  (828, 43, 15, 'SETTLE', '저녁 한 번 크게 쏘면 됨', 11, 4, 0.480491, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 1200 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 134 MINUTE)),
  (829, 43, 8, 'D', '돈 내고 산 사람이 주인', 10, 3, 0.497431, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 1200 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 202 MINUTE)),
  (830, 43, 29, 'D', '꽝이었으면 5천 원 나눴겠음?', 11, 2, 0.577648, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 1200 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 269 MINUTE)),
  (831, 43, 14, 'D', '장난으로 불러 준 거잖아요', 5, 1, 0.436491, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 1200 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 336 MINUTE)),
  (832, 43, 3, 'P', '커피 한 잔은 너무했다', 16, 4, 0.583978, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 1200 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 403 MINUTE)),
  (833, 43, 11, 'D', '약속 없었으면 끝', 8, 2, 0.490157, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 1200 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 470 MINUTE)),
  (834, 43, 21, 'D', '운에는 지분 없음', 9, 2, 0.523014, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 1200 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 538 MINUTE)),
  (835, 43, 32, 'P', '원고 측 진술이 더 구체적이었어요', 3, 1, 0.300636, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 1200 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 605 MINUTE)),
  (836, 43, 7, 'SETTLE', '10%쯤 나누면 훈훈할 듯', 16, 1, 0.730175, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 1200 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 672 MINUTE)),
  (837, 43, 34, 'D', '저도 피고처럼 했을 것 같아요', 2, 1, 0.207655, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 1200 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 739 MINUTE)),
  (838, 43, 33, 'SETTLE', '반반 책임이라고 봅니다', 1, 0, 0.206543, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 1200 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 806 MINUTE)),
  (839, 43, 13, 'D', '최종변론 듣고 피고로 마음 굳힘', 1, 0, 0.206543, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 1200 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 874 MINUTE)),
  (840, 43, 40, 'D', '피고 쪽 반박이 설득력 있었습니다', 4, 0, 0.510100, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 1200 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 941 MINUTE)),
  (841, 43, 10, 'D', '피고에게 납득할 만한 사정이 있었어요', 4, 0, 0.510100, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 1200 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1008 MINUTE)),
  (842, 43, 16, 'D', '원고 주장은 결과론 같아요', 3, 1, 0.300636, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 1200 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1075 MINUTE)),
  (843, 43, 28, 'D', '이 정도는 서로 이해하고 넘어갈 일', 2, 1, 0.207655, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 1200 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1142 MINUTE)),
  (844, 43, 9, 'D', '피고 편입니다', 2, 1, 0.207655, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 1200 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1210 MINUTE)),
  (845, 43, 38, 'D', '원고가 조금 예민하게 받아들인 듯', 4, 2, 0.299988, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 1200 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1277 MINUTE)),
  (846, 43, 36, 'SETTLE', '둘 다 조금씩 양보하면 끝날 일', 0, 1, 0.000000, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 1200 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1344 MINUTE)),
  (847, 43, 39, 'SETTLE', '다음부터 미리 말하기로 하면 될 듯', 4, 2, 0.299988, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 1200 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1411 MINUTE)),
  (848, 43, 5, 'D', '저도 피고처럼 했을 것 같아요', 4, 0, 0.510100, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 1200 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1478 MINUTE)),
  (849, 43, 12, 'D', '최종변론 듣고 피고로 마음 굳힘', 3, 0, 0.438494, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 1200 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1546 MINUTE)),
  (850, 43, 31, 'P', '원고가 먼저 배려를 받았어야 하는 상황', 3, 1, 0.300636, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 1200 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1613 MINUTE)),
  (851, 44, 7, 'SETTLE', '앞으로 반반이면 충분', 6, 1, 0.486865, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 1320 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 67 MINUTE)),
  (852, 44, 11, 'P', '4년 450만 원이면 나눠야죠', 6, 1, 0.486865, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 1320 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 134 MINUTE)),
  (853, 44, 14, 'P', '앞으로라도 반반이 맞음', 14, 0, 0.784683, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 1320 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 202 MINUTE)),
  (854, 44, 26, 'P', '고생했다가 먼저였어야', 14, 2, 0.639767, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 1320 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 269 MINUTE)),
  (855, 44, 5, 'SETTLE', '서로 고맙다 미안하다 하면 끝', 7, 0, 0.645661, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 1320 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 336 MINUTE)),
  (856, 44, 36, 'D', '말 안 하면 모르는 게 당연', 12, 3, 0.548141, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 1320 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 403 MINUTE)),
  (857, 44, 33, 'P', '혼자 내는 사람만 손해', 7, 1, 0.529105, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 1320 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 470 MINUTE)),
  (858, 44, 31, 'P', '원고 측 진술이 더 구체적이었어요', 0, 1, 0.000000, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 1320 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 538 MINUTE)),
  (859, 44, 32, 'P', '상식적으로 원고 편입니다', 0, 0, 0.000000, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 1320 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 605 MINUTE)),
  (860, 44, 37, 'P', '원고 말에 한 표', 0, 2, 0.000000, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 1320 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 672 MINUTE)),
  (861, 44, 39, 'P', '피고 측 반박이 핵심을 비껴갔다고 봅니다', 3, 0, 0.438494, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 1320 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 739 MINUTE)),
  (862, 44, 20, 'P', '저라도 원고처럼 서운했을 것 같아요', 0, 2, 0.000000, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 1320 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 806 MINUTE)),
  (863, 44, 28, 'SETTLE', '반반 책임이라고 봅니다', 0, 1, 0.000000, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 1320 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 874 MINUTE)),
  (864, 44, 9, 'D', '지난 4년치는 못 내지', 9, 1, 0.595844, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 1320 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 941 MINUTE)),
  (865, 44, 30, 'P', '피고 사정은 알겠는데 그래도 선은 넘었음', 2, 1, 0.207655, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 1320 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1008 MINUTE)),
  (866, 44, 12, 'SETTLE', '규칙을 새로 정하는 게 답이에요', 2, 1, 0.207655, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 1320 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1075 MINUTE)),
  (867, 44, 18, 'SETTLE', '서로 사정이 있으니 화해 권고', 2, 1, 0.207655, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 1320 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1142 MINUTE)),
  (868, 44, 23, 'SETTLE', '양쪽 다 일리가 있어요', 1, 2, 0.061490, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 1320 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1210 MINUTE)),
  (869, 44, 4, 'P', '최종변론에서 원고 쪽이 확실히 앞섰어요', 1, 2, 0.061490, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 1320 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1277 MINUTE)),
  (870, 44, 2, 'D', '최종변론 듣고 피고로 마음 굳힘', 4, 1, 0.375528, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 1320 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1344 MINUTE)),
  (871, 44, 38, 'P', '원고가 먼저 배려를 받았어야 하는 상황', 1, 0, 0.206543, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 1320 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1411 MINUTE)),
  (872, 44, 24, 'P', '원고 측 진술이 더 구체적이었어요', 2, 2, 0.150036, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 1320 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1478 MINUTE)),
  (873, 44, 15, 'SETTLE', '누가 이겨도 관계만 상할 듯', 1, 2, 0.061490, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 1320 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1546 MINUTE)),
  (874, 44, 19, 'P', '상식적으로 원고 편입니다', 3, 1, 0.300636, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 1320 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1613 MINUTE)),
  (875, 45, 2, 'P', '이름 써 있으면 남의 거', 6, 2, 0.409270, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 2430 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 70 MINUTE)),
  (876, 45, 39, 'P', '유통기한 당일은 먹을 수 있는 날', 3, 1, 0.300636, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 2430 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 140 MINUTE)),
  (877, 45, 16, 'D', '버려지느니 먹은 게 낫죠', 3, 4, 0.158217, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 2430 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 210 MINUTE)),
  (878, 45, 31, 'SETTLE', '푸딩 사주고 끝', 11, 0, 0.741160, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 2430 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 280 MINUTE)),
  (879, 45, 29, 'D', '3시에 정리하는 냉장고면 그럴 만함', 4, 2, 0.299988, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 2430 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 350 MINUTE)),
  (880, 45, 27, 'P', '메신저 한 줄이면 됐는데', 12, 4, 0.505012, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 2430 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 420 MINUTE)),
  (881, 45, 23, 'P', '먹고 나서 말 안 한 게 제일 문제', 16, 1, 0.730175, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 2430 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 490 MINUTE)),
  (882, 45, 40, 'SETTLE', '냉장고 규칙 만들면 해결', 10, 3, 0.497431, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 2430 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 560 MINUTE)),
  (883, 45, 20, 'D', '음식 낭비가 더 나쁨', 12, 0, 0.757499, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 2430 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 630 MINUTE)),
  (884, 45, 15, 'P', '저라도 원고처럼 서운했을 것 같아요', 1, 0, 0.206543, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 2430 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 700 MINUTE)),
  (885, 45, 5, 'D', '피고가 사준다고 했으니 된 거', 8, 4, 0.390618, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 2430 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 770 MINUTE)),
  (886, 45, 36, 'D', '저도 먹었을 듯', 11, 4, 0.480491, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 2430 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 840 MINUTE)),
  (887, 45, 28, 'D', '피고 편입니다', 3, 2, 0.230720, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 2430 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 910 MINUTE)),
  (888, 45, 10, 'D', '피고 쪽 반박이 설득력 있었습니다', 1, 2, 0.061490, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 2430 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 980 MINUTE)),
  (889, 45, 33, 'D', '원고 주장은 결과론 같아요', 4, 1, 0.375528, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 2430 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1050 MINUTE)),
  (890, 45, 13, 'P', '피고 사정은 알겠는데 그래도 선은 넘었음', 3, 0, 0.438494, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 2430 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1120 MINUTE)),
  (891, 45, 41, 'P', '원고 말에 한 표', 0, 0, 0.000000, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 2430 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1190 MINUTE)),
  (892, 45, 14, 'SETTLE', '둘 다 조금씩 양보하면 끝날 일', 0, 1, 0.000000, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 2430 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1260 MINUTE)),
  (893, 45, 38, 'D', '이 정도는 서로 이해하고 넘어갈 일', 3, 0, 0.438494, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 2430 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1330 MINUTE)),
  (894, 45, 12, 'P', '피고 측 반박이 핵심을 비껴갔다고 봅니다', 1, 2, 0.061490, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 2430 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1400 MINUTE)),
  (895, 45, 32, 'D', '원고가 조금 예민하게 받아들인 듯', 1, 2, 0.061490, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 2430 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1470 MINUTE)),
  (896, 45, 4, 'D', '피고에게 납득할 만한 사정이 있었어요', 2, 0, 0.342372, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 2430 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1540 MINUTE)),
  (897, 45, 24, 'SETTLE', '다음부터 미리 말하기로 하면 될 듯', 3, 2, 0.230720, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 2430 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1610 MINUTE)),
  (898, 46, 30, 'P', '녹음까지 있으면 아이디어 출처는 확실', 13, 0, 0.771898, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 2700 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 67 MINUTE)),
  (899, 46, 5, 'D', '아이디어보다 실행이 백배 어려움', 12, 0, 0.757499, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 2700 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 134 MINUTE)),
  (900, 46, 22, 'D', '"잘 해 봐"라고 했잖아요', 14, 4, 0.547850, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 2700 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 202 MINUTE)),
  (901, 46, 24, 'D', '퇴직금 2천만 원 건 사람이 주인', 5, 1, 0.436491, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 2700 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 269 MINUTE)),
  (902, 46, 20, 'D', '술자리 아이디어마다 지분 주면 끝이 없음', 4, 2, 0.299988, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 2700 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 336 MINUTE)),
  (903, 46, 28, 'D', '최종변론 듣고 피고로 마음 굳힘', 2, 1, 0.207655, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 2700 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 403 MINUTE)),
  (904, 46, 14, 'D', '피고에게 납득할 만한 사정이 있었어요', 1, 0, 0.206543, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 2700 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 470 MINUTE)),
  (905, 46, 38, 'D', '원고 주장은 결과론 같아요', 1, 2, 0.061490, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 2700 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 538 MINUTE)),
  (906, 46, 35, 'SETTLE', '자문 지분 1~2%면 적당', 13, 2, 0.621175, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 2700 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 605 MINUTE)),
  (907, 46, 40, 'SETTLE', '감사 표시는 해야지', 5, 0, 0.565509, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 2700 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 672 MINUTE)),
  (908, 46, 12, 'P', '투자 받으면 말 바뀌는 거 아님?', 14, 0, 0.784683, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 2700 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 739 MINUTE)),
  (909, 46, 4, 'D', '저도 피고처럼 했을 것 같아요', 1, 2, 0.061490, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 2700 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 806 MINUTE)),
  (910, 46, 32, 'P', '10%가 과하진 않은 듯', 8, 1, 0.564994, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 2700 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 874 MINUTE)),
  (911, 46, 9, 'D', '피고 쪽 반박이 설득력 있었습니다', 0, 0, 0.000000, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 2700 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 941 MINUTE)),
  (912, 46, 33, 'SETTLE', '다음부터 미리 말하기로 하면 될 듯', 3, 2, 0.230720, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 2700 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1008 MINUTE)),
  (913, 46, 31, 'P', '저라도 원고처럼 서운했을 것 같아요', 1, 2, 0.061490, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 2700 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1075 MINUTE)),
  (914, 46, 11, 'P', '원고 측 진술이 더 구체적이었어요', 4, 2, 0.299988, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 2700 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1142 MINUTE)),
  (915, 46, 10, 'D', '피고 편입니다', 4, 1, 0.375528, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 2700 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1210 MINUTE)),
  (916, 46, 18, 'P', '원고 말에 한 표', 0, 1, 0.000000, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 2700 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1277 MINUTE)),
  (917, 46, 7, 'D', '원고가 조금 예민하게 받아들인 듯', 2, 2, 0.150036, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 2700 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1344 MINUTE)),
  (918, 46, 15, 'SETTLE', '반반 책임이라고 봅니다', 3, 0, 0.438494, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 2700 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1411 MINUTE)),
  (919, 46, 34, 'SETTLE', '이건 승패보다 대화가 먼저', 3, 1, 0.300636, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 2700 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1478 MINUTE)),
  (920, 46, 36, 'P', '상식적으로 원고 편입니다', 4, 0, 0.510100, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 2700 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1546 MINUTE)),
  (921, 46, 25, 'D', '이 정도는 서로 이해하고 넘어갈 일', 1, 0, 0.206543, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 2700 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1613 MINUTE)),
  (922, 47, 13, 'D', '사귀기 전 계획이면 혼자 가도 됨', 12, 4, 0.505012, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 4110 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 67 MINUTE)),
  (923, 47, 39, 'D', '매일 영통하고 선물까지 사 왔는데', 9, 2, 0.523014, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 4110 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 134 MINUTE)),
  (924, 47, 23, 'P', '출국 사흘 전에 말한 건 너무 늦음', 7, 1, 0.529105, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 4110 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 202 MINUTE)),
  (925, 47, 36, 'SETTLE', '다음 여행 같이 가면 끝', 6, 1, 0.486865, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 4110 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 269 MINUTE)),
  (926, 47, 32, 'SETTLE', '늦게 말한 것만 사과하면 될 듯', 11, 4, 0.480491, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 4110 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 336 MINUTE)),
  (927, 47, 33, 'D', '혼자만의 시간도 필요하죠', 4, 2, 0.299988, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 4110 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 403 MINUTE)),
  (928, 47, 2, 'D', '1인실 게하 잡은 거 보면 진짜 쉬러 간 거', 11, 0, 0.741160, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 4110 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 470 MINUTE)),
  (929, 47, 19, 'P', '같이 가자는 말은 못 해도 미리 말은 했어야', 4, 3, 0.250454, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 4110 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 538 MINUTE)),
  (930, 47, 24, 'D', '사귄 지 한 달이면 이해해야', 3, 0, 0.438494, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 4110 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 605 MINUTE)),
  (931, 47, 37, 'D', '피고 쪽 반박이 설득력 있었습니다', 2, 2, 0.150036, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 4110 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 672 MINUTE)),
  (932, 47, 40, 'D', '피고 편입니다', 4, 2, 0.299988, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 4110 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 739 MINUTE)),
  (933, 47, 38, 'P', '원고 말에 한 표', 3, 0, 0.438494, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 4110 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 806 MINUTE)),
  (934, 47, 25, 'D', '저도 피고처럼 했을 것 같아요', 1, 2, 0.061490, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 4110 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 874 MINUTE)),
  (935, 47, 11, 'D', '원고 주장은 결과론 같아요', 0, 2, 0.000000, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 4110 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 941 MINUTE)),
  (936, 47, 29, 'D', '피고에게 납득할 만한 사정이 있었어요', 4, 2, 0.299988, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 4110 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1008 MINUTE)),
  (937, 47, 26, 'D', '이 정도는 서로 이해하고 넘어갈 일', 4, 0, 0.510100, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 4110 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1075 MINUTE)),
  (938, 47, 8, 'D', '원고가 조금 예민하게 받아들인 듯', 1, 0, 0.206543, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 4110 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1142 MINUTE)),
  (939, 47, 28, 'P', '상식적으로 원고 편입니다', 2, 1, 0.207655, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 4110 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1210 MINUTE)),
  (940, 47, 9, 'P', '원고가 먼저 배려를 받았어야 하는 상황', 4, 0, 0.510100, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 4110 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1277 MINUTE)),
  (941, 47, 34, 'SETTLE', '반반 책임이라고 봅니다', 3, 1, 0.300636, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 4110 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1344 MINUTE)),
  (942, 47, 6, 'D', '최종변론 듣고 피고로 마음 굳힘', 0, 0, 0.000000, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 4110 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1411 MINUTE)),
  (943, 47, 4, 'SETTLE', '서로 사정이 있으니 화해 권고', 0, 2, 0.000000, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 4110 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1478 MINUTE)),
  (944, 47, 31, 'SETTLE', '규칙을 새로 정하는 게 답이에요', 0, 0, 0.000000, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 4110 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1546 MINUTE)),
  (945, 47, 16, 'SETTLE', '양쪽 다 일리가 있어요', 2, 1, 0.207655, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 4110 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1613 MINUTE)),
  (946, 48, 20, 'D', '받은 선물은 내 거', 3, 4, 0.158217, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 4200 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 67 MINUTE)),
  (947, 48, 15, 'D', '안 쓰고 썩히는 것보다 나음', 5, 2, 0.358929, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 4200 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 134 MINUTE)),
  (948, 48, 8, 'P', '일주일은 너무 빠름', 14, 4, 0.547850, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 4200 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 202 MINUTE)),
  (949, 48, 30, 'P', '같은 동네에 올린 건 실수 치고 큼', 10, 4, 0.453505, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 4200 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 269 MINUTE)),
  (950, 48, 26, 'D', '원고가 조금 예민하게 받아들인 듯', 3, 1, 0.300636, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 4200 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 336 MINUTE)),
  (951, 48, 38, 'P', '최소한 물어는 봤어야', 10, 1, 0.622635, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 4200 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 403 MINUTE)),
  (952, 48, 27, 'D', '원고 주장은 결과론 같아요', 0, 1, 0.000000, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 4200 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 470 MINUTE)),
  (953, 48, 13, 'P', '두 주 고민한 선물인데...', 4, 0, 0.510100, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 4200 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 538 MINUTE)),
  (954, 48, 35, 'SETTLE', '사과하고 밥 한 번', 7, 2, 0.452583, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 4200 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 605 MINUTE)),
  (955, 48, 31, 'D', '저도 피고처럼 했을 것 같아요', 4, 0, 0.510100, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 4200 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 672 MINUTE)),
  (956, 48, 29, 'D', '피고 편입니다', 2, 0, 0.342372, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 4200 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 739 MINUTE)),
  (957, 48, 22, 'SETTLE', '다음부터 겹치면 말하기로 하면 끝', 3, 3, 0.187613, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 4200 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 806 MINUTE)),
  (958, 48, 25, 'P', '원고가 먼저 배려를 받았어야 하는 상황', 0, 2, 0.000000, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 4200 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 874 MINUTE)),
  (959, 48, 36, 'P', '최종변론에서 원고 쪽이 확실히 앞섰어요', 3, 1, 0.300636, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 4200 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 941 MINUTE)),
  (960, 48, 5, 'P', '원고 측 진술이 더 구체적이었어요', 2, 1, 0.207655, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 4200 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1008 MINUTE)),
  (961, 48, 39, 'P', '피고 사정은 알겠는데 그래도 선은 넘었음', 2, 1, 0.207655, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 4200 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1075 MINUTE)),
  (962, 48, 2, 'SETTLE', '둘 다 조금씩 양보하면 끝날 일', 3, 0, 0.438494, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 4200 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1142 MINUTE)),
  (963, 48, 7, 'SETTLE', '반반 책임이라고 봅니다', 4, 1, 0.375528, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 4200 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1210 MINUTE)),
  (964, 48, 17, 'SETTLE', '규칙을 새로 정하는 게 답이에요', 1, 1, 0.094529, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 4200 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1277 MINUTE)),
  (965, 48, 37, 'P', '원고 말에 한 표', 1, 0, 0.206543, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 4200 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1344 MINUTE)),
  (966, 48, 6, 'P', '피고 측 반박이 핵심을 비껴갔다고 봅니다', 0, 0, 0.000000, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 4200 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1411 MINUTE)),
  (967, 48, 24, 'P', '상식적으로 원고 편입니다', 2, 0, 0.342372, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 4200 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1478 MINUTE)),
  (968, 48, 28, 'P', '저라도 원고처럼 서운했을 것 같아요', 4, 2, 0.299988, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 4200 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1546 MINUTE)),
  (969, 48, 33, 'P', '원고가 먼저 배려를 받았어야 하는 상황', 2, 1, 0.207655, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 4200 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1613 MINUTE)),
  (970, 49, 27, 'P', '하루 전 취소는 너무함', 5, 3, 0.305738, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 5400 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 67 MINUTE)),
  (971, 49, 15, 'SETTLE', '절반이 딱 맞음', 9, 2, 0.523014, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 5400 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 134 MINUTE)),
  (972, 49, 25, 'SETTLE', '늦게 알린 책임만큼 내면 될 듯', 5, 4, 0.266647, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 5400 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 202 MINUTE)),
  (973, 49, 18, 'SETTLE', '결혼식 안 간 원고도 아쉬움', 5, 4, 0.266647, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 5400 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 269 MINUTE)),
  (974, 49, 32, 'P', '사흘 전에 정해졌으면 바로 말했어야', 3, 4, 0.158217, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 5400 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 336 MINUTE)),
  (975, 49, 21, 'P', '레슨 받는 거 알았잖아요', 6, 3, 0.354197, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 5400 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 403 MINUTE)),
  (976, 49, 40, 'P', '원고가 먼저 배려를 받았어야 하는 상황', 0, 1, 0.000000, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 5400 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 470 MINUTE)),
  (977, 49, 33, 'D', '레슨은 본인 선택', 9, 3, 0.467690, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 5400 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 538 MINUTE)),
  (978, 49, 36, 'SETTLE', '서로 미안한 사건', 8, 2, 0.490157, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 5400 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 605 MINUTE)),
  (979, 49, 41, 'D', '신부 측 뜻이면 어쩔 수 없음', 10, 4, 0.453505, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 5400 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 672 MINUTE)),
  (980, 49, 24, 'D', '피고 편입니다', 2, 0, 0.342372, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 5400 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 739 MINUTE)),
  (981, 49, 3, 'SETTLE', '둘 다 조금씩 양보하면 끝날 일', 2, 2, 0.150036, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 5400 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 806 MINUTE)),
  (982, 49, 20, 'P', '최종변론에서 원고 쪽이 확실히 앞섰어요', 2, 1, 0.207655, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 5400 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 874 MINUTE)),
  (983, 49, 6, 'SETTLE', '다음부터 미리 말하기로 하면 될 듯', 2, 1, 0.207655, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 5400 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 941 MINUTE)),
  (984, 49, 13, 'SETTLE', '반반 책임이라고 봅니다', 3, 2, 0.230720, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 5400 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1008 MINUTE)),
  (985, 49, 19, 'D', '최종변론 듣고 피고로 마음 굳힘', 3, 2, 0.230720, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 5400 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1075 MINUTE)),
  (986, 49, 37, 'SETTLE', '누가 이겨도 관계만 상할 듯', 4, 1, 0.375528, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 5400 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1142 MINUTE)),
  (987, 49, 26, 'SETTLE', '양쪽 다 일리가 있어요', 2, 0, 0.342372, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 5400 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1210 MINUTE)),
  (988, 49, 22, 'SETTLE', '서로 사정이 있으니 화해 권고', 4, 0, 0.510100, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 5400 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1277 MINUTE)),
  (989, 49, 39, 'P', '원고 말에 한 표', 1, 1, 0.094529, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 5400 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1344 MINUTE)),
  (990, 49, 9, 'P', '상식적으로 원고 편입니다', 0, 0, 0.000000, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 5400 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1411 MINUTE)),
  (991, 49, 2, 'P', '피고 측 반박이 핵심을 비껴갔다고 봅니다', 0, 2, 0.000000, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 5400 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1478 MINUTE)),
  (992, 49, 23, 'SETTLE', '이건 승패보다 대화가 먼저', 4, 0, 0.510100, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 5400 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1546 MINUTE)),
  (993, 49, 11, 'P', '피고 사정은 알겠는데 그래도 선은 넘었음', 0, 0, 0.000000, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 5400 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1613 MINUTE)),
  (994, 50, 37, 'SETTLE', '효도에 순위가 어딨어요', 11, 0, 0.741160, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 5520 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 67 MINUTE)),
  (995, 50, 29, 'SETTLE', '돈도 시간도 둘 다 필요함', 6, 0, 0.609657, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 5520 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 134 MINUTE)),
  (996, 50, 6, 'SETTLE', '형이 고맙다고 한마디만 하면 끝', 9, 0, 0.700847, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 5520 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 202 MINUTE)),
  (997, 50, 25, 'SETTLE', '형의 미안함 듣고 울컥', 7, 0, 0.645661, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 5520 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 269 MINUTE)),
  (998, 50, 34, 'SETTLE', '둘 다 효자', 11, 0, 0.741160, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 5520 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 336 MINUTE)),
  (999, 50, 2, 'SETTLE', '누가 이겨도 관계만 상할 듯', 0, 2, 0.000000, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 5520 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 403 MINUTE)),
  (1000, 50, 38, 'SETTLE', '서로 사정이 있으니 화해 권고', 1, 2, 0.061490, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 5520 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 470 MINUTE)),
  (1001, 50, 33, 'SETTLE', '다음부터 미리 말하기로 하면 될 듯', 3, 1, 0.300636, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 5520 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 538 MINUTE)),
  (1002, 50, 30, 'SETTLE', '규칙을 새로 정하는 게 답이에요', 4, 2, 0.299988, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 5520 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 605 MINUTE)),
  (1003, 50, 31, 'P', '친척 앞에서 액수 꺼낸 건 선 넘음', 4, 1, 0.375528, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 5520 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 672 MINUTE)),
  (1004, 50, 24, 'SETTLE', '양쪽 다 일리가 있어요', 4, 0, 0.510100, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 5520 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 739 MINUTE)),
  (1005, 50, 20, 'SETTLE', '이건 승패보다 대화가 먼저', 1, 0, 0.206543, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 5520 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 806 MINUTE)),
  (1006, 50, 14, 'P', '매주 병원 모시고 가는 게 제일 힘든 일', 12, 2, 0.600581, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 5520 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 874 MINUTE)),
  (1007, 50, 40, 'SETTLE', '둘 다 조금씩 양보하면 끝날 일', 4, 1, 0.375528, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 5520 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 941 MINUTE)),
  (1008, 50, 8, 'P', '원고 말에 한 표', 3, 0, 0.438494, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 5520 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1008 MINUTE)),
  (1009, 50, 22, 'SETTLE', '반반 책임이라고 봅니다', 1, 0, 0.206543, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 5520 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1075 MINUTE)),
  (1010, 50, 9, 'D', '보일러 200만 원도 혼자 냈으면 인정해야', 12, 3, 0.548141, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 5520 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1142 MINUTE)),
  (1011, 50, 41, 'D', '최종변론 듣고 피고로 마음 굳힘', 0, 0, 0.000000, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 5520 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1210 MINUTE)),
  (1012, 50, 13, 'P', '피고 사정은 알겠는데 그래도 선은 넘었음', 1, 2, 0.061490, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 5520 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1277 MINUTE)),
  (1013, 50, 36, 'P', '원고 측 진술이 더 구체적이었어요', 0, 1, 0.000000, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 5520 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1344 MINUTE)),
  (1014, 50, 11, 'SETTLE', '누가 이겨도 관계만 상할 듯', 1, 1, 0.094529, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 5520 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1411 MINUTE)),
  (1015, 50, 5, 'SETTLE', '서로 사정이 있으니 화해 권고', 1, 0, 0.206543, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 5520 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1478 MINUTE)),
  (1016, 50, 15, 'P', '상식적으로 원고 편입니다', 3, 2, 0.230720, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 5520 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1546 MINUTE)),
  (1017, 50, 26, 'SETTLE', '다음부터 미리 말하기로 하면 될 듯', 1, 0, 0.206543, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 5520 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1613 MINUTE)),
  (1018, 51, 34, 'D', '머리에 저작권은 없죠', 9, 1, 0.595844, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 6540 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 67 MINUTE)),
  (1019, 51, 39, 'D', '따라 하는 건 칭찬', 4, 0, 0.510100, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 6540 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 134 MINUTE)),
  (1020, 51, 32, 'D', '같은 디자이너면 비슷해지는 게 당연', 7, 2, 0.452583, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 6540 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 202 MINUTE)),
  (1021, 51, 2, 'D', '기장 10cm 다르면 다른 머리', 4, 4, 0.215213, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 6540 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 269 MINUTE)),
  (1022, 51, 14, 'D', '좋아 보여서 따라 한 걸 뭐라 하기 어려움', 11, 4, 0.480491, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 6540 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 336 MINUTE)),
  (1023, 51, 37, 'P', '같은 팀이면 한 번은 물어봤어야', 12, 3, 0.548141, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 6540 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 403 MINUTE)),
  (1024, 51, 25, 'SETTLE', '색만 살짝 바꾸면 끝', 10, 1, 0.622635, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 6540 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 470 MINUTE)),
  (1025, 51, 11, 'D', '피고 편입니다', 1, 2, 0.061490, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 6540 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 538 MINUTE)),
  (1026, 51, 17, 'D', '저도 피고처럼 했을 것 같아요', 4, 2, 0.299988, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 6540 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 605 MINUTE)),
  (1027, 51, 38, 'SETTLE', '둘이 같이 미용실 가면 될 듯', 4, 4, 0.215213, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 6540 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 672 MINUTE)),
  (1028, 51, 22, 'D', '최종변론 듣고 피고로 마음 굳힘', 3, 1, 0.300636, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 6540 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 739 MINUTE)),
  (1029, 51, 13, 'SETTLE', '이건 승패보다 대화가 먼저', 4, 2, 0.299988, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 6540 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 806 MINUTE)),
  (1030, 51, 7, 'D', '이 정도는 서로 이해하고 넘어갈 일', 4, 1, 0.375528, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 6540 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 874 MINUTE)),
  (1031, 51, 40, 'D', '원고 주장은 결과론 같아요', 1, 1, 0.094529, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 6540 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 941 MINUTE)),
  (1032, 51, 16, 'P', '"머리에 저작권 있어?"는 선 넘음', 3, 1, 0.300636, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 6540 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1008 MINUTE)),
  (1033, 51, 27, 'SETTLE', '서로 사정이 있으니 화해 권고', 0, 2, 0.000000, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 6540 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1075 MINUTE)),
  (1034, 51, 12, 'D', '피고에게 납득할 만한 사정이 있었어요', 2, 2, 0.150036, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 6540 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1142 MINUTE)),
  (1035, 51, 8, 'D', '피고 쪽 반박이 설득력 있었습니다', 1, 1, 0.094529, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 6540 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1210 MINUTE)),
  (1036, 51, 5, 'D', '원고가 조금 예민하게 받아들인 듯', 1, 1, 0.094529, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 6540 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1277 MINUTE)),
  (1037, 51, 35, 'D', '피고 편입니다', 4, 0, 0.510100, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 6540 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1344 MINUTE)),
  (1038, 51, 18, 'P', '원고 말에 한 표', 2, 1, 0.207655, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 6540 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1411 MINUTE)),
  (1039, 51, 4, 'P', '저라도 원고처럼 서운했을 것 같아요', 2, 0, 0.342372, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 6540 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1478 MINUTE)),
  (1040, 51, 23, 'SETTLE', '규칙을 새로 정하는 게 답이에요', 3, 0, 0.438494, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 6540 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1546 MINUTE)),
  (1041, 51, 9, 'P', '상식적으로 원고 편입니다', 0, 1, 0.000000, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 6540 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1613 MINUTE)),
  (1042, 52, 31, 'P', '굳이 그 사례를 고른 게 문제', 6, 2, 0.409270, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 6900 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 70 MINUTE)),
  (1043, 52, 13, 'P', '이름 안 말해도 다 알잖아요', 14, 3, 0.589701, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 6900 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 140 MINUTE)),
  (1044, 52, 29, 'P', '그럴 거면 그때 말하지', 10, 2, 0.551964, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 6900 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 210 MINUTE)),
  (1045, 52, 8, 'SETTLE', '그때그때 말했으면 끝났을 일', 3, 0, 0.438494, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 6900 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 280 MINUTE)),
  (1046, 52, 21, 'P', '원고 측 진술이 더 구체적이었어요', 1, 1, 0.094529, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 6900 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 350 MINUTE)),
  (1047, 52, 28, 'SETTLE', '둘 다 이해 가요. 화해 권고', 13, 3, 0.569906, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 6900 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 420 MINUTE)),
  (1048, 52, 17, 'SETTLE', '피고가 이미 사과했으니 서로 털자', 13, 1, 0.685307, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 6900 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 490 MINUTE)),
  (1049, 52, 30, 'SETTLE', '다음부터 고친 건 바로 공유하기', 3, 4, 0.158217, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 6900 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 560 MINUTE)),
  (1050, 52, 25, 'P', '저라도 원고처럼 서운했을 것 같아요', 0, 2, 0.000000, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 6900 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 630 MINUTE)),
  (1051, 52, 18, 'D', '팀장이 구체적으로 말하라고 했잖아요', 6, 3, 0.354197, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 6900 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 700 MINUTE)),
  (1052, 52, 34, 'P', '피고 측 반박이 핵심을 비껴갔다고 봅니다', 4, 2, 0.299988, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 6900 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 770 MINUTE)),
  (1053, 52, 22, 'P', '원고 말에 한 표', 4, 2, 0.299988, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 6900 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 840 MINUTE)),
  (1054, 52, 7, 'P', '피고 사정은 알겠는데 그래도 선은 넘었음', 3, 1, 0.300636, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 6900 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 910 MINUTE)),
  (1055, 52, 6, 'SETTLE', '다음부터 미리 말하기로 하면 될 듯', 4, 0, 0.510100, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 6900 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 980 MINUTE)),
  (1056, 52, 10, 'D', '조용히 도운 사람만 손해 보면 안 됨', 6, 3, 0.354197, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 6900 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1050 MINUTE)),
  (1057, 52, 5, 'SETTLE', '둘 다 조금씩 양보하면 끝날 일', 3, 2, 0.230720, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 6900 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1120 MINUTE)),
  (1058, 52, 39, 'SETTLE', '서로 사정이 있으니 화해 권고', 0, 1, 0.000000, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 6900 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1190 MINUTE)),
  (1059, 52, 15, 'D', '사실을 말한 것뿐', 7, 0, 0.645661, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 6900 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1260 MINUTE)),
  (1060, 52, 16, 'D', '이 정도는 서로 이해하고 넘어갈 일', 4, 1, 0.375528, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 6900 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1330 MINUTE)),
  (1061, 52, 19, 'SETTLE', '반반 책임이라고 봅니다', 3, 0, 0.438494, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 6900 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1400 MINUTE)),
  (1062, 52, 14, 'D', '피고 편입니다', 3, 0, 0.438494, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 6900 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1470 MINUTE)),
  (1063, 52, 36, 'D', '피고에게 납득할 만한 사정이 있었어요', 4, 2, 0.299988, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 6900 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1540 MINUTE)),
  (1064, 52, 9, 'SETTLE', '이건 승패보다 대화가 먼저', 2, 0, 0.342372, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 6900 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1610 MINUTE)),
  (1065, 53, 28, 'D', '그냥 쓰라고 한 건 언니', 4, 1, 0.375528, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 7050 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 67 MINUTE)),
  (1066, 53, 25, 'SETTLE', '앞으로만 나눠 내면 됨', 13, 1, 0.685307, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 7050 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 134 MINUTE)),
  (1067, 53, 31, 'D', '공짜라더니 소급은 좀', 13, 0, 0.771898, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 7050 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 202 MINUTE)),
  (1068, 53, 19, 'D', '취준생 때는 그냥이 맞음', 7, 2, 0.452583, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 7050 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 269 MINUTE)),
  (1069, 53, 30, 'SETTLE', '지난 1년은 선물로', 6, 0, 0.609657, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 7050 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 336 MINUTE)),
  (1070, 53, 7, 'SETTLE', '부모님 몫은 둘이 반반', 14, 2, 0.639767, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 7050 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 403 MINUTE)),
  (1071, 53, 2, 'P', '취업했으면 이제 내야지', 9, 4, 0.423689, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 7050 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 470 MINUTE)),
  (1072, 53, 17, 'SETTLE', '고맙다는 말 한마디면 끝날 일', 11, 0, 0.741160, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 7050 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 538 MINUTE)),
  (1073, 53, 38, 'SETTLE', '둘 다 조금씩 양보하면 끝날 일', 1, 0, 0.206543, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 7050 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 605 MINUTE)),
  (1074, 53, 3, 'P', '1년 동안 고맙다는 말도 없었으면 서운할 만', 16, 2, 0.671998, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 7050 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 672 MINUTE)),
  (1075, 53, 37, 'D', '원고가 조금 예민하게 받아들인 듯', 2, 2, 0.150036, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 7050 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 739 MINUTE)),
  (1076, 53, 10, 'SETTLE', '누가 이겨도 관계만 상할 듯', 0, 2, 0.000000, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 7050 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 806 MINUTE)),
  (1077, 53, 29, 'P', '원고 말에 한 표', 1, 1, 0.094529, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 7050 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 874 MINUTE)),
  (1078, 53, 15, 'SETTLE', '양쪽 다 일리가 있어요', 1, 2, 0.061490, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 7050 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 941 MINUTE)),
  (1079, 53, 14, 'D', '피고 편입니다', 0, 2, 0.000000, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 7050 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1008 MINUTE)),
  (1080, 53, 21, 'P', '최종변론에서 원고 쪽이 확실히 앞섰어요', 2, 2, 0.150036, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 7050 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1075 MINUTE)),
  (1081, 53, 40, 'D', '원고 주장은 결과론 같아요', 2, 0, 0.342372, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 7050 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1142 MINUTE)),
  (1082, 53, 41, 'D', '최종변론 듣고 피고로 마음 굳힘', 2, 2, 0.150036, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 7050 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1210 MINUTE)),
  (1083, 53, 27, 'SETTLE', '반반 책임이라고 봅니다', 3, 0, 0.438494, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 7050 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1277 MINUTE)),
  (1084, 53, 23, 'SETTLE', '이건 승패보다 대화가 먼저', 0, 2, 0.000000, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 7050 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1344 MINUTE)),
  (1085, 53, 24, 'SETTLE', '서로 사정이 있으니 화해 권고', 1, 0, 0.206543, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 7050 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1411 MINUTE)),
  (1086, 53, 26, 'D', '저도 피고처럼 했을 것 같아요', 3, 2, 0.230720, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 7050 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1478 MINUTE)),
  (1087, 53, 18, 'P', '저라도 원고처럼 서운했을 것 같아요', 0, 1, 0.000000, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 7050 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1546 MINUTE)),
  (1088, 53, 16, 'P', '상식적으로 원고 편입니다', 2, 0, 0.342372, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 7050 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1613 MINUTE)),
  (1089, 54, 37, 'D', '선물은 개인 자유', 11, 2, 0.577648, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 8100 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 67 MINUTE)),
  (1090, 54, 4, 'D', '중학교 친구면 따로 챙길 수 있지', 4, 3, 0.250454, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 8100 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 134 MINUTE)),
  (1091, 54, 24, 'P', '단체를 들러리로 만든 거 맞음', 8, 2, 0.490157, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 8100 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 202 MINUTE)),
  (1092, 54, 22, 'P', '같은 날 같은 자리에서 주면 비교되죠', 8, 4, 0.390618, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 8100 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 269 MINUTE)),
  (1093, 54, 27, 'SETTLE', '다음부턴 다른 날 주면 해결', 4, 3, 0.250454, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 8100 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 336 MINUTE)),
  (1094, 54, 10, 'P', '"너희끼리 해"만 하고 20만 원은 너무함', 6, 2, 0.409270, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 8100 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 403 MINUTE)),
  (1095, 54, 29, 'P', '다른 날 줬으면 아무 문제 없었음', 9, 0, 0.700847, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 8100 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 470 MINUTE)),
  (1096, 54, 13, 'D', '미리 빠진다고 말했잖아요', 10, 2, 0.551964, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 8100 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 538 MINUTE)),
  (1097, 54, 36, 'SETTLE', '서로 민망했던 거 풀면 될 듯', 6, 4, 0.312670, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 8100 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 605 MINUTE)),
  (1098, 54, 38, 'D', '피고에게 납득할 만한 사정이 있었어요', 3, 2, 0.230720, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 8100 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 672 MINUTE)),
  (1099, 54, 12, 'P', '저라도 원고처럼 서운했을 것 같아요', 3, 0, 0.438494, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 8100 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 739 MINUTE)),
  (1100, 54, 32, 'SETTLE', '반반 책임이라고 봅니다', 0, 1, 0.000000, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 8100 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 806 MINUTE)),
  (1101, 54, 21, 'P', '피고 측 반박이 핵심을 비껴갔다고 봅니다', 0, 2, 0.000000, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 8100 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 874 MINUTE)),
  (1102, 54, 23, 'D', '피고 편입니다', 2, 0, 0.342372, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 8100 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 941 MINUTE)),
  (1103, 54, 26, 'P', '원고 말에 한 표', 1, 1, 0.094529, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 8100 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1008 MINUTE)),
  (1104, 54, 2, 'P', '최종변론에서 원고 쪽이 확실히 앞섰어요', 3, 2, 0.230720, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 8100 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1075 MINUTE)),
  (1105, 54, 9, 'SETTLE', '이건 승패보다 대화가 먼저', 3, 2, 0.230720, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 8100 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1142 MINUTE)),
  (1106, 54, 40, 'SETTLE', '양쪽 다 일리가 있어요', 4, 1, 0.375528, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 8100 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1210 MINUTE)),
  (1107, 54, 31, 'D', '최종변론 듣고 피고로 마음 굳힘', 3, 2, 0.230720, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 8100 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1277 MINUTE)),
  (1108, 54, 41, 'P', '원고가 먼저 배려를 받았어야 하는 상황', 3, 1, 0.300636, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 8100 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1344 MINUTE)),
  (1109, 54, 35, 'P', '상식적으로 원고 편입니다', 0, 2, 0.000000, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 8100 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1411 MINUTE)),
  (1110, 54, 33, 'P', '피고 사정은 알겠는데 그래도 선은 넘었음', 1, 1, 0.094529, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 8100 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1478 MINUTE)),
  (1111, 54, 8, 'P', '원고 측 진술이 더 구체적이었어요', 1, 1, 0.094529, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 8100 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1546 MINUTE)),
  (1112, 54, 6, 'SETTLE', '둘 다 조금씩 양보하면 끝날 일', 1, 1, 0.094529, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 8100 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1613 MINUTE)),
  (1113, 55, 23, 'P', '남향이면 더 자주 봤어야', 11, 3, 0.524103, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 8400 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 67 MINUTE)),
  (1114, 55, 9, 'SETTLE', '같이 화원 가서 작은 거 사면 훈훈', 3, 3, 0.187613, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 8400 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 134 MINUTE)),
  (1115, 55, 4, 'P', '닷새 공백은 좀 길다', 8, 0, 0.675584, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 8400 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 202 MINUTE)),
  (1116, 55, 19, 'P', '3년 키운 식물인데...', 6, 3, 0.354197, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 8400 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 269 MINUTE)),
  (1117, 55, 12, 'P', '피고 측 반박이 핵심을 비껴갔다고 봅니다', 1, 0, 0.206543, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 8400 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 336 MINUTE)),
  (1118, 55, 22, 'D', '메모대로 했으면 끝', 6, 1, 0.486865, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 8400 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 403 MINUTE)),
  (1119, 55, 30, 'SETTLE', '반반 나누자', 11, 0, 0.741160, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 8400 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 470 MINUTE)),
  (1120, 55, 5, 'D', '사진까지 찍어 둔 거면 최선', 5, 3, 0.305738, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 8400 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 538 MINUTE)),
  (1121, 55, 17, 'D', '원래 잎이 노랬다잖아요', 14, 3, 0.589701, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 8400 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 605 MINUTE)),
  (1122, 55, 10, 'D', '호의로 맡았는데 15만 원은 과함', 4, 2, 0.299988, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 8400 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 672 MINUTE)),
  (1123, 55, 15, 'D', '피고 쪽 반박이 설득력 있었습니다', 0, 1, 0.000000, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 8400 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 739 MINUTE)),
  (1124, 55, 36, 'D', '저도 피고처럼 했을 것 같아요', 1, 1, 0.094529, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 8400 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 806 MINUTE)),
  (1125, 55, 16, 'D', '원고 주장은 결과론 같아요', 1, 0, 0.206543, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 8400 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 874 MINUTE)),
  (1126, 55, 21, 'P', '원고 측 진술이 더 구체적이었어요', 4, 2, 0.299988, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 8400 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 941 MINUTE)),
  (1127, 55, 29, 'D', '피고 편입니다', 3, 1, 0.300636, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 8400 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1008 MINUTE)),
  (1128, 55, 27, 'P', '상식적으로 원고 편입니다', 0, 0, 0.000000, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 8400 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1075 MINUTE)),
  (1129, 55, 41, 'D', '이 정도는 서로 이해하고 넘어갈 일', 1, 2, 0.061490, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 8400 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1142 MINUTE)),
  (1130, 55, 8, 'SETTLE', '양쪽 다 일리가 있어요', 1, 2, 0.061490, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 8400 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1210 MINUTE)),
  (1131, 55, 13, 'SETTLE', '반반 책임이라고 봅니다', 3, 0, 0.438494, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 8400 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1277 MINUTE)),
  (1132, 55, 40, 'D', '최종변론 듣고 피고로 마음 굳힘', 1, 1, 0.094529, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 8400 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1344 MINUTE)),
  (1133, 55, 28, 'D', '피고에게 납득할 만한 사정이 있었어요', 1, 2, 0.061490, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 8400 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1411 MINUTE)),
  (1134, 55, 3, 'D', '원고가 조금 예민하게 받아들인 듯', 4, 2, 0.299988, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 8400 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1478 MINUTE)),
  (1135, 55, 33, 'SETTLE', '둘 다 조금씩 양보하면 끝날 일', 2, 0, 0.342372, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 8400 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1546 MINUTE)),
  (1136, 55, 7, 'P', '저라도 원고처럼 서운했을 것 같아요', 1, 1, 0.094529, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 8400 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1613 MINUTE)),
  (1137, 56, 17, 'D', '맛없는 걸 억지로 먹을 순 없죠', 13, 3, 0.569906, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 8580 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 70 MINUTE)),
  (1138, 56, 13, 'P', '초대받았으면 몇 입 더 먹는 게 예의', 4, 3, 0.250454, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 8580 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 140 MINUTE)),
  (1139, 56, 29, 'P', '다음 날 "솔직히 짰어"는 확인사살', 13, 2, 0.621175, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 8580 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 210 MINUTE)),
  (1140, 56, 4, 'D', '디퓨저 사 가고 설거지까지 했으면 성의 충분', 4, 4, 0.215213, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 8580 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 280 MINUTE)),
  (1141, 56, 12, 'D', '몸에 안 맞으면 어쩔 수 없음', 11, 0, 0.741160, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 8580 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 350 MINUTE)),
  (1142, 56, 31, 'D', '최종변론 듣고 피고로 마음 굳힘', 1, 2, 0.061490, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 8580 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 420 MINUTE)),
  (1143, 56, 34, 'P', '피고 사정은 알겠는데 그래도 선은 넘었음', 2, 0, 0.342372, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 8580 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 490 MINUTE)),
  (1144, 56, 26, 'SETTLE', '둘 다 이해돼서 화해', 8, 0, 0.675584, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 8580 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 560 MINUTE)),
  (1145, 56, 39, 'SETTLE', '이유만 말했으면 끝날 일', 10, 4, 0.453505, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 8580 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 630 MINUTE)),
  (1146, 56, 7, 'D', '피고 쪽 반박이 설득력 있었습니다', 1, 2, 0.061490, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 8580 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 700 MINUTE)),
  (1147, 56, 18, 'D', '원고가 조금 예민하게 받아들인 듯', 3, 1, 0.300636, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 8580 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 770 MINUTE)),
  (1148, 56, 21, 'P', '피고 측 반박이 핵심을 비껴갔다고 봅니다', 0, 0, 0.000000, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 8580 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 840 MINUTE)),
  (1149, 56, 32, 'SETTLE', '다음 집들이 때 싱거운 메뉴 하나', 15, 2, 0.656632, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 8580 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 910 MINUTE)),
  (1150, 56, 38, 'SETTLE', '서로 오해였네요', 16, 1, 0.730175, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 8580 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 980 MINUTE)),
  (1151, 56, 8, 'SETTLE', '솔직한 거랑 무례한 거 사이 어딘가', 9, 3, 0.467690, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 8580 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1050 MINUTE)),
  (1152, 56, 23, 'SETTLE', '이건 승패보다 대화가 먼저', 0, 2, 0.000000, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 8580 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1120 MINUTE)),
  (1153, 56, 2, 'SETTLE', '양쪽 다 일리가 있어요', 3, 2, 0.230720, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 8580 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1190 MINUTE)),
  (1154, 56, 22, 'SETTLE', '누가 이겨도 관계만 상할 듯', 2, 0, 0.342372, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 8580 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1260 MINUTE)),
  (1155, 56, 20, 'SETTLE', '서로 사정이 있으니 화해 권고', 1, 0, 0.206543, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 8580 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1330 MINUTE)),
  (1156, 56, 5, 'SETTLE', '반반 책임이라고 봅니다', 2, 0, 0.342372, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 8580 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1400 MINUTE)),
  (1157, 56, 40, 'SETTLE', '다음부터 미리 말하기로 하면 될 듯', 3, 0, 0.438494, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 8580 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1470 MINUTE)),
  (1158, 56, 14, 'D', '피고 편입니다', 2, 1, 0.207655, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 8580 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1540 MINUTE)),
  (1159, 56, 11, 'SETTLE', '규칙을 새로 정하는 게 답이에요', 0, 2, 0.000000, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 8580 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1610 MINUTE)),
  (1160, 57, 12, 'D', '아이스팩 다 녹았으면 어쩔 수 없음', 16, 1, 0.730175, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 9660 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 67 MINUTE)),
  (1161, 57, 13, 'SETTLE', '차액 보내고 사과하면 끝', 8, 4, 0.390618, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 9660 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 134 MINUTE)),
  (1162, 57, 17, 'SETTLE', '서로 이해하고 넘어가자', 3, 0, 0.438494, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 9660 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 202 MINUTE)),
  (1163, 57, 7, 'D', '먼저 연락하고 돈까지 보냈잖아요', 12, 4, 0.505012, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 9660 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 269 MINUTE)),
  (1164, 57, 35, 'SETTLE', '택배 기사님 책임도 있는 듯', 10, 3, 0.497431, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 9660 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 336 MINUTE)),
  (1165, 57, 22, 'D', '저도 피고처럼 했을 것 같아요', 0, 1, 0.000000, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 9660 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 403 MINUTE)),
  (1166, 57, 10, 'P', '냉장고에 넣어두고 쪽지면 끝이었음', 11, 2, 0.577648, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 9660 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 470 MINUTE)),
  (1167, 57, 30, 'P', '남의 이름 적힌 상자를 왜 열어요', 16, 1, 0.730175, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 9660 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 538 MINUTE)),
  (1168, 57, 2, 'P', '값을 스스로 정한 게 불편한 거 이해감', 5, 2, 0.358929, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 9660 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 605 MINUTE)),
  (1169, 57, 26, 'P', '부모님 선물이었다는 게 제일 큼', 5, 0, 0.565509, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 9660 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 672 MINUTE)),
  (1170, 57, 20, 'P', '상식적으로 원고 편입니다', 2, 2, 0.150036, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 9660 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 739 MINUTE)),
  (1171, 57, 39, 'D', '이 정도는 서로 이해하고 넘어갈 일', 2, 2, 0.150036, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 9660 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 806 MINUTE)),
  (1172, 57, 40, 'P', '원고가 먼저 배려를 받았어야 하는 상황', 3, 2, 0.230720, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 9660 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 874 MINUTE)),
  (1173, 57, 41, 'SETTLE', '규칙을 새로 정하는 게 답이에요', 3, 0, 0.438494, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 9660 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 941 MINUTE)),
  (1174, 57, 23, 'SETTLE', '반반 책임이라고 봅니다', 1, 1, 0.094529, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 9660 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1008 MINUTE)),
  (1175, 57, 36, 'SETTLE', '양쪽 다 일리가 있어요', 3, 2, 0.230720, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 9660 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1075 MINUTE)),
  (1176, 57, 33, 'P', '저라도 원고처럼 서운했을 것 같아요', 0, 1, 0.000000, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 9660 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1142 MINUTE)),
  (1177, 57, 16, 'SETTLE', '둘 다 조금씩 양보하면 끝날 일', 3, 1, 0.300636, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 9660 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1210 MINUTE)),
  (1178, 57, 14, 'SETTLE', '이건 승패보다 대화가 먼저', 4, 0, 0.510100, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 9660 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1277 MINUTE)),
  (1179, 57, 27, 'P', '피고 사정은 알겠는데 그래도 선은 넘었음', 3, 0, 0.438494, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 9660 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1344 MINUTE)),
  (1180, 57, 21, 'P', '최종변론에서 원고 쪽이 확실히 앞섰어요', 3, 2, 0.230720, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 9660 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1411 MINUTE)),
  (1181, 57, 32, 'D', '피고에게 납득할 만한 사정이 있었어요', 2, 1, 0.207655, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 9660 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1478 MINUTE)),
  (1182, 57, 25, 'SETTLE', '누가 이겨도 관계만 상할 듯', 0, 1, 0.000000, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 9660 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1546 MINUTE)),
  (1183, 57, 15, 'P', '원고 측 진술이 더 구체적이었어요', 1, 2, 0.061490, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 9660 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1613 MINUTE)),
  (1184, 58, 20, 'P', '석 달에 41건은 한두 번이 아님', 3, 0, 0.438494, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 9900 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 67 MINUTE)),
  (1185, 58, 22, 'P', '퇴사했으면 끝. 회사가 해결할 일', 13, 4, 0.527378, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 9900 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 134 MINUTE)),
  (1186, 58, 33, 'P', '팀장이 전임자한테 떠넘긴 게 문제', 6, 0, 0.609657, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 9900 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 202 MINUTE)),
  (1187, 58, 19, 'P', '새 회사 업무 시간에 연락은 민폐', 3, 3, 0.187613, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 9900 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 269 MINUTE)),
  (1188, 58, 27, 'P', '23쪽 인수인계서면 할 만큼 했음', 5, 4, 0.266647, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 9900 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 336 MINUTE)),
  (1189, 58, 9, 'P', '저라도 원고처럼 서운했을 것 같아요', 1, 2, 0.061490, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 9900 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 403 MINUTE)),
  (1190, 58, 17, 'P', '원고 측 진술이 더 구체적이었어요', 4, 2, 0.299988, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 9900 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 470 MINUTE)),
  (1191, 58, 4, 'P', '최종변론에서 원고 쪽이 확실히 앞섰어요', 1, 2, 0.061490, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 9900 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 538 MINUTE)),
  (1192, 58, 41, 'D', '인수인계 빠진 건 전임자 책임도 있음', 14, 2, 0.639767, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 9900 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 605 MINUTE)),
  (1193, 58, 11, 'P', '상식적으로 원고 편입니다', 2, 1, 0.207655, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 9900 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 672 MINUTE)),
  (1194, 58, 10, 'P', '피고 측 반박이 핵심을 비껴갔다고 봅니다', 2, 1, 0.207655, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 9900 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 739 MINUTE)),
  (1195, 58, 40, 'P', '원고가 먼저 배려를 받았어야 하는 상황', 2, 0, 0.342372, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 9900 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 806 MINUTE)),
  (1196, 58, 6, 'P', '피고 사정은 알겠는데 그래도 선은 넘었음', 2, 0, 0.342372, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 9900 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 874 MINUTE)),
  (1197, 58, 34, 'P', '원고 말에 한 표', 2, 0, 0.342372, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 9900 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 941 MINUTE)),
  (1198, 58, 8, 'P', '저라도 원고처럼 서운했을 것 같아요', 4, 0, 0.510100, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 9900 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1008 MINUTE)),
  (1199, 58, 13, 'SETTLE', '한 번에 몰아서 정리하면 끝', 9, 0, 0.700847, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 9900 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1075 MINUTE)),
  (1200, 58, 2, 'P', '원고 측 진술이 더 구체적이었어요', 3, 0, 0.438494, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 9900 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1142 MINUTE)),
  (1201, 58, 25, 'SETTLE', '회사가 자리 마련하는 게 맞음', 16, 1, 0.730175, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 9900 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1210 MINUTE)),
  (1202, 58, 31, 'D', '원고 주장은 결과론 같아요', 4, 0, 0.510100, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 9900 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1277 MINUTE)),
  (1203, 58, 26, 'P', '최종변론에서 원고 쪽이 확실히 앞섰어요', 0, 2, 0.000000, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 9900 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1344 MINUTE)),
  (1204, 58, 12, 'SETTLE', '이건 승패보다 대화가 먼저', 4, 0, 0.510100, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 9900 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1411 MINUTE)),
  (1205, 58, 36, 'D', '저도 피고처럼 했을 것 같아요', 0, 1, 0.000000, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 9900 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1478 MINUTE)),
  (1206, 58, 15, 'P', '상식적으로 원고 편입니다', 2, 1, 0.207655, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 9900 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1546 MINUTE)),
  (1207, 58, 32, 'SETTLE', '반반 책임이라고 봅니다', 4, 1, 0.375528, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 9900 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1613 MINUTE)),
  (1208, 59, 18, 'SETTLE', '이름만 가렸으면 됐을 일', 5, 2, 0.358929, DATE_ADD(DATE_ADD(DATE_SUB(NOW(), INTERVAL 1740 MINUTE), INTERVAL 75 MINUTE), INTERVAL 85 MINUTE)),
  (1209, 59, 22, 'P', '내 이름이랑 프사 그대로 올라간 건 싫음', 11, 2, 0.577648, DATE_ADD(DATE_ADD(DATE_SUB(NOW(), INTERVAL 1740 MINUTE), INTERVAL 75 MINUTE), INTERVAL 161 MINUTE)),
  (1210, 59, 39, 'P', '물어보는 건 자유지만 동의는 받았어야', 10, 4, 0.453505, DATE_ADD(DATE_ADD(DATE_SUB(NOW(), INTERVAL 1740 MINUTE), INTERVAL 75 MINUTE), INTERVAL 244 MINUTE)),
  (1211, 59, 30, 'D', '친구한테 안 보여준 게 어디야', 9, 1, 0.595844, DATE_ADD(DATE_ADD(DATE_SUB(NOW(), INTERVAL 1740 MINUTE), INTERVAL 75 MINUTE), INTERVAL 329 MINUTE)),
  (1212, 59, 19, 'SETTLE', '앞으로 규칙 정하면 끝', 8, 3, 0.434350, DATE_ADD(DATE_ADD(DATE_SUB(NOW(), INTERVAL 1740 MINUTE), INTERVAL 75 MINUTE), INTERVAL 400 MINUTE)),
  (1213, 59, 8, 'P', '싸울 때 한 말은 둘만 보는 거죠', 3, 1, 0.300636, DATE_ADD(DATE_ADD(DATE_SUB(NOW(), INTERVAL 1740 MINUTE), INTERVAL 75 MINUTE), INTERVAL 478 MINUTE)),
  (1214, 59, 14, 'D', '결국 사과하려고 한 건데', 9, 1, 0.595844, DATE_ADD(DATE_ADD(DATE_SUB(NOW(), INTERVAL 1740 MINUTE), INTERVAL 75 MINUTE), INTERVAL 556 MINUTE)),
  (1215, 59, 5, 'P', '캡처 자체가 선 넘은 거', 12, 1, 0.666855, DATE_ADD(DATE_ADD(DATE_SUB(NOW(), INTERVAL 1740 MINUTE), INTERVAL 75 MINUTE), INTERVAL 652 MINUTE)),
  (1216, 59, 3, 'D', 'AI한테 묻는 건 일기 쓰는 거랑 비슷', 12, 2, 0.600581, DATE_ADD(DATE_ADD(DATE_SUB(NOW(), INTERVAL 1740 MINUTE), INTERVAL 75 MINUTE), INTERVAL 719 MINUTE)),
  (1217, 59, 21, 'P', '피고 사정은 알겠는데 그래도 선은 넘었음', 1, 0, 0.206543, DATE_ADD(DATE_ADD(DATE_SUB(NOW(), INTERVAL 1740 MINUTE), INTERVAL 75 MINUTE), INTERVAL 797 MINUTE)),
  (1218, 59, 28, 'P', '저라도 원고처럼 서운했을 것 같아요', 3, 0, 0.438494, DATE_ADD(DATE_ADD(DATE_SUB(NOW(), INTERVAL 1740 MINUTE), INTERVAL 75 MINUTE), INTERVAL 873 MINUTE)),
  (1219, 59, 33, 'P', '원고 말에 한 표', 1, 0, 0.206543, DATE_ADD(DATE_ADD(DATE_SUB(NOW(), INTERVAL 1740 MINUTE), INTERVAL 75 MINUTE), INTERVAL 966 MINUTE)),
  (1220, 59, 34, 'P', '원고 측 진술이 더 구체적이었어요', 3, 0, 0.438494, DATE_ADD(DATE_ADD(DATE_SUB(NOW(), INTERVAL 1740 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1035 MINUTE)),
  (1221, 59, 7, 'SETTLE', '둘 다 이해가 감', 10, 1, 0.622635, DATE_ADD(DATE_ADD(DATE_SUB(NOW(), INTERVAL 1740 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1123 MINUTE)),
  (1222, 59, 36, 'D', '혼자 고민한 걸로 재판까지...', 14, 3, 0.589701, DATE_ADD(DATE_ADD(DATE_SUB(NOW(), INTERVAL 1740 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1192 MINUTE)),
  (1223, 59, 4, 'P', '원고가 먼저 배려를 받았어야 하는 상황', 2, 1, 0.207655, DATE_ADD(DATE_ADD(DATE_SUB(NOW(), INTERVAL 1740 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1274 MINUTE)),
  (1224, 59, 12, 'D', '최종변론 듣고 피고로 마음 굳힘', 0, 0, 0.000000, DATE_ADD(DATE_ADD(DATE_SUB(NOW(), INTERVAL 1740 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1350 MINUTE)),
  (1225, 59, 17, 'D', '피고 쪽 반박이 설득력 있었습니다', 1, 0, 0.206543, DATE_ADD(DATE_ADD(DATE_SUB(NOW(), INTERVAL 1740 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1435 MINUTE)),
  (1226, 59, 16, 'D', '피고에게 납득할 만한 사정이 있었어요', 0, 0, 0.000000, DATE_ADD(DATE_ADD(DATE_SUB(NOW(), INTERVAL 1740 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1516 MINUTE)),
  (1227, 59, 32, 'D', '이 정도는 서로 이해하고 넘어갈 일', 4, 0, 0.510100, DATE_ADD(DATE_ADD(DATE_SUB(NOW(), INTERVAL 1740 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1588 MINUTE)),
  (1228, 60, 27, 'D', '15분이면 자리 비운 거 맞아요', 9, 3, 0.467690, DATE_ADD(DATE_ADD(DATE_SUB(NOW(), INTERVAL 1380 MINUTE), INTERVAL 75 MINUTE), INTERVAL 78 MINUTE)),
  (1229, 60, 31, 'SETTLE', '둘 다 조금씩 아쉬움', 11, 2, 0.577648, DATE_ADD(DATE_ADD(DATE_SUB(NOW(), INTERVAL 1380 MINUTE), INTERVAL 75 MINUTE), INTERVAL 143 MINUTE)),
  (1230, 60, 6, 'P', '물어보는 거랑 주인 찾는 거는 다르죠', 15, 3, 0.607775, DATE_ADD(DATE_ADD(DATE_SUB(NOW(), INTERVAL 1380 MINUTE), INTERVAL 75 MINUTE), INTERVAL 201 MINUTE)),
  (1231, 60, 29, 'P', '수건 치우기 전에 한 바퀴만 둘러봤어도', 11, 2, 0.577648, DATE_ADD(DATE_ADD(DATE_SUB(NOW(), INTERVAL 1380 MINUTE), INTERVAL 75 MINUTE), INTERVAL 259 MINUTE)),
  (1232, 60, 5, 'D', '저녁 8시 헬스장에서 15분은 너무 김', 12, 3, 0.548141, DATE_ADD(DATE_ADD(DATE_SUB(NOW(), INTERVAL 1380 MINUTE), INTERVAL 75 MINUTE), INTERVAL 311 MINUTE)),
  (1233, 60, 22, 'P', '열 걸음 거리면 소리 한 번이면 됐음', 12, 4, 0.505012, DATE_ADD(DATE_ADD(DATE_SUB(NOW(), INTERVAL 1380 MINUTE), INTERVAL 75 MINUTE), INTERVAL 375 MINUTE)),
  (1234, 60, 14, 'P', '헬스장 수건은 국룰 맞음', 5, 2, 0.358929, DATE_ADD(DATE_ADD(DATE_SUB(NOW(), INTERVAL 1380 MINUTE), INTERVAL 75 MINUTE), INTERVAL 442 MINUTE)),
  (1235, 60, 33, 'SETTLE', '헬스장이 사용 시간 규칙을 정해야 할 듯', 8, 1, 0.564994, DATE_ADD(DATE_ADD(DATE_SUB(NOW(), INTERVAL 1380 MINUTE), INTERVAL 75 MINUTE), INTERVAL 504 MINUTE)),
  (1236, 60, 4, 'D', '안내문에 자리 맡기 금지라고 써 있잖아요', 16, 3, 0.624341, DATE_ADD(DATE_ADD(DATE_SUB(NOW(), INTERVAL 1380 MINUTE), INTERVAL 75 MINUTE), INTERVAL 566 MINUTE)),
  (1237, 60, 32, 'SETTLE', '서로 한마디만 했어도 끝났을 일', 5, 4, 0.266647, DATE_ADD(DATE_ADD(DATE_SUB(NOW(), INTERVAL 1380 MINUTE), INTERVAL 75 MINUTE), INTERVAL 631 MINUTE)),
  (1238, 60, 20, 'D', '개어서 올려둔 거면 충분히 매너 있음', 8, 2, 0.490157, DATE_ADD(DATE_ADD(DATE_SUB(NOW(), INTERVAL 1380 MINUTE), INTERVAL 75 MINUTE), INTERVAL 684 MINUTE)),
  (1239, 60, 39, 'D', '세트 휴식 15분은 아니지', 14, 3, 0.589701, DATE_ADD(DATE_ADD(DATE_SUB(NOW(), INTERVAL 1380 MINUTE), INTERVAL 75 MINUTE), INTERVAL 748 MINUTE)),
  (1240, 60, 24, 'D', '피고 쪽 반박이 설득력 있었습니다', 1, 1, 0.094529, DATE_ADD(DATE_ADD(DATE_SUB(NOW(), INTERVAL 1380 MINUTE), INTERVAL 75 MINUTE), INTERVAL 817 MINUTE)),
  (1241, 60, 12, 'P', '상식적으로 원고 편입니다', 2, 2, 0.150036, DATE_ADD(DATE_ADD(DATE_SUB(NOW(), INTERVAL 1380 MINUTE), INTERVAL 75 MINUTE), INTERVAL 881 MINUTE)),
  (1242, 60, 18, 'SETTLE', '누가 이겨도 관계만 상할 듯', 4, 1, 0.375528, DATE_ADD(DATE_ADD(DATE_SUB(NOW(), INTERVAL 1380 MINUTE), INTERVAL 75 MINUTE), INTERVAL 948 MINUTE)),
  (1243, 60, 38, 'D', '피고에게 납득할 만한 사정이 있었어요', 3, 0, 0.438494, DATE_ADD(DATE_ADD(DATE_SUB(NOW(), INTERVAL 1380 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1000 MINUTE)),
  (1244, 60, 34, 'D', '저도 피고처럼 했을 것 같아요', 0, 1, 0.000000, DATE_ADD(DATE_ADD(DATE_SUB(NOW(), INTERVAL 1380 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1069 MINUTE)),
  (1245, 60, 13, 'P', '원고 측 진술이 더 구체적이었어요', 1, 2, 0.061490, DATE_ADD(DATE_ADD(DATE_SUB(NOW(), INTERVAL 1380 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1121 MINUTE)),
  (1246, 60, 16, 'D', '최종변론 듣고 피고로 마음 굳힘', 2, 2, 0.150036, DATE_ADD(DATE_ADD(DATE_SUB(NOW(), INTERVAL 1380 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1194 MINUTE)),
  (1247, 60, 19, 'P', '원고 말에 한 표', 2, 1, 0.207655, DATE_ADD(DATE_ADD(DATE_SUB(NOW(), INTERVAL 1380 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1249 MINUTE)),
  (1248, 61, 6, 'D', '실제 결제액으로 나누는 게 정산이지', 15, 0, 0.796111, DATE_ADD(DATE_ADD(DATE_SUB(NOW(), INTERVAL 1080 MINUTE), INTERVAL 75 MINUTE), INTERVAL 69 MINUTE)),
  (1249, 61, 35, 'SETTLE', '반반 제안이 제일 합리적', 10, 4, 0.453505, DATE_ADD(DATE_ADD(DATE_SUB(NOW(), INTERVAL 1080 MINUTE), INTERVAL 75 MINUTE), INTERVAL 121 MINUTE)),
  (1250, 61, 30, 'P', '쿠폰 주인 몫이 맞다고 봄', 16, 4, 0.583978, DATE_ADD(DATE_ADD(DATE_SUB(NOW(), INTERVAL 1080 MINUTE), INTERVAL 75 MINUTE), INTERVAL 174 MINUTE)),
  (1251, 61, 39, 'D', '미리 말 안 했으면 다 같이 할인', 15, 4, 0.566653, DATE_ADD(DATE_ADD(DATE_SUB(NOW(), INTERVAL 1080 MINUTE), INTERVAL 75 MINUTE), INTERVAL 211 MINUTE)),
  (1252, 61, 4, 'D', '같이 먹었으면 할인도 같이', 8, 4, 0.390618, DATE_ADD(DATE_ADD(DATE_SUB(NOW(), INTERVAL 1080 MINUTE), INTERVAL 75 MINUTE), INTERVAL 270 MINUTE)),
  (1253, 61, 11, 'D', '최종변론 듣고 피고로 마음 굳힘', 3, 0, 0.438494, DATE_ADD(DATE_ADD(DATE_SUB(NOW(), INTERVAL 1080 MINUTE), INTERVAL 75 MINUTE), INTERVAL 324 MINUTE)),
  (1254, 61, 10, 'SETTLE', '2만 7,500원 정산 찬성', 10, 1, 0.622635, DATE_ADD(DATE_ADD(DATE_SUB(NOW(), INTERVAL 1080 MINUTE), INTERVAL 75 MINUTE), INTERVAL 382 MINUTE)),
  (1255, 61, 20, 'D', '원고가 조금 예민하게 받아들인 듯', 4, 1, 0.375528, DATE_ADD(DATE_ADD(DATE_SUB(NOW(), INTERVAL 1080 MINUTE), INTERVAL 75 MINUTE), INTERVAL 440 MINUTE)),
  (1256, 61, 37, 'SETTLE', '다음부턴 미리 정하기', 13, 2, 0.621175, DATE_ADD(DATE_ADD(DATE_SUB(NOW(), INTERVAL 1080 MINUTE), INTERVAL 75 MINUTE), INTERVAL 494 MINUTE)),
  (1257, 61, 19, 'SETTLE', '양쪽 다 일리가 있어요', 2, 1, 0.207655, DATE_ADD(DATE_ADD(DATE_SUB(NOW(), INTERVAL 1080 MINUTE), INTERVAL 75 MINUTE), INTERVAL 527 MINUTE)),
  (1258, 61, 23, 'SETTLE', '반반 책임이라고 봅니다', 2, 2, 0.150036, DATE_ADD(DATE_ADD(DATE_SUB(NOW(), INTERVAL 1080 MINUTE), INTERVAL 75 MINUTE), INTERVAL 585 MINUTE)),
  (1259, 61, 34, 'D', '이 정도는 서로 이해하고 넘어갈 일', 1, 0, 0.206543, DATE_ADD(DATE_ADD(DATE_SUB(NOW(), INTERVAL 1080 MINUTE), INTERVAL 75 MINUTE), INTERVAL 637 MINUTE)),
  (1260, 61, 38, 'P', '원래 낼 돈 그대로 낸 거잖아요', 15, 2, 0.656632, DATE_ADD(DATE_ADD(DATE_SUB(NOW(), INTERVAL 1080 MINUTE), INTERVAL 75 MINUTE), INTERVAL 691 MINUTE)),
  (1261, 61, 9, 'P', '쿠폰 안 썼으면 3만 원씩이었음', 11, 4, 0.480491, DATE_ADD(DATE_ADD(DATE_SUB(NOW(), INTERVAL 1080 MINUTE), INTERVAL 75 MINUTE), INTERVAL 743 MINUTE)),
  (1262, 61, 40, 'D', '피고 편입니다', 0, 0, 0.000000, DATE_ADD(DATE_ADD(DATE_SUB(NOW(), INTERVAL 1080 MINUTE), INTERVAL 75 MINUTE), INTERVAL 805 MINUTE)),
  (1263, 61, 24, 'P', '상식적으로 원고 편입니다', 0, 2, 0.000000, DATE_ADD(DATE_ADD(DATE_SUB(NOW(), INTERVAL 1080 MINUTE), INTERVAL 75 MINUTE), INTERVAL 852 MINUTE)),
  (1264, 61, 26, 'P', '피고 사정은 알겠는데 그래도 선은 넘었음', 1, 1, 0.094529, DATE_ADD(DATE_ADD(DATE_SUB(NOW(), INTERVAL 1080 MINUTE), INTERVAL 75 MINUTE), INTERVAL 898 MINUTE)),
  (1265, 61, 13, 'SETTLE', '누가 이겨도 관계만 상할 듯', 2, 1, 0.207655, DATE_ADD(DATE_ADD(DATE_SUB(NOW(), INTERVAL 1080 MINUTE), INTERVAL 75 MINUTE), INTERVAL 948 MINUTE)),
  (1266, 62, 37, 'P', '택배 두 번 잃어버리면 저도 달아요', 5, 1, 0.436491, DATE_ADD(DATE_ADD(DATE_SUB(NOW(), INTERVAL 840 MINUTE), INTERVAL 75 MINUTE), INTERVAL 43 MINUTE)),
  (1267, 62, 21, 'SETTLE', '사생활 영역 설정이면 완벽한 해결', 15, 1, 0.716707, DATE_ADD(DATE_ADD(DATE_SUB(NOW(), INTERVAL 840 MINUTE), INTERVAL 75 MINUTE), INTERVAL 87 MINUTE)),
  (1268, 62, 18, 'D', '혼자 사는 사람한텐 출입 기록 무서워요', 11, 0, 0.741160, DATE_ADD(DATE_ADD(DATE_SUB(NOW(), INTERVAL 840 MINUTE), INTERVAL 75 MINUTE), INTERVAL 125 MINUTE)),
  (1269, 62, 36, 'D', '남의 집 출입 다 찍히는 건 문제', 12, 2, 0.600581, DATE_ADD(DATE_ADD(DATE_SUB(NOW(), INTERVAL 840 MINUTE), INTERVAL 75 MINUTE), INTERVAL 172 MINUTE)),
  (1270, 62, 8, 'SETTLE', '둘 다 일리 있음, 기술로 해결', 7, 0, 0.645661, DATE_ADD(DATE_ADD(DATE_SUB(NOW(), INTERVAL 840 MINUTE), INTERVAL 75 MINUTE), INTERVAL 207 MINUTE)),
  (1271, 62, 26, 'D', '이 정도는 서로 이해하고 넘어갈 일', 3, 2, 0.230720, DATE_ADD(DATE_ADD(DATE_SUB(NOW(), INTERVAL 840 MINUTE), INTERVAL 75 MINUTE), INTERVAL 250 MINUTE)),
  (1272, 62, 15, 'P', '복도가 좁은 걸 어쩌라고', 7, 2, 0.452583, DATE_ADD(DATE_ADD(DATE_SUB(NOW(), INTERVAL 840 MINUTE), INTERVAL 75 MINUTE), INTERVAL 292 MINUTE)),
  (1273, 62, 6, 'P', '원고가 먼저 배려를 받았어야 하는 상황', 1, 2, 0.061490, DATE_ADD(DATE_ADD(DATE_SUB(NOW(), INTERVAL 840 MINUTE), INTERVAL 75 MINUTE), INTERVAL 339 MINUTE)),
  (1274, 62, 33, 'SETTLE', '녹음 끄고 영상 지우면 끝', 3, 4, 0.158217, DATE_ADD(DATE_ADD(DATE_SUB(NOW(), INTERVAL 840 MINUTE), INTERVAL 75 MINUTE), INTERVAL 376 MINUTE)),
  (1275, 62, 22, 'SETTLE', '이게 이웃끼리 푸는 정석', 10, 0, 0.722460, DATE_ADD(DATE_ADD(DATE_SUB(NOW(), INTERVAL 840 MINUTE), INTERVAL 75 MINUTE), INTERVAL 417 MINUTE)),
  (1276, 62, 29, 'P', '원고 측 진술이 더 구체적이었어요', 4, 0, 0.510100, DATE_ADD(DATE_ADD(DATE_SUB(NOW(), INTERVAL 840 MINUTE), INTERVAL 75 MINUTE), INTERVAL 448 MINUTE)),
  (1277, 62, 23, 'D', '피고 편입니다', 4, 0, 0.510100, DATE_ADD(DATE_ADD(DATE_SUB(NOW(), INTERVAL 840 MINUTE), INTERVAL 75 MINUTE), INTERVAL 492 MINUTE)),
  (1278, 62, 10, 'SETTLE', '이건 승패보다 대화가 먼저', 4, 1, 0.375528, DATE_ADD(DATE_ADD(DATE_SUB(NOW(), INTERVAL 840 MINUTE), INTERVAL 75 MINUTE), INTERVAL 533 MINUTE)),
  (1279, 62, 30, 'SETTLE', '서로 사정이 있으니 화해 권고', 2, 1, 0.207655, DATE_ADD(DATE_ADD(DATE_SUB(NOW(), INTERVAL 840 MINUTE), INTERVAL 75 MINUTE), INTERVAL 580 MINUTE)),
  (1280, 62, 16, 'D', '피고에게 납득할 만한 사정이 있었어요', 0, 1, 0.000000, DATE_ADD(DATE_ADD(DATE_SUB(NOW(), INTERVAL 840 MINUTE), INTERVAL 75 MINUTE), INTERVAL 603 MINUTE)),
  (1281, 62, 14, 'SETTLE', '다음부터 미리 말하기로 하면 될 듯', 4, 2, 0.299988, DATE_ADD(DATE_ADD(DATE_SUB(NOW(), INTERVAL 840 MINUTE), INTERVAL 75 MINUTE), INTERVAL 648 MINUTE)),
  (1282, 62, 13, 'D', '원고가 조금 예민하게 받아들인 듯', 3, 0, 0.438494, DATE_ADD(DATE_ADD(DATE_SUB(NOW(), INTERVAL 840 MINUTE), INTERVAL 75 MINUTE), INTERVAL 693 MINUTE)),
  (1283, 62, 5, 'SETTLE', '양쪽 다 일리가 있어요', 2, 0, 0.342372, DATE_ADD(DATE_ADD(DATE_SUB(NOW(), INTERVAL 840 MINUTE), INTERVAL 75 MINUTE), INTERVAL 736 MINUTE));

INSERT INTO verdict (case_id, instance, ruling, order_text, reason, penalty, cited_precedents, public_stats, planner_trace, jury_result, jury_p, jury_d, jury_settle, is_matched, created_at) VALUES
  (1, 1, 'D', '피고는 원고에게 다음 만남에서 진심을 담은 손편지를 건넨다. 선물 금액의 차액을 지급할 의무는 없다.', '[{"issue":"선물에 반대급부 의무가 있는가","judgment":"선물은 증여의 성격을 가지며 같은 금액으로 답례할 법적 · 관습적 의무는 인정되지 않는다."},{"issue":"성의 표시가 부족했는가","judgment":"피고가 당일 가장 먼저 축하했고 형편이 어려웠던 사정을 고려하면 성의가 없었다고 보기 어렵다."}]', '피고는 손편지 한 장을 쓴다', '[]', '[]', '["1. getCaseSummary, getStatement(A/B 익명), getArguments","2. extractIssues → 2개 [TASTE, PROMISE]","3. searchPrecedents x2 → 판례 0건","4. [TASTE] 취향 · 약속 쟁점 - webSearch, getPublicStats 건너뜀","5. getCategoryStats(친구)","6. judge → 판결문 작성"]', 'P', 9, 6, 3, 0, DATE_ADD(@lw, INTERVAL 18 HOUR)),
  (2, 1, 'P', '피고는 원고에게 탕수육 작은 접시 하나를 사되 소스는 따로 담아 제공한다.', '[{"issue":"공용 음식에 소스를 부은 행위가 예절에 어긋나는가","judgment":"여러 사람이 먹는 음식의 조리 방식을 바꾸기 전에는 동석자의 의사를 묻는 것이 통상의 예절이다."},{"issue":"군만두로 손해가 회복되었는가","judgment":"군만두는 탕수육과 다른 음식이므로 원고의 손해를 온전히 회복했다고 보기 어렵다."}]', '피고는 탕수육 소 한 접시를 사되 소스는 따로 낸다', '[]', '[]', '["1. getCaseSummary, getStatement(A/B 익명), getArguments","2. extractIssues → 2개 [TASTE, PROMISE]","3. searchPrecedents x2 → 판례 0건","4. [TASTE] 취향 · 약속 쟁점 - webSearch, getPublicStats 건너뜀","5. getCategoryStats(음식)","6. judge → 판결문 작성"]', 'P', 12, 4, 2, 1, DATE_ADD(@lw, INTERVAL 42 HOUR)),
  (3, 1, 'SETTLE', '원고와 피고는 급한 지시가 생기면 이유와 예상 소요 시간을 함께 알리기로 합의한다.', '[{"issue":"퇴근 직전 지시가 부당한가","judgment":"피고에게 일정 변경이라는 사정이 있었으나 같은 주에 반복된 점은 원고의 부담을 키웠다."},{"issue":"보상이 있었는가","judgment":"늦은 출근 허용은 일부 보상이 되지만 사전에 합의된 것은 아니었다."}]', '피고는 팀 회의에서 지시 규칙을 먼저 제안한다', '[]', '[]', '["1. getCaseSummary, getStatement(A/B 익명), getArguments","2. extractIssues → 2개 [TASTE, PROMISE]","3. searchPrecedents x2 → 판례 0건","4. [TASTE] 취향 · 약속 쟁점 - webSearch, getPublicStats 건너뜀","5. getCategoryStats(직장)","6. judge → 판결문 작성"]', 'SETTLE', 8, 3, 9, 1, DATE_ADD(@lw, INTERVAL 42 HOUR)),
  (4, 1, 'P', '피고 측 참석자들은 원고에게 술값 해당분 1만 5천 원을 돌려준다.', '[{"issue":"사전 합의가 술값까지 포함하는가","judgment":"1/N 합의는 통상 함께 소비한 비용을 전제로 하며 한 사람이 전혀 소비하지 않은 품목까지 포함한다고 보기 어렵다."},{"issue":"원고의 문제 제기가 늦었는가","judgment":"계산 직후 바로 이의를 제기했으므로 늦었다고 보기 어렵다."}]', '피고는 다음 모임에서 원고의 음료를 산다', '[]', '[]', '["1. getCaseSummary, getStatement(A/B 익명), getArguments","2. extractIssues → 2개 [TASTE, PROMISE]","3. searchPrecedents x2 → 판례 0건","4. [TASTE] 취향 · 약속 쟁점 - webSearch, getPublicStats 건너뜀","5. getCategoryStats(돈)","6. judge → 판결문 작성"]', 'P', 11, 5, 2, 1, DATE_ADD(@lw, INTERVAL 66 HOUR)),
  (5, 1, 'P', '피고는 평일 밤 10시 이후 세탁기 탈수를 하지 않는다. 다만 주말에는 밤 10시 30분까지 허용한다.', '[{"issue":"관리규약 위반 여부","judgment":"공동주택 관리규약상 야간 소음 자제 조항이 있으므로 반복적 야간 사용은 규약 취지에 어긋난다."},{"issue":"피고의 노력","judgment":"방진 패드 설치는 인정되나 소음이 여전히 전달되는 이상 시간 조정이 필요하다."}]', '피고는 아래층에 귤 한 봉지를 건넨다', '[]', '[]', '["1. getCaseSummary, getStatement(A/B 익명), getArguments","2. extractIssues → 2개 [TASTE, PROMISE]","3. searchPrecedents x2 → 판례 0건","4. [TASTE] 취향 · 약속 쟁점 - webSearch, getPublicStats 건너뜀","5. getCategoryStats(이웃)","6. judge → 판결문 작성"]', 'P', 10, 6, 3, 1, DATE_ADD(@lw, INTERVAL 66 HOUR)),
  (6, 1, 'D', '원고의 청구를 기각한다. 다만 피고는 앞으로 일정이 있을 때 짧은 답이라도 남기도록 노력한다.', '[{"issue":"답장 지연이 무시에 해당하는가","judgment":"피고가 워크숍 일정을 미리 알렸으므로 연락이 어려운 사정을 원고도 알 수 있었다."},{"issue":"사후 조치","judgment":"피고가 돌아와 곧바로 전화한 것은 관계를 소홀히 하지 않았다는 사정으로 볼 수 있다."}]', '피고는 다음 데이트 장소를 원고가 고르게 한다', '[]', '[]', '["1. getCaseSummary, getStatement(A/B 익명), getArguments","2. extractIssues → 2개 [TASTE, PROMISE]","3. searchPrecedents x2 → 판례 0건","4. [TASTE] 취향 · 약속 쟁점 - webSearch, getPublicStats 건너뜀","5. getCategoryStats(연애)","6. judge → 판결문 작성"]', 'D', 6, 10, 3, 1, DATE_ADD(@lw, INTERVAL 90 HOUR)),
  (7, 1, 'SETTLE', '원고와 피고는 이름표 규칙을 다시 확인하고 각자 칸을 나누어 쓴다. 푸딩 문제는 피고가 이미 사 온 것으로 갈음한다.', '[{"issue":"이름표 규칙의 효력","judgment":"두 사람이 정한 규칙이 있으므로 이름표가 없는 물건에 대한 기대 보호는 약해진다."},{"issue":"원상회복","judgment":"피고가 같은 푸딩을 사 와 손해는 이미 회복되었다."}]', '두 사람이 함께 냉장고 정리를 한다', '[]', '[]', '["1. getCaseSummary, getStatement(A/B 익명), getArguments","2. extractIssues → 2개 [TASTE, PROMISE]","3. searchPrecedents x2 → 판례 0건","4. [TASTE] 취향 · 약속 쟁점 - webSearch, getPublicStats 건너뜀","5. getCategoryStats(생활)","6. judge → 판결문 작성"]', 'SETTLE', 5, 4, 10, 1, DATE_ADD(@lw, INTERVAL 90 HOUR)),
  (8, 1, 'SETTLE', '원고와 피고는 용돈을 소득 비율로 나누되 병원 동행 등 시간을 쓰는 일은 번갈아 맡는다.', '[{"issue":"균등 분담 의무가 있는가","judgment":"형제 사이에 균등 분담을 정한 약정이 없어 어느 한쪽 기준을 강제하기 어렵다."},{"issue":"비금전적 기여","judgment":"병원 동행 같은 시간 기여도 부양의 한 형태로 평가할 수 있다."}]', '두 사람이 다음 명절 장보기를 함께 한다', '[]', '[]', '["1. getCaseSummary, getStatement(A/B 익명), getArguments","2. extractIssues → 2개 [TASTE, PROMISE]","3. searchPrecedents x2 → 판례 0건","4. [TASTE] 취향 · 약속 쟁점 - webSearch, getPublicStats 건너뜀","5. getCategoryStats(가족)","6. judge → 판결문 작성"]', 'SETTLE', 6, 5, 9, 1, DATE_ADD(@lw, INTERVAL 114 HOUR)),
  (9, 1, 'P', '피고는 원고에게 우산을 내일 출근 시 반환하고 편의점 우산값 5천 원을 지급한다.', '[{"issue":"반환 의무 지체","judgment":"빌린 물건은 약속한 때 돌려주어야 하며 두 번의 요청 뒤에도 반환하지 않은 것은 지체에 해당한다."},{"issue":"손해 범위","judgment":"반환 지체로 원고가 산 편의점 우산값은 직접 손해로 볼 수 있다."}]', '피고는 우산에 고맙다는 포스트잇을 붙여 돌려준다', '[]', '[]', '["1. getCaseSummary, getStatement(A/B 익명), getArguments","2. extractIssues → 2개 [TASTE, PROMISE]","3. searchPrecedents x2 → 판례 0건","4. [TASTE] 취향 · 약속 쟁점 - webSearch, getPublicStats 건너뜀","5. getCategoryStats(직장)","6. judge → 판결문 작성"]', 'P', 15, 2, 1, 1, DATE_ADD(@lw, INTERVAL 114 HOUR)),
  (10, 1, 'SETTLE', '원고와 피고는 설정 온도를 24도로 하고 피고 자리에 바람막이를 설치한다.', '[{"issue":"어느 온도가 적정한가","judgment":"권장 냉방 온도와 두 사람의 체감 차이를 함께 고려하면 한쪽 기준을 그대로 받아들이기 어렵다."},{"issue":"자리 배치","judgment":"피고 자리가 송풍구 바로 아래인 구조적 사정이 갈등을 키웠다."}]', '두 사람이 바람막이 설치 비용을 반씩 낸다', '[]', '[]', '["1. getCaseSummary, getStatement(A/B 익명), getArguments","2. extractIssues → 2개 [TASTE, PROMISE]","3. searchPrecedents x2 → 판례 0건","4. [TASTE] 취향 · 약속 쟁점 - webSearch, getPublicStats 건너뜀","5. getCategoryStats(생활)","6. judge → 판결문 작성"]', 'P', 9, 4, 7, 0, DATE_ADD(@lw, INTERVAL 138 HOUR)),
  (11, 1, 'D', '원고의 청구를 기각한다. 다음 여행지는 원고가 먼저 제안한다.', '[{"issue":"절차상 문제","judgment":"피고가 예약 전 단톡방에 의견을 물었고 이틀간 반응이 없었던 점을 고려하면 일방적 결정으로 보기 어렵다."},{"issue":"예약의 긴급성","judgment":"숙소 마감 우려는 합리적인 사정이다."}]', '피고는 여행 첫날 커피를 산다', '[]', '[]', '["1. getCaseSummary, getStatement(A/B 익명), getArguments","2. extractIssues → 2개 [TASTE, PROMISE]","3. searchPrecedents x2 → 판례 0건","4. [TASTE] 취향 · 약속 쟁점 - webSearch, getPublicStats 건너뜀","5. getCategoryStats(친구)","6. judge → 판결문 작성"]', 'D', 5, 11, 2, 1, DATE_ADD(@lw, INTERVAL 138 HOUR)),
  (12, 1, 'P', '피고는 원고에게 다음 배달 때 원고가 고른 사이드 메뉴 하나를 산다.', '[{"issue":"배부르다는 말의 의미","judgment":"원고가 배부르다고 한 시점과 마지막 조각을 먹은 시점 사이에 차이가 있어 포기 의사로 보기 어렵다."},{"issue":"분배의 형평","judgment":"먹은 양의 차이가 커서 마지막 조각은 덜 먹은 쪽에 먼저 권하는 것이 형평에 맞다."}]', '피고는 다음 배달 때 사이드 메뉴를 산다', '[]', '[]', '["1. getCaseSummary, getStatement(A/B 익명), getArguments","2. extractIssues → 2개 [TASTE, PROMISE]","3. searchPrecedents x2 → 판례 0건","4. [TASTE] 취향 · 약속 쟁점 - webSearch, getPublicStats 건너뜀","5. getCategoryStats(음식)","6. judge → 판결문 작성"]', 'P', 9, 6, 3, 1, DATE_ADD(@lw, INTERVAL 162 HOUR)),
  (13, 1, 'P', '피고는 원고에게 택시비 중 기본요금 4,800원을 지급한다.', '[{"issue":"지각에 대한 책임","judgment":"지하철 지연은 불가피한 사정이나 늦는다는 연락을 하지 않은 점은 피고의 책임이다."},{"issue":"손해 범위","judgment":"가격 할인은 일부 보상이지만 택시비 전부를 갈음하지는 않는다."}]', '피고는 다음 거래에서 10분 먼저 도착한다', '[]', '[]', '["1. getCaseSummary, getStatement(A/B 익명), getArguments","2. extractIssues → 2개 [TASTE, PROMISE]","3. searchPrecedents x2 → 판례 0건","4. [TASTE] 취향 · 약속 쟁점 - webSearch, getPublicStats 건너뜀","5. getCategoryStats(돈)","6. judge → 판결문 작성"]', 'P', 10, 5, 3, 1, DATE_ADD(@lw, INTERVAL -102 HOUR)),
  (14, 1, 'SETTLE', '피고는 원고에게 사과하고, 관리사무소는 이사 시 출근 시간대 사용 제한 안내문을 붙인다.', '[{"issue":"이사 신고의 효력","judgment":"관리사무소 신고는 했으나 주민 안내가 없어 다른 주민이 대비할 수 없었다."},{"issue":"출근 시간대 이용","judgment":"출근 시간대 장시간 점유는 다른 주민의 불편이 크다."}]', '피고는 엘리베이터에 감사 인사문을 붙인다', '[]', '[]', '["1. getCaseSummary, getStatement(A/B 익명), getArguments","2. extractIssues → 2개 [TASTE, PROMISE]","3. searchPrecedents x2 → 판례 0건","4. [TASTE] 취향 · 약속 쟁점 - webSearch, getPublicStats 건너뜀","5. getCategoryStats(이웃)","6. judge → 판결문 작성"]', 'SETTLE', 6, 4, 8, 1, DATE_ADD(@lw, INTERVAL -126 HOUR)),
  (15, 1, 'D', '원고의 청구를 기각한다.', '[{"issue":"축의금의 성격","judgment":"축의금은 증여이며 같은 금액으로 답할 법적 의무는 없다."},{"issue":"피고의 사정","judgment":"수입 감소와 식사를 하지 않은 점을 고려하면 성의가 없었다고 보기 어렵다."}]', '피고는 원고 부부를 집들이에 초대한다', '[]', '[]', '["1. getCaseSummary, getStatement(A/B 익명), getArguments","2. extractIssues → 2개 [TASTE, PROMISE]","3. searchPrecedents x2 → 판례 0건","4. [TASTE] 취향 · 약속 쟁점 - webSearch, getPublicStats 건너뜀","5. getCategoryStats(친구)","6. judge → 판결문 작성"]', 'P', 11, 6, 2, 0, DATE_ADD(@lw, INTERVAL -198 HOUR)),
  (16, 1, 'P', '피고는 붐비는 시간대에 기구를 번갈아 쓰자는 요청을 받아들인다.', '[{"issue":"기구 사용 매너","judgment":"규칙이 없더라도 붐비는 시간대에는 번갈아 쓰는 것이 공동 시설 이용의 통상적 매너다."},{"issue":"원고의 태도","judgment":"가까이서 기다린 점은 불편을 줄 수 있으나 피고의 장시간 사용을 정당화하지는 않는다."}]', '피고는 원고에게 단백질 음료 하나를 산다', '[]', '[]', '["1. getCaseSummary, getStatement(A/B 익명), getArguments","2. extractIssues → 2개 [TASTE, PROMISE]","3. searchPrecedents x2 → 판례 0건","4. [TASTE] 취향 · 약속 쟁점 - webSearch, getPublicStats 건너뜀","5. getCategoryStats(생활)","6. judge → 판결문 작성"]', 'P', 12, 5, 1, 1, DATE_ADD(@lw, INTERVAL -270 HOUR));

INSERT INTO reaction (target_type, target_id, member_id, up) VALUES
  ('CASE', 1, 4, 1),
  ('CASE', 1, 19, 1),
  ('CASE', 1, 28, 1),
  ('CASE', 1, 3, 1),
  ('CASE', 1, 23, 1),
  ('CASE', 1, 5, 1),
  ('CASE', 1, 29, 1),
  ('CASE', 1, 14, 1),
  ('CASE', 1, 22, 1),
  ('CASE', 1, 20, 1),
  ('CASE', 1, 18, 1),
  ('CASE', 1, 17, 1),
  ('CASE', 1, 30, 1),
  ('CASE', 1, 38, 1),
  ('CASE', 1, 25, 1),
  ('CASE', 1, 35, 0),
  ('CASE', 1, 32, 0),
  ('CASE', 2, 32, 1),
  ('CASE', 2, 15, 1),
  ('CASE', 2, 30, 1),
  ('CASE', 2, 7, 1),
  ('CASE', 2, 4, 1),
  ('CASE', 2, 3, 1),
  ('CASE', 2, 34, 1),
  ('CASE', 2, 2, 1),
  ('CASE', 2, 17, 1),
  ('CASE', 2, 18, 1),
  ('CASE', 2, 13, 1),
  ('CASE', 2, 23, 1),
  ('CASE', 2, 25, 1),
  ('CASE', 2, 37, 1),
  ('CASE', 2, 28, 0),
  ('CASE', 2, 27, 0),
  ('CASE', 3, 8, 1),
  ('CASE', 3, 7, 1),
  ('CASE', 3, 14, 1),
  ('CASE', 3, 2, 1),
  ('CASE', 3, 12, 1),
  ('CASE', 3, 32, 1),
  ('CASE', 3, 3, 1),
  ('CASE', 3, 33, 1),
  ('CASE', 3, 18, 1),
  ('CASE', 3, 10, 1),
  ('CASE', 3, 31, 1),
  ('CASE', 3, 27, 1),
  ('CASE', 3, 20, 1),
  ('CASE', 3, 16, 1),
  ('CASE', 3, 37, 1),
  ('CASE', 3, 22, 1),
  ('CASE', 3, 36, 1),
  ('CASE', 3, 39, 1),
  ('CASE', 3, 38, 1),
  ('CASE', 3, 11, 1),
  ('CASE', 3, 40, 1),
  ('CASE', 3, 4, 1),
  ('CASE', 3, 28, 0),
  ('CASE', 3, 26, 0),
  ('CASE', 4, 27, 1),
  ('CASE', 4, 40, 1),
  ('CASE', 4, 5, 1),
  ('CASE', 4, 14, 1),
  ('CASE', 4, 18, 1),
  ('CASE', 4, 6, 1),
  ('CASE', 4, 33, 1),
  ('CASE', 4, 17, 1),
  ('CASE', 4, 24, 1),
  ('CASE', 4, 8, 1),
  ('CASE', 4, 2, 1),
  ('CASE', 4, 38, 1),
  ('CASE', 4, 34, 1),
  ('CASE', 4, 25, 1),
  ('CASE', 4, 20, 1),
  ('CASE', 4, 29, 1),
  ('CASE', 4, 32, 1),
  ('CASE', 4, 15, 1),
  ('CASE', 4, 9, 1),
  ('CASE', 4, 3, 0),
  ('CASE', 4, 16, 0),
  ('CASE', 5, 22, 1),
  ('CASE', 5, 18, 1),
  ('CASE', 5, 39, 1),
  ('CASE', 5, 13, 1),
  ('CASE', 5, 9, 1),
  ('CASE', 5, 26, 1),
  ('CASE', 5, 41, 1),
  ('CASE', 5, 32, 1),
  ('CASE', 5, 20, 1),
  ('CASE', 5, 16, 1),
  ('CASE', 5, 30, 1),
  ('CASE', 5, 17, 0),
  ('CASE', 5, 19, 0),
  ('CASE', 6, 31, 1),
  ('CASE', 6, 18, 1),
  ('CASE', 6, 25, 1),
  ('CASE', 6, 26, 1),
  ('CASE', 6, 24, 1),
  ('CASE', 6, 14, 1),
  ('CASE', 6, 22, 1),
  ('CASE', 6, 40, 1),
  ('CASE', 6, 19, 1),
  ('CASE', 6, 38, 1),
  ('CASE', 6, 36, 1),
  ('CASE', 6, 2, 1),
  ('CASE', 6, 13, 1),
  ('CASE', 6, 4, 1),
  ('CASE', 6, 5, 1),
  ('CASE', 6, 10, 1),
  ('CASE', 6, 7, 1),
  ('CASE', 6, 28, 0),
  ('CASE', 6, 29, 0),
  ('CASE', 7, 26, 1),
  ('CASE', 7, 32, 1),
  ('CASE', 7, 24, 1),
  ('CASE', 7, 36, 1),
  ('CASE', 7, 37, 1),
  ('CASE', 7, 9, 1),
  ('CASE', 7, 27, 1),
  ('CASE', 7, 39, 1),
  ('CASE', 7, 10, 1),
  ('CASE', 7, 23, 1),
  ('CASE', 7, 12, 1),
  ('CASE', 7, 29, 0),
  ('CASE', 7, 3, 0),
  ('CASE', 8, 32, 1),
  ('CASE', 8, 31, 1),
  ('CASE', 8, 25, 1),
  ('CASE', 8, 41, 1),
  ('CASE', 8, 15, 1),
  ('CASE', 8, 19, 1),
  ('CASE', 8, 40, 1),
  ('CASE', 8, 4, 1),
  ('CASE', 8, 10, 1),
  ('CASE', 8, 35, 1),
  ('CASE', 8, 5, 1),
  ('CASE', 8, 14, 1),
  ('CASE', 8, 24, 0),
  ('CASE', 8, 12, 0),
  ('CASE', 9, 16, 1),
  ('CASE', 9, 3, 1),
  ('CASE', 9, 29, 1),
  ('CASE', 9, 31, 1),
  ('CASE', 9, 12, 1),
  ('CASE', 9, 25, 1),
  ('CASE', 9, 7, 1),
  ('CASE', 9, 23, 1),
  ('CASE', 9, 28, 0),
  ('CASE', 9, 19, 0),
  ('CASE', 10, 17, 1),
  ('CASE', 10, 22, 1),
  ('CASE', 10, 24, 1),
  ('CASE', 10, 6, 1),
  ('CASE', 10, 34, 1),
  ('CASE', 10, 30, 1),
  ('CASE', 10, 16, 1),
  ('CASE', 10, 5, 1),
  ('CASE', 10, 18, 1),
  ('CASE', 10, 37, 1),
  ('CASE', 10, 9, 1),
  ('CASE', 10, 11, 1),
  ('CASE', 10, 3, 1),
  ('CASE', 10, 12, 1),
  ('CASE', 10, 25, 0),
  ('CASE', 10, 4, 0),
  ('CASE', 11, 40, 1),
  ('CASE', 11, 11, 1),
  ('CASE', 11, 18, 1),
  ('CASE', 11, 31, 1),
  ('CASE', 11, 24, 1),
  ('CASE', 11, 7, 1),
  ('CASE', 11, 34, 1),
  ('CASE', 11, 8, 1),
  ('CASE', 11, 29, 1),
  ('CASE', 11, 21, 0),
  ('CASE', 11, 28, 0),
  ('CASE', 12, 39, 1),
  ('CASE', 12, 22, 1),
  ('CASE', 12, 17, 1),
  ('CASE', 12, 27, 1),
  ('CASE', 12, 32, 1),
  ('CASE', 12, 15, 1),
  ('CASE', 12, 26, 1),
  ('CASE', 12, 40, 1),
  ('CASE', 12, 23, 1),
  ('CASE', 12, 4, 1),
  ('CASE', 12, 7, 0),
  ('CASE', 12, 11, 0),
  ('CASE', 13, 21, 1),
  ('CASE', 13, 6, 1),
  ('CASE', 13, 17, 1),
  ('CASE', 13, 16, 1),
  ('CASE', 13, 37, 1),
  ('CASE', 13, 4, 1),
  ('CASE', 13, 5, 1),
  ('CASE', 13, 7, 1),
  ('CASE', 13, 25, 1),
  ('CASE', 13, 34, 1),
  ('CASE', 13, 30, 1),
  ('CASE', 13, 10, 1),
  ('CASE', 13, 29, 1),
  ('CASE', 13, 33, 1),
  ('CASE', 13, 12, 1),
  ('CASE', 13, 38, 1),
  ('CASE', 13, 39, 1),
  ('CASE', 13, 28, 1),
  ('CASE', 13, 15, 1),
  ('CASE', 13, 22, 0),
  ('CASE', 13, 27, 0),
  ('CASE', 14, 3, 1),
  ('CASE', 14, 24, 1),
  ('CASE', 14, 13, 1),
  ('CASE', 14, 34, 1),
  ('CASE', 14, 9, 1),
  ('CASE', 14, 25, 1),
  ('CASE', 14, 21, 1),
  ('CASE', 14, 32, 1),
  ('CASE', 14, 28, 1),
  ('CASE', 14, 11, 1),
  ('CASE', 14, 35, 0),
  ('CASE', 14, 20, 0),
  ('CASE', 15, 30, 1),
  ('CASE', 15, 33, 1),
  ('CASE', 15, 11, 1),
  ('CASE', 15, 26, 1),
  ('CASE', 15, 9, 1),
  ('CASE', 15, 17, 1),
  ('CASE', 15, 25, 1),
  ('CASE', 15, 18, 1),
  ('CASE', 15, 38, 0),
  ('CASE', 15, 4, 0),
  ('CASE', 16, 30, 1),
  ('CASE', 16, 2, 1),
  ('CASE', 16, 39, 1),
  ('CASE', 16, 35, 1),
  ('CASE', 16, 40, 1),
  ('CASE', 16, 8, 1),
  ('CASE', 16, 3, 1),
  ('CASE', 16, 32, 1),
  ('CASE', 16, 13, 1),
  ('CASE', 16, 15, 1),
  ('CASE', 16, 41, 1),
  ('CASE', 16, 24, 1),
  ('CASE', 16, 23, 1),
  ('CASE', 16, 10, 1),
  ('CASE', 16, 28, 1),
  ('CASE', 16, 38, 1),
  ('CASE', 16, 36, 1),
  ('CASE', 16, 19, 0),
  ('CASE', 16, 31, 0),
  ('CASE', 17, 21, 1),
  ('CASE', 17, 10, 1),
  ('CASE', 17, 13, 1),
  ('CASE', 17, 35, 1),
  ('CASE', 17, 36, 1),
  ('CASE', 17, 14, 1),
  ('CASE', 17, 11, 1),
  ('CASE', 17, 31, 1),
  ('CASE', 17, 6, 1),
  ('CASE', 17, 18, 1),
  ('CASE', 17, 22, 1),
  ('CASE', 17, 40, 0),
  ('CASE', 17, 2, 0),
  ('CASE', 18, 20, 1),
  ('CASE', 18, 30, 1),
  ('CASE', 18, 4, 1),
  ('CASE', 18, 3, 1),
  ('CASE', 18, 21, 1),
  ('CASE', 18, 26, 1),
  ('CASE', 18, 10, 1),
  ('CASE', 18, 11, 1),
  ('CASE', 18, 2, 1),
  ('CASE', 18, 37, 1),
  ('CASE', 18, 29, 1),
  ('CASE', 18, 15, 1),
  ('CASE', 18, 23, 1),
  ('CASE', 18, 5, 1),
  ('CASE', 18, 34, 1),
  ('CASE', 18, 24, 0),
  ('CASE', 18, 9, 0),
  ('CASE', 19, 38, 1),
  ('CASE', 19, 11, 1),
  ('CASE', 19, 8, 1),
  ('CASE', 19, 2, 1),
  ('CASE', 19, 31, 1),
  ('CASE', 19, 37, 1),
  ('CASE', 19, 20, 1),
  ('CASE', 19, 3, 1),
  ('CASE', 19, 10, 1),
  ('CASE', 19, 5, 1),
  ('CASE', 19, 21, 1),
  ('CASE', 19, 35, 1),
  ('CASE', 19, 13, 1),
  ('CASE', 19, 9, 0),
  ('CASE', 19, 22, 0),
  ('CASE', 23, 4, 1),
  ('CASE', 23, 8, 1),
  ('CASE', 23, 34, 1),
  ('CASE', 23, 20, 1),
  ('CASE', 23, 33, 1),
  ('CASE', 23, 6, 1),
  ('CASE', 23, 29, 1),
  ('CASE', 23, 7, 1),
  ('CASE', 23, 17, 0),
  ('CASE', 23, 9, 1),
  ('CASE', 23, 3, 1),
  ('CASE', 23, 25, 1),
  ('CASE', 24, 26, 1),
  ('CASE', 24, 22, 1),
  ('CASE', 24, 32, 1),
  ('CASE', 24, 15, 1),
  ('CASE', 24, 39, 1),
  ('CASE', 24, 6, 1),
  ('CASE', 24, 35, 1),
  ('CASE', 24, 41, 1),
  ('CASE', 24, 3, 0),
  ('CASE', 24, 10, 1),
  ('CASE', 24, 24, 1),
  ('CASE', 24, 31, 1),
  ('CASE', 24, 17, 1),
  ('CASE', 25, 36, 1),
  ('CASE', 25, 23, 1),
  ('CASE', 25, 35, 1),
  ('CASE', 25, 3, 1),
  ('CASE', 25, 27, 1),
  ('CASE', 25, 15, 1),
  ('CASE', 25, 17, 1),
  ('CASE', 25, 6, 1),
  ('CASE', 25, 4, 0),
  ('CASE', 25, 21, 1),
  ('CASE', 25, 5, 1),
  ('CASE', 25, 9, 1),
  ('CASE', 25, 7, 1),
  ('CASE', 25, 32, 1),
  ('CASE', 26, 12, 1),
  ('CASE', 26, 8, 1),
  ('CASE', 26, 38, 1),
  ('CASE', 26, 31, 1),
  ('CASE', 26, 33, 1),
  ('CASE', 26, 2, 1),
  ('CASE', 26, 36, 1),
  ('CASE', 26, 22, 1),
  ('CASE', 26, 24, 0),
  ('CASE', 26, 18, 1),
  ('CASE', 26, 40, 1),
  ('CASE', 26, 29, 1),
  ('CASE', 26, 39, 1),
  ('CASE', 26, 41, 1),
  ('CASE', 26, 5, 1),
  ('CASE', 27, 6, 1),
  ('CASE', 27, 35, 1),
  ('CASE', 27, 39, 1),
  ('CASE', 27, 33, 1),
  ('CASE', 27, 16, 1),
  ('CASE', 27, 14, 1),
  ('CASE', 27, 19, 1),
  ('CASE', 27, 13, 1),
  ('CASE', 27, 36, 0),
  ('CASE', 27, 28, 1),
  ('CASE', 27, 27, 1),
  ('CASE', 27, 17, 1),
  ('CASE', 27, 34, 1),
  ('CASE', 27, 41, 1),
  ('CASE', 27, 32, 1),
  ('CASE', 27, 24, 1),
  ('CASE', 28, 33, 1),
  ('CASE', 28, 41, 1),
  ('CASE', 28, 31, 1),
  ('CASE', 28, 4, 1),
  ('CASE', 28, 17, 1),
  ('CASE', 28, 35, 1),
  ('CASE', 28, 37, 1),
  ('CASE', 28, 16, 1),
  ('CASE', 28, 8, 0),
  ('CASE', 28, 5, 1),
  ('CASE', 28, 30, 1),
  ('CASE', 28, 3, 1),
  ('CASE', 28, 7, 1),
  ('CASE', 28, 29, 1),
  ('CASE', 28, 21, 1),
  ('CASE', 28, 24, 1),
  ('CASE', 28, 26, 1),
  ('CASE', 29, 38, 1),
  ('CASE', 29, 23, 1),
  ('CASE', 29, 5, 1),
  ('CASE', 29, 4, 1),
  ('CASE', 29, 11, 1),
  ('CASE', 29, 28, 1),
  ('CASE', 29, 32, 1),
  ('CASE', 29, 15, 1),
  ('CASE', 29, 24, 0),
  ('CASE', 29, 10, 1),
  ('CASE', 29, 41, 1),
  ('CASE', 29, 16, 1),
  ('CASE', 29, 26, 1),
  ('CASE', 29, 22, 1),
  ('CASE', 29, 25, 1),
  ('CASE', 29, 31, 1),
  ('CASE', 29, 37, 1),
  ('CASE', 29, 33, 0),
  ('CASE', 30, 20, 1),
  ('CASE', 30, 41, 1),
  ('CASE', 30, 34, 1),
  ('CASE', 30, 40, 1),
  ('CASE', 30, 2, 1),
  ('CASE', 30, 28, 1),
  ('CASE', 30, 33, 1),
  ('CASE', 30, 4, 1),
  ('CASE', 30, 23, 0),
  ('CASE', 30, 10, 1),
  ('CASE', 30, 22, 1),
  ('CASE', 30, 16, 1),
  ('CASE', 30, 6, 1),
  ('CASE', 30, 14, 1),
  ('CASE', 30, 35, 1),
  ('CASE', 30, 13, 1),
  ('CASE', 30, 18, 1),
  ('CASE', 30, 21, 0),
  ('CASE', 30, 3, 1),
  ('CASE', 31, 20, 1),
  ('CASE', 31, 23, 1),
  ('CASE', 31, 5, 1),
  ('CASE', 31, 21, 1),
  ('CASE', 31, 2, 1),
  ('CASE', 31, 33, 1),
  ('CASE', 31, 26, 1),
  ('CASE', 31, 32, 1),
  ('CASE', 31, 38, 0),
  ('CASE', 31, 41, 1),
  ('CASE', 31, 6, 1),
  ('CASE', 31, 37, 1),
  ('CASE', 31, 18, 1),
  ('CASE', 31, 34, 1),
  ('CASE', 31, 22, 1),
  ('CASE', 31, 12, 1),
  ('CASE', 31, 27, 1),
  ('CASE', 31, 25, 0),
  ('CASE', 31, 39, 1),
  ('CASE', 31, 31, 1),
  ('CASE', 32, 6, 1),
  ('CASE', 32, 5, 1),
  ('CASE', 32, 33, 1),
  ('CASE', 32, 41, 1),
  ('CASE', 32, 21, 1),
  ('CASE', 32, 40, 1),
  ('CASE', 32, 34, 1),
  ('CASE', 32, 27, 1),
  ('CASE', 32, 26, 0),
  ('CASE', 32, 16, 1),
  ('CASE', 32, 31, 1),
  ('CASE', 32, 9, 1),
  ('CASE', 33, 21, 1),
  ('CASE', 33, 20, 1),
  ('CASE', 33, 5, 1),
  ('CASE', 33, 25, 1),
  ('CASE', 33, 23, 1),
  ('CASE', 33, 28, 1),
  ('CASE', 33, 30, 1),
  ('CASE', 33, 17, 1),
  ('CASE', 33, 34, 0),
  ('CASE', 33, 19, 1),
  ('CASE', 33, 32, 1),
  ('CASE', 33, 9, 1),
  ('CASE', 33, 36, 1),
  ('CASE', 34, 35, 1),
  ('CASE', 34, 40, 1),
  ('CASE', 34, 34, 1),
  ('CASE', 34, 12, 1),
  ('CASE', 34, 7, 1),
  ('CASE', 34, 16, 1),
  ('CASE', 34, 23, 1),
  ('CASE', 34, 20, 1),
  ('CASE', 34, 10, 0),
  ('CASE', 34, 38, 1),
  ('CASE', 34, 11, 1),
  ('CASE', 34, 31, 1),
  ('CASE', 34, 41, 1),
  ('CASE', 34, 22, 1),
  ('CASE', 35, 32, 1),
  ('CASE', 35, 38, 1),
  ('CASE', 35, 17, 1),
  ('CASE', 35, 22, 1),
  ('CASE', 35, 24, 1),
  ('CASE', 35, 27, 1),
  ('CASE', 35, 19, 1),
  ('CASE', 35, 16, 1),
  ('CASE', 35, 14, 0),
  ('CASE', 35, 9, 1),
  ('CASE', 35, 12, 1),
  ('CASE', 35, 21, 1),
  ('CASE', 35, 2, 1),
  ('CASE', 35, 37, 1),
  ('CASE', 35, 25, 1),
  ('CASE', 36, 11, 1),
  ('CASE', 36, 32, 1),
  ('CASE', 36, 35, 1),
  ('CASE', 36, 17, 1),
  ('CASE', 36, 36, 1),
  ('CASE', 36, 14, 1),
  ('CASE', 36, 24, 1),
  ('CASE', 36, 34, 1),
  ('CASE', 36, 6, 0),
  ('CASE', 36, 20, 1),
  ('CASE', 36, 21, 1),
  ('CASE', 36, 3, 1),
  ('CASE', 36, 10, 1),
  ('CASE', 36, 18, 1),
  ('CASE', 36, 41, 1),
  ('CASE', 36, 13, 1),
  ('CASE', 37, 33, 1),
  ('CASE', 37, 14, 1),
  ('CASE', 37, 3, 1),
  ('CASE', 37, 29, 1),
  ('CASE', 37, 18, 1),
  ('CASE', 37, 7, 1),
  ('CASE', 37, 17, 1),
  ('CASE', 37, 24, 1),
  ('CASE', 37, 34, 0),
  ('CASE', 37, 31, 1),
  ('CASE', 37, 26, 1),
  ('CASE', 37, 15, 1),
  ('CASE', 37, 11, 1),
  ('CASE', 37, 22, 1),
  ('CASE', 37, 36, 1),
  ('CASE', 37, 38, 1),
  ('CASE', 37, 30, 1),
  ('CASE', 38, 12, 1),
  ('CASE', 38, 26, 1),
  ('CASE', 38, 29, 1),
  ('CASE', 38, 33, 1),
  ('CASE', 38, 10, 1),
  ('CASE', 38, 13, 1),
  ('CASE', 38, 20, 1),
  ('CASE', 38, 28, 1),
  ('CASE', 38, 16, 0),
  ('CASE', 38, 19, 1),
  ('CASE', 38, 36, 1),
  ('CASE', 38, 8, 1),
  ('CASE', 38, 4, 1),
  ('CASE', 38, 40, 1),
  ('CASE', 38, 30, 1),
  ('CASE', 38, 24, 1),
  ('CASE', 38, 6, 1),
  ('CASE', 38, 3, 0),
  ('CASE', 39, 19, 1),
  ('CASE', 39, 6, 1),
  ('CASE', 39, 13, 1),
  ('CASE', 39, 30, 1),
  ('CASE', 39, 4, 1),
  ('CASE', 39, 31, 1),
  ('CASE', 39, 27, 1),
  ('CASE', 39, 18, 1),
  ('CASE', 39, 20, 0),
  ('CASE', 39, 8, 1),
  ('CASE', 39, 5, 1),
  ('CASE', 39, 40, 1),
  ('CASE', 39, 7, 1),
  ('CASE', 39, 9, 1),
  ('CASE', 39, 10, 1),
  ('CASE', 39, 22, 1),
  ('CASE', 39, 32, 1),
  ('CASE', 39, 16, 0),
  ('CASE', 39, 25, 1),
  ('CASE', 40, 11, 1),
  ('CASE', 40, 10, 1),
  ('CASE', 40, 29, 1),
  ('CASE', 40, 24, 1),
  ('CASE', 40, 14, 1),
  ('CASE', 40, 23, 1),
  ('CASE', 40, 33, 1),
  ('CASE', 40, 2, 1),
  ('CASE', 40, 40, 0),
  ('CASE', 40, 3, 1),
  ('CASE', 40, 13, 1),
  ('CASE', 40, 37, 1),
  ('CASE', 40, 4, 1),
  ('CASE', 40, 21, 1),
  ('CASE', 40, 30, 1),
  ('CASE', 40, 38, 1),
  ('CASE', 40, 35, 1),
  ('CASE', 40, 9, 0),
  ('CASE', 40, 17, 1),
  ('CASE', 40, 32, 1),
  ('CASE', 41, 6, 1),
  ('CASE', 41, 18, 1),
  ('CASE', 41, 32, 1),
  ('CASE', 41, 35, 1),
  ('CASE', 41, 8, 1),
  ('CASE', 41, 13, 1),
  ('CASE', 41, 30, 1),
  ('CASE', 41, 39, 1),
  ('CASE', 41, 14, 0),
  ('CASE', 41, 31, 1),
  ('CASE', 41, 19, 1),
  ('CASE', 41, 7, 1),
  ('CASE', 42, 31, 1),
  ('CASE', 42, 36, 1),
  ('CASE', 42, 37, 1),
  ('CASE', 42, 9, 1),
  ('CASE', 42, 17, 1),
  ('CASE', 42, 20, 1),
  ('CASE', 42, 30, 1),
  ('CASE', 42, 18, 1),
  ('CASE', 42, 10, 0),
  ('CASE', 42, 6, 1),
  ('CASE', 42, 14, 1),
  ('CASE', 42, 41, 1),
  ('CASE', 42, 24, 1),
  ('CASE', 43, 41, 1),
  ('CASE', 43, 3, 1),
  ('CASE', 43, 22, 1),
  ('CASE', 43, 18, 1),
  ('CASE', 43, 2, 1),
  ('CASE', 43, 35, 1),
  ('CASE', 43, 26, 1),
  ('CASE', 43, 19, 1),
  ('CASE', 43, 20, 0),
  ('CASE', 43, 7, 1),
  ('CASE', 43, 33, 1),
  ('CASE', 43, 34, 1),
  ('CASE', 43, 16, 1),
  ('CASE', 43, 30, 1),
  ('CASE', 44, 30, 1),
  ('CASE', 44, 29, 1),
  ('CASE', 44, 35, 1),
  ('CASE', 44, 36, 1),
  ('CASE', 44, 11, 1),
  ('CASE', 44, 4, 1),
  ('CASE', 44, 24, 1),
  ('CASE', 44, 28, 1),
  ('CASE', 44, 20, 0),
  ('CASE', 44, 3, 1),
  ('CASE', 44, 19, 1),
  ('CASE', 44, 21, 1),
  ('CASE', 44, 38, 1),
  ('CASE', 44, 15, 1),
  ('CASE', 44, 9, 1),
  ('CASE', 45, 17, 1),
  ('CASE', 45, 9, 1),
  ('CASE', 45, 36, 1),
  ('CASE', 45, 25, 1),
  ('CASE', 45, 31, 1),
  ('CASE', 45, 11, 1),
  ('CASE', 45, 20, 1),
  ('CASE', 45, 37, 1),
  ('CASE', 45, 12, 0),
  ('CASE', 45, 3, 1),
  ('CASE', 45, 5, 1),
  ('CASE', 45, 15, 1),
  ('CASE', 45, 29, 1),
  ('CASE', 45, 28, 1),
  ('CASE', 45, 14, 1),
  ('CASE', 45, 38, 1),
  ('CASE', 46, 38, 1),
  ('CASE', 46, 10, 1),
  ('CASE', 46, 5, 1),
  ('CASE', 46, 9, 1),
  ('CASE', 46, 28, 1),
  ('CASE', 46, 29, 1),
  ('CASE', 46, 18, 1),
  ('CASE', 46, 14, 1),
  ('CASE', 46, 36, 0),
  ('CASE', 46, 41, 1),
  ('CASE', 46, 12, 1),
  ('CASE', 46, 6, 1),
  ('CASE', 46, 30, 1),
  ('CASE', 46, 11, 1),
  ('CASE', 46, 23, 1),
  ('CASE', 46, 8, 1),
  ('CASE', 46, 13, 1),
  ('CASE', 47, 26, 1),
  ('CASE', 47, 3, 1),
  ('CASE', 47, 37, 1),
  ('CASE', 47, 32, 1),
  ('CASE', 47, 6, 1),
  ('CASE', 47, 10, 1),
  ('CASE', 47, 28, 1),
  ('CASE', 47, 12, 1),
  ('CASE', 47, 30, 0),
  ('CASE', 47, 31, 1),
  ('CASE', 47, 9, 1),
  ('CASE', 47, 22, 1),
  ('CASE', 47, 4, 1),
  ('CASE', 47, 23, 1),
  ('CASE', 47, 18, 1),
  ('CASE', 47, 14, 1),
  ('CASE', 47, 16, 1),
  ('CASE', 47, 38, 0),
  ('CASE', 48, 4, 1),
  ('CASE', 48, 7, 1),
  ('CASE', 48, 12, 1),
  ('CASE', 48, 36, 1),
  ('CASE', 48, 24, 1),
  ('CASE', 48, 17, 1),
  ('CASE', 48, 11, 1),
  ('CASE', 48, 38, 1),
  ('CASE', 48, 32, 0),
  ('CASE', 48, 3, 1),
  ('CASE', 48, 2, 1),
  ('CASE', 48, 28, 1),
  ('CASE', 48, 25, 1),
  ('CASE', 48, 6, 1),
  ('CASE', 48, 5, 1),
  ('CASE', 48, 15, 1),
  ('CASE', 48, 16, 1),
  ('CASE', 48, 20, 0),
  ('CASE', 48, 33, 1),
  ('CASE', 49, 16, 1),
  ('CASE', 49, 8, 1),
  ('CASE', 49, 28, 1),
  ('CASE', 49, 25, 1),
  ('CASE', 49, 18, 1),
  ('CASE', 49, 32, 1),
  ('CASE', 49, 5, 1),
  ('CASE', 49, 4, 1),
  ('CASE', 49, 24, 0),
  ('CASE', 49, 17, 1),
  ('CASE', 49, 13, 1),
  ('CASE', 49, 7, 1),
  ('CASE', 49, 35, 1),
  ('CASE', 49, 29, 1),
  ('CASE', 49, 22, 1),
  ('CASE', 49, 9, 1),
  ('CASE', 49, 19, 1),
  ('CASE', 49, 40, 0),
  ('CASE', 49, 30, 1),
  ('CASE', 49, 26, 1),
  ('CASE', 50, 29, 1),
  ('CASE', 50, 20, 1),
  ('CASE', 50, 38, 1),
  ('CASE', 50, 7, 1),
  ('CASE', 50, 21, 1),
  ('CASE', 50, 6, 1),
  ('CASE', 50, 32, 1),
  ('CASE', 50, 24, 1),
  ('CASE', 50, 22, 0),
  ('CASE', 50, 23, 1),
  ('CASE', 50, 28, 1),
  ('CASE', 50, 27, 1),
  ('CASE', 51, 40, 1),
  ('CASE', 51, 4, 1),
  ('CASE', 51, 26, 1),
  ('CASE', 51, 38, 1),
  ('CASE', 51, 10, 1),
  ('CASE', 51, 28, 1),
  ('CASE', 51, 19, 1),
  ('CASE', 51, 15, 1),
  ('CASE', 51, 34, 0),
  ('CASE', 51, 21, 1),
  ('CASE', 51, 35, 1),
  ('CASE', 51, 18, 1),
  ('CASE', 51, 3, 1),
  ('CASE', 52, 33, 1),
  ('CASE', 52, 12, 1),
  ('CASE', 52, 13, 1),
  ('CASE', 52, 22, 1),
  ('CASE', 52, 3, 1),
  ('CASE', 52, 4, 1),
  ('CASE', 52, 37, 1),
  ('CASE', 52, 15, 1),
  ('CASE', 52, 16, 0),
  ('CASE', 52, 2, 1),
  ('CASE', 52, 19, 1),
  ('CASE', 52, 30, 1),
  ('CASE', 52, 27, 1),
  ('CASE', 52, 35, 1),
  ('CASE', 53, 28, 1),
  ('CASE', 53, 27, 1),
  ('CASE', 53, 41, 1),
  ('CASE', 53, 29, 1),
  ('CASE', 53, 20, 1),
  ('CASE', 53, 22, 1),
  ('CASE', 53, 40, 1),
  ('CASE', 53, 6, 1),
  ('CASE', 53, 7, 0),
  ('CASE', 53, 32, 1),
  ('CASE', 53, 25, 1),
  ('CASE', 53, 16, 1),
  ('CASE', 53, 2, 1),
  ('CASE', 53, 37, 1),
  ('CASE', 53, 9, 1),
  ('CASE', 54, 5, 1),
  ('CASE', 54, 39, 1),
  ('CASE', 54, 29, 1),
  ('CASE', 54, 36, 1),
  ('CASE', 54, 23, 1),
  ('CASE', 54, 9, 1),
  ('CASE', 54, 35, 1),
  ('CASE', 54, 30, 1),
  ('CASE', 54, 18, 0),
  ('CASE', 54, 31, 1),
  ('CASE', 54, 40, 1),
  ('CASE', 54, 8, 1),
  ('CASE', 54, 28, 1),
  ('CASE', 54, 24, 1),
  ('CASE', 54, 32, 1),
  ('CASE', 54, 6, 1),
  ('CASE', 55, 16, 1),
  ('CASE', 55, 39, 1),
  ('CASE', 55, 3, 1),
  ('CASE', 55, 32, 1),
  ('CASE', 55, 17, 1),
  ('CASE', 55, 10, 1),
  ('CASE', 55, 28, 1),
  ('CASE', 55, 40, 1),
  ('CASE', 55, 24, 0),
  ('CASE', 55, 19, 1),
  ('CASE', 55, 33, 1),
  ('CASE', 55, 35, 1),
  ('CASE', 55, 2, 1),
  ('CASE', 55, 18, 1),
  ('CASE', 55, 5, 1),
  ('CASE', 55, 8, 1),
  ('CASE', 55, 31, 1),
  ('CASE', 56, 13, 1),
  ('CASE', 56, 17, 1),
  ('CASE', 56, 6, 1),
  ('CASE', 56, 19, 1),
  ('CASE', 56, 21, 1),
  ('CASE', 56, 30, 1),
  ('CASE', 56, 5, 1),
  ('CASE', 56, 37, 1),
  ('CASE', 56, 32, 0),
  ('CASE', 56, 40, 1),
  ('CASE', 56, 22, 1),
  ('CASE', 56, 38, 1),
  ('CASE', 56, 34, 1),
  ('CASE', 56, 31, 1),
  ('CASE', 56, 4, 1),
  ('CASE', 56, 41, 1),
  ('CASE', 56, 10, 1),
  ('CASE', 56, 7, 0),
  ('CASE', 57, 15, 1),
  ('CASE', 57, 2, 1),
  ('CASE', 57, 11, 1),
  ('CASE', 57, 5, 1),
  ('CASE', 57, 22, 1),
  ('CASE', 57, 3, 1),
  ('CASE', 57, 40, 1),
  ('CASE', 57, 9, 1),
  ('CASE', 57, 4, 0),
  ('CASE', 57, 19, 1),
  ('CASE', 57, 31, 1),
  ('CASE', 57, 34, 1),
  ('CASE', 57, 28, 1),
  ('CASE', 57, 20, 1),
  ('CASE', 57, 41, 1),
  ('CASE', 57, 21, 1),
  ('CASE', 57, 18, 1),
  ('CASE', 57, 29, 0),
  ('CASE', 57, 33, 1),
  ('CASE', 58, 14, 1),
  ('CASE', 58, 6, 1),
  ('CASE', 58, 33, 1),
  ('CASE', 58, 29, 1),
  ('CASE', 58, 7, 1),
  ('CASE', 58, 17, 1),
  ('CASE', 58, 19, 1),
  ('CASE', 58, 40, 1),
  ('CASE', 58, 28, 0),
  ('CASE', 58, 38, 1),
  ('CASE', 58, 13, 1),
  ('CASE', 58, 32, 1),
  ('CASE', 58, 23, 1),
  ('CASE', 58, 15, 1),
  ('CASE', 58, 21, 1),
  ('CASE', 58, 27, 1),
  ('CASE', 58, 11, 1),
  ('CASE', 58, 41, 0),
  ('CASE', 58, 24, 1),
  ('CASE', 58, 34, 1),
  ('CASE', 59, 5, 1),
  ('CASE', 59, 11, 1),
  ('CASE', 59, 20, 1),
  ('CASE', 59, 40, 1),
  ('CASE', 59, 27, 1),
  ('CASE', 59, 34, 1),
  ('CASE', 59, 9, 1),
  ('CASE', 59, 37, 1),
  ('CASE', 59, 10, 0),
  ('CASE', 59, 21, 1),
  ('CASE', 59, 18, 1),
  ('CASE', 59, 8, 1),
  ('CASE', 60, 24, 1),
  ('CASE', 60, 13, 1),
  ('CASE', 60, 15, 1),
  ('CASE', 60, 11, 1),
  ('CASE', 60, 12, 1),
  ('CASE', 60, 39, 1),
  ('CASE', 60, 37, 1),
  ('CASE', 60, 8, 1),
  ('CASE', 60, 18, 0),
  ('CASE', 60, 23, 1),
  ('CASE', 60, 20, 1),
  ('CASE', 60, 33, 1),
  ('CASE', 60, 22, 1),
  ('CASE', 61, 37, 1),
  ('CASE', 61, 25, 1),
  ('CASE', 61, 27, 1),
  ('CASE', 61, 41, 1),
  ('CASE', 61, 8, 1),
  ('CASE', 61, 13, 1),
  ('CASE', 61, 2, 1),
  ('CASE', 61, 38, 1),
  ('CASE', 61, 22, 0),
  ('CASE', 61, 7, 1),
  ('CASE', 61, 16, 1),
  ('CASE', 61, 12, 1),
  ('CASE', 61, 10, 1),
  ('CASE', 61, 29, 1),
  ('CASE', 62, 4, 1),
  ('CASE', 62, 33, 1),
  ('CASE', 62, 10, 1),
  ('CASE', 62, 5, 1),
  ('CASE', 62, 11, 1),
  ('CASE', 62, 25, 1),
  ('CASE', 62, 6, 1),
  ('CASE', 62, 13, 1),
  ('CASE', 62, 17, 0),
  ('CASE', 62, 26, 1),
  ('CASE', 62, 8, 1),
  ('CASE', 62, 39, 1),
  ('CASE', 62, 24, 1),
  ('CASE', 62, 18, 1),
  ('CASE', 62, 22, 1);

-- 시연 재판 40건 (23~62) - 관계 · 변론(근거 조문 포함) · 판결문(근거 법령 포함) · 항소
UPDATE statement SET open_to_jury = 1 WHERE case_id BETWEEN 23 AND 62;
UPDATE trial_case SET relation = '대학 친구' WHERE case_id = 23;
UPDATE trial_case SET relation = '같은 동네 친구' WHERE case_id = 24;
UPDATE trial_case SET relation = '고등학교 친구' WHERE case_id = 25;
UPDATE trial_case SET relation = '중고거래 상대' WHERE case_id = 26;
UPDATE trial_case SET relation = '대학 동기' WHERE case_id = 27;
INSERT INTO appeal (case_id, appellant_id, reason, created_at) VALUES (27, 25, '반환 의무는 인정하지만 결혼 비용 정산 직후라 2주 안에 45만 원을 한 번에 마련하기 어렵습니다. 세 번에 나눠 돌려줄 수 있게 해 주세요.', DATE_ADD(DATE_ADD(@lw, INTERVAL -17580 MINUTE), INTERVAL 180 MINUTE));
UPDATE trial_case SET sentenced_at = DATE_ADD(DATE_ADD(@lw, INTERVAL -17580 MINUTE), INTERVAL 1560 MINUTE) WHERE case_id = 27;
UPDATE trial_case SET relation = '대학 동아리 친구' WHERE case_id = 28;
UPDATE trial_case SET relation = '같은 아파트 이웃' WHERE case_id = 29;
UPDATE trial_case SET relation = '대학 동기' WHERE case_id = 30;
UPDATE trial_case SET relation = '덕질 친구' WHERE case_id = 31;
UPDATE trial_case SET relation = '가게 사장과 손님' WHERE case_id = 32;
UPDATE trial_case SET relation = '중학교 친구' WHERE case_id = 33;
UPDATE trial_case SET relation = '옆자리 동료' WHERE case_id = 34;
UPDATE trial_case SET relation = '취업 스터디 친구' WHERE case_id = 35;
UPDATE trial_case SET relation = '아파트 위아래층 이웃' WHERE case_id = 36;
UPDATE trial_case SET relation = '부모와 자녀' WHERE case_id = 37;
UPDATE trial_case SET relation = '대학 동기 여행 모임' WHERE case_id = 38;
UPDATE trial_case SET relation = '연인' WHERE case_id = 39;
UPDATE trial_case SET relation = '고등학교 친구' WHERE case_id = 40;
UPDATE trial_case SET relation = '대학 친구 모임' WHERE case_id = 41;
UPDATE trial_case SET relation = '룸메이트' WHERE case_id = 42;
UPDATE trial_case SET relation = '회사 동기' WHERE case_id = 43;
UPDATE trial_case SET relation = '남매' WHERE case_id = 44;
UPDATE trial_case SET relation = '같은 사무실 동료' WHERE case_id = 45;
UPDATE trial_case SET relation = '전 직장 동료' WHERE case_id = 46;
UPDATE trial_case SET relation = '연인' WHERE case_id = 47;
UPDATE trial_case SET relation = '대학 친구' WHERE case_id = 48;
UPDATE trial_case SET relation = '고등학교 친구' WHERE case_id = 49;
UPDATE trial_case SET relation = '형제' WHERE case_id = 50;
UPDATE trial_case SET relation = '직장 동기이자 친구' WHERE case_id = 51;
UPDATE trial_case SET relation = '같은 팀 동료' WHERE case_id = 52;
UPDATE trial_case SET relation = '자매' WHERE case_id = 53;
UPDATE trial_case SET relation = '대학 친구 모임' WHERE case_id = 54;
UPDATE trial_case SET relation = '옆집 이웃' WHERE case_id = 55;
UPDATE trial_case SET relation = '고등학교 친구' WHERE case_id = 56;
UPDATE trial_case SET relation = '옆집 이웃' WHERE case_id = 57;
UPDATE trial_case SET relation = '전 직장 동료' WHERE case_id = 58;
UPDATE trial_case SET relation = '연인' WHERE case_id = 59;
UPDATE trial_case SET relation = '같은 헬스장 회원' WHERE case_id = 60;
UPDATE trial_case SET relation = '회사 동기 모임' WHERE case_id = 61;
UPDATE trial_case SET relation = '복도식 아파트 옆집 이웃' WHERE case_id = 62;
INSERT INTO argument (case_id, side, round, content, summary, grounds, instruction, created_at) VALUES
  (23, 'P', 1, '원고 측 변호인입니다. 원고는 발매일 새벽 5시부터 4시간 동안 추운 매장 앞에 서 있었습니다. 피고가 그날 출근해야 한다며 부탁했기 때문입니다.
그 4시간이 없었다면 피고는 운동화를 손에 넣지 못했고, 198만 원의 수익도 없었습니다. 이 수익의 출발점은 원고의 새벽입니다.
원고가 바라는 것은 전부가 아니라 30%입니다. 원고의 시간이 만든 가치를 조금이라도 인정해 달라는 것입니다.', '원고 측 변호인입니다.
그 4시간이 없었다면 피고는 운동화를 손에 넣지 못했고, 198만 원의 수익도 없었습니다.
원고가 바라는 것은 전부가 아니라 30%입니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -26160 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 0 MINUTE)),
  (23, 'D', 1, '피고 측 변호인입니다. 피고는 줄을 서 달라고 부탁하면서 운동화 값 22만 원을 미리 보냈고, "밥 살게"라고 약속한 대로 그날 4만 원어치 저녁을 샀습니다.
부탁할 때 되팔 계획도, 수익을 나누자는 이야기도 없었습니다. 피고는 처음에는 직접 신으려 했고, 2주 뒤 시세를 보고 나서야 팔기로 마음을 바꿨습니다.
민법 제686조는 일을 맡아 처리해 준 사람이 특별한 약정이 없으면 보수를 청구하지 못한다고 정합니다. 두 사람 사이의 약속은 저녁 한 끼였습니다.', '피고 측 변호인입니다.
부탁할 때 되팔 계획도, 수익을 나누자는 이야기도 없었습니다.
민법 제686조는 일을 맡아 처리해 준 사람이 특별한 약정이 없으면 보수를 청구하지 못한다고 정합니다.', '[{"type":"LAW","ref":"민법 제686조","title":"수임인의 보수청구권","plain":"일을 맡아 처리해 준 사람은 따로 약속이 없으면 보수를 달라고 할 수 없습니다.","text":"제686조(수임인의 보수청구권) ①수임인은 특별한 약정이 없으면 위임인에 대하여 보수를 청구하지 못한다. ②수임인이 보수를 받을 경우에는 위임사무를 완료한 후가 아니면 이를 청구하지 못한다. 그러나 기간으로 보수를 정한 때에는 그 기간이 경과한 후에 이를 청구할 수 있다. ③수임인이 위임사무를 처리하는 중에 수임인의 책임없는 사유로 인하여 위임이 종료된 때에는 수임인은 이미 처리한 사무의 비율에 따른 보수를 청구할 수 있다.","url":"https://www.law.go.kr/법령/민법/제686조"}]', NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -26160 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 6 MINUTE)),
  (23, 'P', 2, '피고 측은 약속이 저녁 한 끼였다고 합니다. 그러나 그 약속은 "신으려고 산 운동화"를 전제로 한 것이었습니다.
원고가 새벽 4시간을 내어 준 것은 친구가 갖고 싶어 하는 신발을 신게 해 주고 싶어서였지, 220만 원짜리 거래의 재료가 되려던 것이 아닙니다. 전제가 바뀌었다면 대가도 다시 이야기해야 합니다.
피고가 팔기로 마음을 바꾼 순간, 원고의 4시간은 우정의 부탁이 아니라 사업의 노동이 되었습니다.', '피고 측은 약속이 저녁 한 끼였다고 합니다.
원고가 새벽 4시간을 내어 준 것은 친구가 갖고 싶어 하는 신발을 신게 해 주고 싶어서였지, 220만 원짜리 거래의 재료가 되려던 것이 아닙니다.
피고가 팔기로 마음을 바꾼 순간, 원고의 4시간은 우정의 부탁이 아니라 사업의 노동이 되었습니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -26160 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 24 MINUTE)),
  (23, 'D', 2, '원고 측은 전제가 바뀌었다고 합니다. 그러나 피고가 운동화를 신든 팔든, 원고가 한 일은 똑같이 4시간 줄을 선 것이었습니다.
운동화 값은 피고가 냈고, 팔지 않았다면 가격이 떨어질 위험도 피고가 졌을 것입니다. 시세가 올라 생긴 이익도 그 위험을 진 사람의 몫입니다.
피고는 원고의 수고를 가볍게 여기지 않습니다. 다만 그 수고의 값을 나중에 생긴 시세에 따라 매기는 것은 처음 약속과 다릅니다.', '원고 측은 전제가 바뀌었다고 합니다.
운동화 값은 피고가 냈고, 팔지 않았다면 가격이 떨어질 위험도 피고가 졌을 것입니다.
피고는 원고의 수고를 가볍게 여기지 않습니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -26160 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 30 MINUTE)),
  (23, 'P', 3, '최종변론입니다. 원고가 바라는 것은 법이 정한 보수가 아니라, 친구 사이의 염치입니다.
198만 원이라는 큰 이익이 생겼을 때, 그 이익의 출발점에 있던 친구에게 한마디 고마움을 전하는 것은 어렵지 않았을 것입니다. 피고는 팔았다는 사실조차 원고에게 먼저 말하지 않았습니다.
원고는 30%라는 숫자보다, 그 수고가 이 거래의 일부였다는 것을 인정받고 싶습니다.', '최종변론입니다.
198만 원이라는 큰 이익이 생겼을 때, 그 이익의 출발점에 있던 친구에게 한마디 고마움을 전하는 것은 어렵지 않았을 것입니다.
원고는 30%라는 숫자보다, 그 수고가 이 거래의 일부였다는 것을 인정받고 싶습니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -26160 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 48 MINUTE)),
  (23, 'D', 3, '피고 측 최종변론입니다. 피고는 원고에게 판 사실을 먼저 말하지 않은 것이 서운함의 시작이었다는 것을 이제 압니다.
그러나 수익을 나누자는 약속은 처음부터 없었고, 피고가 진 가격 위험과 원고의 4시간을 같은 저울에 올리기는 어렵습니다.
피고는 원고의 새벽에 다시 한 번 고마움을 전하고 싶습니다. 다만 그것은 30%의 청구가 아니라 친구로서의 마음으로 하고 싶습니다.', '피고 측 최종변론입니다.
그러나 수익을 나누자는 약속은 처음부터 없었고, 피고가 진 가격 위험과 원고의 4시간을 같은 저울에 올리기는 어렵습니다.
피고는 원고의 새벽에 다시 한 번 고마움을 전하고 싶습니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -26160 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 54 MINUTE)),
  (24, 'P', 1, '원고 측 변호인입니다. 원고는 다리가 흔들리는 낡은 의자인 줄만 알고 버렸습니다. 그 의자가 30만 원에 팔릴 물건이라는 것은 꿈에도 몰랐습니다.
피고는 이사를 도우러 온 친구였고, 원고가 그 의자를 버리는 것을 바로 옆에서 보았습니다. 원고가 모르고 버리는 것을 친구가 주워 팔았다는 사실이 원고에게는 가장 아픕니다.
원고가 바라는 것은 전부가 아니라 절반입니다. 원래 원고의 물건이었다는 사실을 조금은 인정해 달라는 것입니다.', '원고 측 변호인입니다.
피고는 이사를 도우러 온 친구였고, 원고가 그 의자를 버리는 것을 바로 옆에서 보았습니다.
원고가 바라는 것은 전부가 아니라 절반입니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -23220 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 0 MINUTE)),
  (24, 'D', 1, '피고 측 변호인입니다. 피고는 의자를 가져가기 전에 원고에게 "이거 버려?"라고 직접 물었고, 원고는 "응"이라고 답했습니다. 원고는 3천 원짜리 폐기물 스티커까지 붙였습니다.
민법 제252조는 주인 없는 동산을 소유의 의사로 점유한 사람이 그 소유권을 취득한다고 정합니다. 원고가 버린 순간 의자는 주인 없는 물건이 되었고, 가져간 피고의 것이 되었습니다.
게다가 피고도 가져갈 때는 의자의 가치를 몰랐습니다. 다리를 고치려고 검색하다가 알게 되었고, 부품값 4만 원과 주말 하루를 들여 고쳤습니다.', '피고 측 변호인입니다.
민법 제252조는 주인 없는 동산을 소유의 의사로 점유한 사람이 그 소유권을 취득한다고 정합니다.
게다가 피고도 가져갈 때는 의자의 가치를 몰랐습니다.', '[{"type":"LAW","ref":"민법 제252조","title":"무주물의 귀속","plain":"주인 없는 물건을 자기 것으로 삼으려고 가져간 사람이 그 물건의 주인이 됩니다.","text":"제252조(무주물의 귀속) ①무주의 동산을 소유의 의사로 점유한 자는 그 소유권을 취득한다. ②무주의 부동산은 국유로 한다. ③야생하는 동물은 무주물로 하고 사양하는 야생동물도 다시 야생상태로 돌아가면 무주물로 한다.","url":"https://www.law.go.kr/법령/민법/제252조"}]', NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -23220 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 6 MINUTE)),
  (24, 'P', 2, '피고 측은 가져갈 때 가치를 몰랐다고 합니다. 그러나 피고는 판매 글을 올리기 전, 그 의자가 비싼 제품이라는 것을 알게 된 순간이 있었습니다.
그 순간 피고는 원고에게 "너 그 의자 엄청 비싼 거래"라고 한 줄 알려 줄 수 있었습니다. 원고가 그래도 괜찮다고 했다면 이 재판은 없었을 것입니다.
원고는 법적으로 의자가 누구 것인지 다투려는 것이 아닙니다. 친구라면 알게 된 순간 알려 줬어야 한다는 것입니다.', '피고 측은 가져갈 때 가치를 몰랐다고 합니다.
그 순간 피고는 원고에게 "너 그 의자 엄청 비싼 거래"라고 한 줄 알려 줄 수 있었습니다.
원고는 법적으로 의자가 누구 것인지 다투려는 것이 아닙니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -23220 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 24 MINUTE)),
  (24, 'D', 2, '원고 측 말대로 피고가 알려 줄 수도 있었습니다. 그러나 피고가 알려 줬다면 원고는 무엇을 했을까요. 이미 버린 의자를 다시 돌려 달라고 했을 것입니다.
피고는 버려진 의자를 가져와 직접 고쳤습니다. 30만 원은 원래 의자 값이 아니라, 고쳐서 팔 수 있는 상태로 만든 의자의 값입니다. 흔들리는 그대로였다면 그 값에 팔리지 않았을 것입니다.
버린 물건이 나중에 비싸게 팔렸다고 원래 주인이 몫을 달라고 할 수 있다면, 버린다는 말의 의미가 사라집니다.', '원고 측 말대로 피고가 알려 줄 수도 있었습니다.
피고는 버려진 의자를 가져와 직접 고쳤습니다.
버린 물건이 나중에 비싸게 팔렸다고 원래 주인이 몫을 달라고 할 수 있다면, 버린다는 말의 의미가 사라집니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -23220 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 30 MINUTE)),
  (24, 'P', 3, '최종변론입니다. 원고는 버린 물건을 되찾으려는 것이 아닙니다. 원고가 묻고 싶은 것은 친구가 원고의 실수를 보고도 말하지 않은 것이 괜찮은가 하는 것입니다.
피고가 수리비와 수고를 들인 것은 인정합니다. 그래서 원고는 전부가 아니라 절반을 청구했고, 그 절반에서 수리비를 빼는 것에도 반대하지 않습니다.
친구의 손해를 알면서 혼자 이익을 보는 것은, 법으로는 괜찮아도 우정으로는 아쉬운 일입니다.', '최종변론입니다.
피고가 수리비와 수고를 들인 것은 인정합니다.
친구의 손해를 알면서 혼자 이익을 보는 것은, 법으로는 괜찮아도 우정으로는 아쉬운 일입니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -23220 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 48 MINUTE)),
  (24, 'D', 3, '피고 측 최종변론입니다. 피고는 판매하기 전에 원고에게 한마디 하지 않은 것이 원고를 서운하게 했다는 것을 압니다.
그러나 원고는 직접 버린다고 말했고, 스티커까지 붙였습니다. 그 의자를 살려 낸 것은 피고의 손과 시간이었습니다.
피고는 원고의 서운함은 마음으로 갚고 싶습니다. 다만 버린 물건의 수익을 나누는 선례는 남기지 않기를 바랍니다.', '피고 측 최종변론입니다.
그러나 원고는 직접 버린다고 말했고, 스티커까지 붙였습니다.
피고는 원고의 서운함은 마음으로 갚고 싶습니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -23220 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 54 MINUTE)),
  (25, 'P', 1, '원고 측 변호인입니다. 원고는 친구 다섯 명만 보는 공유 앨범에 그 사진을 올렸습니다. 친구들끼리 웃자고 올린 사진이었습니다.
그런데 그 사진이 하객 200명 앞에서 10초 동안 화면 가득 나왔습니다. 그 자리에는 원고의 직장 동료 두 명도 있었습니다.
원고는 그날 웃는 얼굴로 앉아 있었지만, 그것은 친구의 결혼식을 망치지 않으려는 노력이었습니다.', '원고 측 변호인입니다.
그런데 그 사진이 하객 200명 앞에서 10초 동안 화면 가득 나왔습니다.
원고는 그날 웃는 얼굴로 앉아 있었지만, 그것은 친구의 결혼식을 망치지 않으려는 노력이었습니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -21900 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 0 MINUTE)),
  (25, 'D', 1, '피고 측 변호인입니다. 피고는 결혼식이라는 가장 기쁜 날, 오랜 친구들과의 추억을 하객들과 나누고 싶었습니다. 원고의 사진만 넣은 것도 아니고, 다른 친구 두 명의 옛날 사진도 함께 넣었습니다.
사진이 나왔을 때 하객 대부분이 웃었고, 원고도 웃는 것처럼 보였습니다. 피고에게는 원고를 놀리거나 망신 주려는 의도가 전혀 없었습니다.
피고는 영상 원본에서 그 사진을 빼는 것에는 동의합니다. 다만 축하하려던 마음에 공개 사과까지 요구하는 것은 지나치다고 생각합니다.', '피고 측 변호인입니다.
사진이 나왔을 때 하객 대부분이 웃었고, 원고도 웃는 것처럼 보였습니다.
피고는 영상 원본에서 그 사진을 빼는 것에는 동의합니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -21900 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 6 MINUTE)),
  (25, 'P', 2, '피고 측은 원고도 웃는 것처럼 보였다고 합니다. 그러나 200명 앞에서, 그것도 친구의 결혼식에서 화를 낼 수 있는 사람은 없습니다. 그 웃음은 동의가 아니라 예의였습니다.
친구 다섯 명의 공유 앨범은 친구 다섯 명이 보라고 만든 곳입니다. 그 사진을 200명 앞에 꺼내려면, 적어도 사진 속 사람에게 먼저 물었어야 합니다.
민법 제751조는 타인의 명예를 해하거나 정신상 고통을 가한 경우에도 배상 책임을 정합니다. 원고가 바라는 것은 배상이 아니라 사과입니다.', '피고 측은 원고도 웃는 것처럼 보였다고 합니다.
친구 다섯 명의 공유 앨범은 친구 다섯 명이 보라고 만든 곳입니다.
민법 제751조는 타인의 명예를 해하거나 정신상 고통을 가한 경우에도 배상 책임을 정합니다.', '[{"type":"LAW","ref":"민법 제751조","title":"재산 이외의 손해의 배상","plain":"몸이나 명예에 대한 피해, 마음고생 같은 정신적 손해도 배상 대상이 될 수 있습니다.","text":"제751조(재산 이외의 손해의 배상) ①타인의 신체, 자유 또는 명예를 해하거나 기타 정신상고통을 가한 자는 재산 이외의 손해에 대하여도 배상할 책임이 있다. ②법원은 전항의 손해배상을 정기금채무로 지급할 것을 명할 수 있고 그 이행을 확보하기 위하여 상당한 담보의 제공을 명할 수 있다.","url":"https://www.law.go.kr/법령/민법/제751조"}]', NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -21900 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 24 MINUTE)),
  (25, 'D', 2, '원고 측은 공유 앨범이 친구들끼리만 보는 곳이라고 합니다. 피고는 그 점을 인정합니다. 미리 묻지 않은 것은 피고의 잘못입니다.
그러나 피고가 고른 사진은 친구들 사이에서 오랫동안 함께 웃던 추억이었고, 피고는 그 사진이 원고에게 상처가 될 줄 몰랐습니다. 다른 친구 두 명은 자신의 사진을 보고 즐거워했습니다.
피고는 원고에게 개인적으로 사과할 준비가 되어 있습니다. 다만 단톡방 공개 사과는 결혼식의 추억 전체를 잘못으로 만드는 일이라 망설여집니다.', '원고 측은 공유 앨범이 친구들끼리만 보는 곳이라고 합니다.
그러나 피고가 고른 사진은 친구들 사이에서 오랫동안 함께 웃던 추억이었고, 피고는 그 사진이 원고에게 상처가 될 줄 몰랐습니다.
피고는 원고에게 개인적으로 사과할 준비가 되어 있습니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -21900 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 30 MINUTE)),
  (25, 'P', 3, '최종변론입니다. 피고 측도 미리 묻지 않은 것이 잘못이라고 인정했습니다. 원고가 바라는 공개 사과는 그 인정을 친구들 앞에서 해 달라는 것입니다.
사진은 친구 단톡방의 공유 앨범에서 나왔습니다. 그러니 사과도 같은 단톡방에서 하는 것이 맞습니다. 그래야 다음에 누군가 그 앨범의 사진을 쓸 때 한 번 더 묻게 됩니다.
원고는 결혼식의 추억을 깎아내리려는 것이 아닙니다. 그 추억 속에서 원고가 웃음거리로만 남지 않기를 바랍니다.', '최종변론입니다.
사진은 친구 단톡방의 공유 앨범에서 나왔습니다.
원고는 결혼식의 추억을 깎아내리려는 것이 아닙니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -21900 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 48 MINUTE)),
  (25, 'D', 3, '피고 측 최종변론입니다. 피고는 원고의 말을 듣고, 그날 원고가 웃으며 앉아 있던 시간이 얼마나 길었을지 생각했습니다.
피고는 영상 원본에서 사진을 빼고, 원고에게 진심으로 사과하겠습니다. 단톡방에서 사과하는 것도 원고가 원한다면 하겠습니다.
다만 배심원 여러분께서 피고의 마음이 축하였다는 것만은 기억해 주시길 바랍니다.', '피고 측 최종변론입니다.
피고는 영상 원본에서 사진을 빼고, 원고에게 진심으로 사과하겠습니다.
다만 배심원 여러분께서 피고의 마음이 축하였다는 것만은 기억해 주시길 바랍니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -21900 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 54 MINUTE)),
  (26, 'P', 1, '원고 측 변호인입니다. 원고는 조건을 숨긴 적이 없습니다. 게시글 첫 줄에 "네고 사절"을 적었고, 그 이유까지 밝혔습니다.
중고거래의 비매너 평가는 약속을 어기거나 거래 중에 무례하게 군 사람에게 남기는 기록입니다. 원고는 약속한 가격에, 약속한 시간에, 약속한 물건을 넘겼습니다.
원고가 바라는 것은 거절이 비매너가 아니라는 확인입니다. 미리 적어둔 조건을 지킨 사람이 평판으로 불이익을 받아서는 안 됩니다.', '원고 측 변호인입니다.
중고거래의 비매너 평가는 약속을 어기거나 거래 중에 무례하게 군 사람에게 남기는 기록입니다.
원고가 바라는 것은 거절이 비매너가 아니라는 확인입니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -18870 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 0 MINUTE)),
  (26, 'D', 1, '피고 측 변호인입니다. 피고는 가격을 물어봤을 뿐이고, 물어보는 것 자체를 막을 규칙은 어디에도 없습니다.
문제는 원고의 답변이었습니다. 원고는 "본문 안 읽으셨어요?"라고 되물었습니다. 거절은 "죄송하지만 네고는 어려워요" 한 줄이면 충분했습니다.
피고는 그 답을 듣고도 물건을 정가에 샀습니다. 거래는 지켰고, 느낀 그대로 후기를 남긴 것은 앱이 구매자에게 준 권리입니다.', '피고 측 변호인입니다.
문제는 원고의 답변이었습니다.
피고는 그 답을 듣고도 물건을 정가에 샀습니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -18870 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 6 MINUTE)),
  (26, 'P', 2, '피고 측은 "물어보는 것은 자유"라고 합니다. 맞습니다. 그래서 원고도 묻는 것 자체를 탓하지 않았습니다.
그런데 피고 측이 문제 삼은 원고의 말은 "본문 안 읽으셨어요?" 한 문장입니다. 이 말이 조금 퉁명스러웠을 수는 있지만, 욕설도 비아냥도 아닌 사실 확인입니다.
후기는 다른 사용자가 보는 공개 평가입니다. 공개 평가는 그 거래 전체를 두고 매겨야지, 마음에 들지 않은 한 문장으로 매길 것이 아닙니다.', '피고 측은 "물어보는 것은 자유"라고 합니다.
그런데 피고 측이 문제 삼은 원고의 말은 "본문 안 읽으셨어요?" 한 문장입니다.
후기는 다른 사용자가 보는 공개 평가입니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -18870 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 24 MINUTE)),
  (26, 'D', 2, '원고 측은 그 한 문장이 "사실 확인"이라고 합니다. 하지만 받는 사람에게는 "글도 안 읽느냐"는 핀잔으로 들립니다.
피고는 진술서에 무안했다고 적었습니다. 같은 거절이라도 어떤 말을 고르느냐에 따라 상대가 느끼는 것은 완전히 달라집니다. 비매너 평가는 바로 그 "느낌"을 기록하라고 만든 칸입니다.
또 거래 당일에도 원고는 인사 없이 물건만 건넸습니다. 피고의 후기는 채팅 한 줄이 아니라 거래 전체의 인상입니다.', '원고 측은 그 한 문장이 "사실 확인"이라고 합니다.
피고는 진술서에 무안했다고 적었습니다.
또 거래 당일에도 원고는 인사 없이 물건만 건넸습니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -18870 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 30 MINUTE)),
  (26, 'P', 3, '최종변론입니다. 이 사건에서 정말 따져야 할 것은 "후기가 무엇을 위한 칸인가"입니다.
원고가 받은 비매너 평가는 앞으로 원고의 모든 거래에 따라다닙니다. 형법 제307조가 사실을 적시한 경우에도 명예훼손을 처벌하는 것처럼, 평판은 가볍게 깎아도 되는 것이 아닙니다. 물론 원고는 피고를 처벌해 달라는 것이 아닙니다.
원고는 피고가 후기를 "응답이 짧았어요" 정도의 사실로 고쳐 주기를 바랍니다. 조건을 지킨 거래가 "불친절"로 남는 것은 지나칩니다.', '최종변론입니다.
원고가 받은 비매너 평가는 앞으로 원고의 모든 거래에 따라다닙니다.
원고는 피고가 후기를 "응답이 짧았어요" 정도의 사실로 고쳐 주기를 바랍니다.', '[{"type":"LAW","ref":"형법 제307조","title":"명예훼손","plain":"여러 사람이 알 수 있게 사실이나 거짓을 퍼뜨려 남의 평판을 떨어뜨리면 처벌될 수 있습니다.","text":"제307조(명예훼손) ①공연히 사실을 적시하여 사람의 명예를 훼손한 자는 2년 이하의 징역이나 금고 또는 500만원 이하의 벌금에 처한다. ②공연히 허위의 사실을 적시하여 사람의 명예를 훼손한 자는 5년 이하의 징역, 10년 이하의 자격정지 또는 1천만원 이하의 벌금에 처한다.","url":"https://www.law.go.kr/법령/형법/제307조"}]', NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -18870 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 48 MINUTE)),
  (26, 'D', 3, '피고 측 최종변론입니다. 원고 측이 형법 조문까지 꺼냈지만, 앱 안의 한 줄 후기는 처벌을 논할 일이 아닙니다.
피고는 거짓을 쓰지 않았고, 원고를 모욕하지도 않았습니다. "응답이 불친절해요"는 피고가 실제로 느낀 감정이고, 그 원인이 된 문장도 채팅에 그대로 남아 있습니다.
다만 피고도 후기가 원고에게 오래 남는다는 점은 생각해 볼 수 있습니다. 그러나 그것은 피고의 선택이어야지 판결로 강제할 일은 아니라고 봅니다.', '피고 측 최종변론입니다.
피고는 거짓을 쓰지 않았고, 원고를 모욕하지도 않았습니다.
다만 피고도 후기가 원고에게 오래 남는다는 점은 생각해 볼 수 있습니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -18870 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 54 MINUTE)),
  (27, 'P', 1, '원고 측 변호인입니다. 원고가 보내려던 축의금은 5만 원이었습니다. 다른 동기들이 5만 원씩 보냈다는 단톡방 대화가 그 의도를 보여줍니다.
민법 제741조는 법률상 원인 없이 남의 재산으로 이익을 얻은 사람은 그 이익을 돌려줘야 한다고 정합니다. 숫자 0 하나를 잘못 누른 45만 원은 축하의 뜻이 담긴 돈이 아니라 실수로 넘어간 돈입니다.
원고는 신혼여행을 방해하지 않으려고 2주를 기다렸고, 정중하게 부탁했습니다. 원고가 바라는 것은 45만 원을 돌려받는 것뿐입니다.', '원고 측 변호인입니다.
민법 제741조는 법률상 원인 없이 남의 재산으로 이익을 얻은 사람은 그 이익을 돌려줘야 한다고 정합니다.
원고는 신혼여행을 방해하지 않으려고 2주를 기다렸고, 정중하게 부탁했습니다.', '[{"type":"LAW","ref":"민법 제741조","title":"부당이득의 내용","plain":"정당한 이유 없이 남의 돈이나 물건으로 이익을 봤다면 돌려줘야 합니다.","text":"제741조(부당이득의 내용) 법률상 원인없이 타인의 재산 또는 노무로 인하여 이익을 얻고 이로 인하여 타인에게 손해를 가한 자는 그 이익을 반환하여야 한다.","url":"https://www.law.go.kr/법령/민법/제741조"}]', NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -17580 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 0 MINUTE)),
  (27, 'D', 1, '피고 측 변호인입니다. 피고는 원고가 50만 원을 보낸 것을 보고 진심으로 고마워했고, 부모님께도 자랑했습니다. 그런데 2주 뒤에 그 돈이 실수였다는 연락을 받았습니다.
피고는 이미 그 축의금으로 식대와 답례품 비용을 정산했습니다. 받은 돈을 그대로 쥐고 있는 것이 아닙니다.
결혼 축의금은 서로 주고받는 관습입니다. 피고는 다음에 원고의 결혼식에서 그만큼 갚겠다고 했습니다. 지금 당장 돌려달라는 요구는 관계를 생각하면 너무 갑작스럽습니다.', '피고 측 변호인입니다.
피고는 이미 그 축의금으로 식대와 답례품 비용을 정산했습니다.
결혼 축의금은 서로 주고받는 관습입니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -17580 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 6 MINUTE)),
  (27, 'P', 2, '피고 측은 다음 결혼식 때 갚겠다고 합니다. 그러나 원고는 결혼 계획이 없습니다. 언제일지 모르는 날까지 45만 원을 맡겨 두라는 것은 돌려주지 않겠다는 말과 다르지 않습니다.
또 축의금을 식대에 썼다는 것은 피고의 사정일 뿐, 원고가 실수로 보낸 돈을 돌려줘야 할 이유를 없애지 않습니다. 피고가 그 돈을 쓴 것은 원고가 축하하려던 금액이 아니었다는 것을 몰랐기 때문입니다.
원고는 피고가 서운한 마음을 이해합니다. 하지만 서운함이 45만 원의 주인을 바꾸지는 않습니다.', '피고 측은 다음 결혼식 때 갚겠다고 합니다.
또 축의금을 식대에 썼다는 것은 피고의 사정일 뿐, 원고가 실수로 보낸 돈을 돌려줘야 할 이유를 없애지 않습니다.
원고는 피고가 서운한 마음을 이해합니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -17580 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 24 MINUTE)),
  (27, 'D', 2, '원고 측 말씀대로, 피고도 45만 원이 실수로 들어온 돈이라는 것은 이제 인정합니다.
다만 피고는 결혼식 비용을 막 정산해서 지금 45만 원을 한 번에 돌려주기 어렵습니다. 피고가 서운했던 것도 돈 때문만이 아니라, "축의금을 돌려받는다"는 상황이 처음이라 당황했기 때문입니다.
피고는 돌려주겠습니다. 다만 몇 달에 걸쳐 나눠서 돌려줄 수 있기를 바랍니다.', '원고 측 말씀대로, 피고도 45만 원이 실수로 들어온 돈이라는 것은 이제 인정합니다.
다만 피고는 결혼식 비용을 막 정산해서 지금 45만 원을 한 번에 돌려주기 어렵습니다.
피고는 돌려주겠습니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -17580 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 30 MINUTE)),
  (27, 'P', 3, '최종변론입니다. 피고 측이 45만 원을 돌려주겠다고 했습니다. 원고가 이 재판에서 바란 것은 그것이었습니다.
원고는 피고가 신혼 생활을 막 시작했다는 것을 압니다. 원고는 날짜를 정해 준다면 나눠서 받는 것도 괜찮습니다.
다만 "다음 결혼식 때"처럼 날짜 없는 약속이 아니라, 언제까지 얼마를 돌려줄지 분명히 정해 주시기를 바랍니다.', '최종변론입니다.
원고는 피고가 신혼 생활을 막 시작했다는 것을 압니다.
다만 "다음 결혼식 때"처럼 날짜 없는 약속이 아니라, 언제까지 얼마를 돌려줄지 분명히 정해 주시기를 바랍니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -17580 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 48 MINUTE)),
  (27, 'D', 3, '피고 측 최종변론입니다. 피고는 원고가 신혼여행이 끝날 때까지 기다려 준 것에 고마워합니다.
피고는 원고의 결혼을 축하하려는 마음으로 보낸 돈이 아니었다는 것을 받아들이고, 돌려주겠습니다. 이 일로 동기 사이가 어색해지지 않기를 바랍니다.
배심원 여러분, 피고가 돌려주지 않겠다는 것이 아니라 시간을 달라는 것이라는 점을 함께 봐 주시기 바랍니다.', '피고 측 최종변론입니다.
피고는 원고의 결혼을 축하하려는 마음으로 보낸 돈이 아니었다는 것을 받아들이고, 돌려주겠습니다.
배심원 여러분, 피고가 돌려주지 않겠다는 것이 아니라 시간을 달라는 것이라는 점을 함께 봐 주시기 바랍니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -17580 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 54 MINUTE)),
  (28, 'P', 1, '원고 측 변호인입니다. 원고는 피고의 촬영에 진심으로 고마워하고 있습니다. 촬영 다음 주에 15만 원짜리 식사를 대접한 것도 그 마음의 표현이었습니다.
원고가 말하는 것은 촬영과 축의금은 서로 다른 것이라는 점입니다. 촬영은 친구로서의 도움이고, 축의금은 결혼을 축하하는 예의입니다.
다른 동아리 친구들은 모두 10만 원씩 축의금을 냈습니다. 원고는 피고만 예외가 되는 것이 어색하다고 느낍니다.', '원고 측 변호인입니다.
원고가 말하는 것은 촬영과 축의금은 서로 다른 것이라는 점입니다.
다른 동아리 친구들은 모두 10만 원씩 축의금을 냈습니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -15960 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 0 MINUTE)),
  (28, 'D', 1, '피고 측 변호인입니다. 피고는 부탁을 받은 그날 "내가 찍어 줄게, 그게 내 선물이야"라고 분명히 말했습니다. 원고는 그 말을 듣고 촬영을 맡겼습니다.
피고는 9시간 동안 촬영하고, 장비 대여비 7만 원을 직접 냈으며, 사진 1,200장을 보정해 2주 뒤에 전달했습니다. 같은 수준의 웨딩 스냅은 시세로 50만 원 안팎입니다.
민법 제554조는 증여가 재산을 무상으로 주기로 하고 상대가 승낙하면 성립한다고 정합니다. 피고의 선물은 이미 주어졌고, 원고는 그것을 받았습니다.', '피고 측 변호인입니다.
피고는 9시간 동안 촬영하고, 장비 대여비 7만 원을 직접 냈으며, 사진 1,200장을 보정해 2주 뒤에 전달했습니다.
민법 제554조는 증여가 재산을 무상으로 주기로 하고 상대가 승낙하면 성립한다고 정합니다.', '[{"type":"LAW","ref":"민법 제554조","title":"증여의 의의","plain":"선물(증여)은 주겠다는 뜻과 받겠다는 뜻이 만나면 성립하고, 대가를 바라지 않는 것이 원칙입니다.","text":"제554조(증여의 의의) 증여는 당사자 일방이 무상으로 재산을 상대방에 수여하는 의사를 표시하고 상대방이 이를 승낙함으로써 그 효력이 생긴다.","url":"https://www.law.go.kr/법령/민법/제554조"}]', NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -15960 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 6 MINUTE)),
  (28, 'P', 2, '피고 측은 촬영이 선물이라고 말했다고 합니다. 원고도 그 말을 기억합니다. 다만 원고는 그것을 "촬영비를 받지 않겠다"는 뜻으로 이해했지, "축의금을 대신한다"는 뜻으로 이해하지는 않았습니다.
결혼식의 축의금은 방명록에 이름을 남기고 서로의 경조사를 기억하는 우리 문화의 약속입니다. 나중에 피고가 결혼할 때 원고는 얼마를 해야 할까요.
원고는 피고의 선물을 깎아내리려는 것이 아닙니다. 서로의 기준을 맞추고 싶은 것입니다.', '피고 측은 촬영이 선물이라고 말했다고 합니다.
결혼식의 축의금은 방명록에 이름을 남기고 서로의 경조사를 기억하는 우리 문화의 약속입니다.
원고는 피고의 선물을 깎아내리려는 것이 아닙니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -15960 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 24 MINUTE)),
  (28, 'D', 2, '원고 측은 촬영비를 받지 않겠다는 뜻으로 이해했다고 합니다. 그러나 50만 원어치 일을 하고 돈을 받지 않는 것, 그것이 바로 선물입니다.
원고는 피고가 장비 대여비까지 직접 냈다는 것을 알고 있었습니다. 그 위에 10만 원을 더 내라는 것은, 피고가 준 선물의 값을 0원으로 보는 것과 같습니다.
원고가 걱정하는 나중의 경조사도 간단합니다. 피고는 원고가 준 마음만큼 받으면 충분합니다.', '원고 측은 촬영비를 받지 않겠다는 뜻으로 이해했다고 합니다.
원고는 피고가 장비 대여비까지 직접 냈다는 것을 알고 있었습니다.
원고가 걱정하는 나중의 경조사도 간단합니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -15960 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 30 MINUTE)),
  (28, 'P', 3, '최종변론입니다. 원고는 이 재판을 통해 피고의 촬영이 얼마나 큰 선물이었는지 다시 생각하게 되었습니다. 그 점은 고맙게 인정합니다.
그럼에도 원고가 청구를 거두지 않은 것은, 축의금이 오가지 않으면 두 사람 사이의 경조사 기준이 흐려지기 때문입니다. 원고는 10만 원보다 그 기준을 분명히 하고 싶습니다.
피고의 결혼식에서 원고가 무엇을 해야 할지, 이 판결이 정해 주기를 바랍니다.', '최종변론입니다.
그럼에도 원고가 청구를 거두지 않은 것은, 축의금이 오가지 않으면 두 사람 사이의 경조사 기준이 흐려지기 때문입니다.
피고의 결혼식에서 원고가 무엇을 해야 할지, 이 판결이 정해 주기를 바랍니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -15960 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 48 MINUTE)),
  (28, 'D', 3, '피고 측 최종변론입니다. 피고는 원고의 결혼을 진심으로 축하했고, 그 마음을 가장 잘하는 일로 표현했습니다.
피고는 원고가 나중에 피고의 결혼식에서 무엇을 하든 서운해하지 않겠습니다. 축의금이든, 축가든, 원고가 잘하는 일이든 상관없습니다.
선물은 주는 사람이 고르는 것입니다. 피고가 고른 선물이 축의금보다 작지 않았다는 것을 배심원 여러분께서 봐 주시길 바랍니다.', '피고 측 최종변론입니다.
피고는 원고가 나중에 피고의 결혼식에서 무엇을 하든 서운해하지 않겠습니다.
선물은 주는 사람이 고르는 것입니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -15960 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 54 MINUTE)),
  (29, 'P', 1, '원고 측 변호인입니다. 원고는 3박 4일 동안 가족 같은 강아지를 피고에게 맡겼습니다. 그리고 돌아와 보니 강아지의 다리에 봉합 자국이 있었습니다.
원고는 맡기면서 목줄을 짧게 잡고 다른 개와 거리를 두라고 분명히 부탁했습니다. 강아지를 맡은 동안 그 안전을 지키는 것은 맡은 사람의 일입니다.
원고는 피고를 탓하고 싶지 않습니다. 다만 맡긴 동안 생긴 일의 비용을 원고 혼자 떠안는 것은 맞지 않다고 생각합니다.', '원고 측 변호인입니다.
원고는 맡기면서 목줄을 짧게 잡고 다른 개와 거리를 두라고 분명히 부탁했습니다.
원고는 피고를 탓하고 싶지 않습니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -14640 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 0 MINUTE)),
  (29, 'D', 1, '피고 측 변호인입니다. 피고는 돈 한 푼 받지 않고, 이웃의 부탁이라 하루 두 번 산책을 맡았습니다. 사고 당시 피고는 원고의 부탁대로 목줄을 짧게 잡고 있었습니다.
강아지를 문 것은 주인 손에서 목줄이 풀린 채 달려온 대형견이었습니다. 민법 제759조는 동물이 타인에게 가한 손해를 그 동물의 점유자가 배상한다고 정합니다. 이 사고의 책임은 대형견의 주인에게 있습니다.
피고는 사고 직후 강아지를 안고 24시 병원으로 달려갔고, 대형견 주인의 연락처도 받아 두었습니다. 피고가 할 수 있는 일은 모두 했습니다.', '피고 측 변호인입니다.
강아지를 문 것은 주인 손에서 목줄이 풀린 채 달려온 대형견이었습니다.
피고는 사고 직후 강아지를 안고 24시 병원으로 달려갔고, 대형견 주인의 연락처도 받아 두었습니다.', '[{"type":"LAW","ref":"민법 제759조","title":"동물의 점유자의 책임","plain":"개 같은 동물이 남에게 피해를 주면 그 동물을 데리고 있던 사람이 책임집니다. 충분히 조심했다면 책임이 없습니다.","text":"제759조(동물의 점유자의 책임) ①동물의 점유자는 그 동물이 타인에게 가한 손해를 배상할 책임이 있다. 그러나 동물의 종류와 성질에 따라 그 보관에 상당한 주의를 해태하지 아니한 때에는 그러하지 아니하다. ②점유자에 갈음하여 동물을 보관한 자도 전항의 책임이 있다.","url":"https://www.law.go.kr/법령/민법/제759조"}]', NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -14640 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 6 MINUTE)),
  (29, 'P', 2, '피고 측은 대형견 주인에게 책임이 있다고 합니다. 원고도 그 점은 압니다. 그러나 원고가 대형견 주인과 다투는 동안, 병원비는 이미 원고의 카드에서 나갔습니다.
민법 제759조 제2항은 점유자를 대신해 동물을 보관한 자도 같은 책임이 있다고 정합니다. 그 기간 동안 원고의 강아지를 데리고 있던 사람은 피고였습니다.
원고가 바라는 것은 피고가 대형견 주인 대신 돈을 내라는 것이 아니라, 맡은 사람으로서 이 일을 함께 해결해 달라는 것입니다.', '피고 측은 대형견 주인에게 책임이 있다고 합니다.
민법 제759조 제2항은 점유자를 대신해 동물을 보관한 자도 같은 책임이 있다고 정합니다.
원고가 바라는 것은 피고가 대형견 주인 대신 돈을 내라는 것이 아니라, 맡은 사람으로서 이 일을 함께 해결해 달라는 것입니다.', '[{"type":"LAW","ref":"민법 제759조","title":"동물의 점유자의 책임","plain":"개 같은 동물이 남에게 피해를 주면 그 동물을 데리고 있던 사람이 책임집니다. 충분히 조심했다면 책임이 없습니다.","text":"제759조(동물의 점유자의 책임) ①동물의 점유자는 그 동물이 타인에게 가한 손해를 배상할 책임이 있다. 그러나 동물의 종류와 성질에 따라 그 보관에 상당한 주의를 해태하지 아니한 때에는 그러하지 아니하다. ②점유자에 갈음하여 동물을 보관한 자도 전항의 책임이 있다.","url":"https://www.law.go.kr/법령/민법/제759조"}]', NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -14640 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 24 MINUTE)),
  (29, 'D', 2, '원고 측은 제759조 제2항을 말합니다. 그런데 그 조항은 맡은 동물이 남에게 피해를 주었을 때의 책임입니다. 이번에는 원고의 강아지가 피해를 입은 쪽입니다.
그리고 같은 조항은 보관에 상당한 주의를 다했다면 책임을 지지 않는다고 정합니다. 피고는 목줄을 짧게 잡았고, 풀린 대형견이 갑자기 달려온 것은 피고가 막을 수 없는 일이었습니다.
피고는 대형견 주인에게 병원비를 청구하는 일을 기꺼이 돕겠습니다. 그날 무슨 일이 있었는지 가장 정확히 말할 수 있는 사람이 피고이기 때문입니다.', '원고 측은 제759조 제2항을 말합니다.
그리고 같은 조항은 보관에 상당한 주의를 다했다면 책임을 지지 않는다고 정합니다.
피고는 대형견 주인에게 병원비를 청구하는 일을 기꺼이 돕겠습니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -14640 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 30 MINUTE)),
  (29, 'P', 3, '최종변론입니다. 피고 측의 법리 설명은 원고도 이해합니다. 그리고 피고가 그날 강아지를 안고 병원으로 달려갔다는 것도 고맙게 생각합니다.
원고가 바라는 것은 결국 병원비를 돌려받는 것입니다. 그 돈을 대형견 주인에게서 받든, 피고가 먼저 나눠 내든, 원고 혼자 기다리지 않게 해 달라는 것입니다.
피고가 대형견 주인과의 이야기에 증인으로 함께해 준다면, 원고는 피고에게 직접 청구하지 않겠습니다.', '최종변론입니다.
원고가 바라는 것은 결국 병원비를 돌려받는 것입니다.
피고가 대형견 주인과의 이야기에 증인으로 함께해 준다면, 원고는 피고에게 직접 청구하지 않겠습니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -14640 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 48 MINUTE)),
  (29, 'D', 3, '피고 측 최종변론입니다. 피고는 원고의 강아지가 다친 것을 누구보다 마음 아파하고 있습니다. 그날 피고의 품에서 떨던 강아지를 잊을 수 없습니다.
피고는 대형견 주인에게 사고 경위를 직접 설명하고, 원고가 병원비를 받을 수 있도록 끝까지 돕겠습니다.
다만 호의로 맡은 산책에서 주의를 다했는데도 생긴 사고의 비용을 피고가 지게 된다면, 앞으로 누구도 이웃의 부탁을 들어주기 어려울 것입니다.', '피고 측 최종변론입니다.
피고는 대형견 주인에게 사고 경위를 직접 설명하고, 원고가 병원비를 받을 수 있도록 끝까지 돕겠습니다.
다만 호의로 맡은 산책에서 주의를 다했는데도 생긴 사고의 비용을 피고가 지게 된다면, 앞으로 누구도 이웃의 부탁을 들어주기 어려울 것입니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -14640 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 54 MINUTE)),
  (30, 'P', 1, '원고 측 변호인입니다. 원고와 피고는 피자를 정확히 반씩 샀습니다. 다 먹지 못한 네 조각도 원고와 피고가 함께 산 음식입니다.
민법 제262조는 여럿이 함께 가진 물건은 따로 정하지 않았다면 각자 몫이 같다고 봅니다. 피자 네 조각에 거창한 법을 들이대자는 것이 아니라, 반반 낸 음식의 상식이 그렇다는 것입니다.
원고가 바라는 것은 두 조각을 돌려받는 것이 아니라, 가져가기 전에 "이거 내가 가져가도 돼?" 한마디였습니다.', '원고 측 변호인입니다.
민법 제262조는 여럿이 함께 가진 물건은 따로 정하지 않았다면 각자 몫이 같다고 봅니다.
원고가 바라는 것은 두 조각을 돌려받는 것이 아니라, 가져가기 전에 "이거 내가 가져가도 돼?" 한마디였습니다.', '[{"type":"LAW","ref":"민법 제262조","title":"물건의 공유","plain":"여럿이 함께 가진 물건은 공유이고, 따로 정하지 않았다면 각자 몫은 똑같다고 봅니다.","text":"제262조(물건의 공유) ①물건이 지분에 의하여 수인의 소유로 된 때에는 공유로 한다. ②공유자의 지분은 균등한 것으로 추정한다.","url":"https://www.law.go.kr/법령/민법/제262조"}]', NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -13050 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 0 MINUTE)),
  (30, 'D', 1, '피고 측 변호인입니다. 원고는 피자를 먹다가 "배불러, 더는 못 먹겠다"고 말했습니다. 피고는 그 말을 그대로 믿었습니다.
피고가 남은 피자를 가져간 것은 다음 날 아침으로 먹기 위해서였고, 원고 방에 박스 쓰레기를 남기지 않으려는 배려이기도 했습니다.
배부르다는 사람에게 굳이 "남은 거 가져가도 돼?"라고 묻지 않는 것은 친구 사이에 흔한 일입니다. 원고가 이 일을 서운해할 줄 피고는 몰랐습니다.', '피고 측 변호인입니다.
피고가 남은 피자를 가져간 것은 다음 날 아침으로 먹기 위해서였고, 원고 방에 박스 쓰레기를 남기지 않으려는 배려이기도 했습니다.
배부르다는 사람에게 굳이 "남은 거 가져가도 돼?"라고 묻지 않는 것은 친구 사이에 흔한 일입니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -13050 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 6 MINUTE)),
  (30, 'P', 2, '피고 측은 원고가 "배불러"라고 했으니 묻지 않았다고 합니다. 그런데 배부르다는 것은 "지금 더 못 먹겠다"는 뜻이지, "내 몫을 포기한다"는 뜻이 아닙니다.
원고는 다음 날 저녁에 남은 피자를 데워 먹을 생각이었습니다. 자취하는 사람에게 남은 피자 네 조각은 한 끼입니다.
또 피고는 쓰레기를 치워주려 했다고 하는데, 그렇다면 피자는 두고 박스만 가져가면 됐습니다. 배려였다면 박스 안의 음식까지 가져갈 이유는 없습니다.', '피고 측은 원고가 "배불러"라고 했으니 묻지 않았다고 합니다.
원고는 다음 날 저녁에 남은 피자를 데워 먹을 생각이었습니다.
또 피고는 쓰레기를 치워주려 했다고 하는데, 그렇다면 피자는 두고 박스만 가져가면 됐습니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -13050 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 24 MINUTE)),
  (30, 'D', 2, '원고 측은 "피자는 두고 박스만 가져가면 됐다"고 합니다. 기름 묻은 피자 네 조각을 접시도 없이 방에 두고 가라는 것은 현실적이지 않습니다.
피고는 원고가 다음 날 먹을 계획이 있었다는 것을 이번 재판에서 처음 알았습니다. 원고가 그때 "그거 내일 먹을 거야"라고 한마디 했다면 피고는 바로 내려놓았을 것입니다.
묻지 않은 피고와 말하지 않은 원고, 이 사건은 그 사이에서 생긴 오해입니다.', '원고 측은 "피자는 두고 박스만 가져가면 됐다"고 합니다.
피고는 원고가 다음 날 먹을 계획이 있었다는 것을 이번 재판에서 처음 알았습니다.
묻지 않은 피고와 말하지 않은 원고, 이 사건은 그 사이에서 생긴 오해입니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -13050 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 30 MINUTE)),
  (30, 'P', 3, '최종변론입니다. 피고 측은 이 사건을 "서로 말하지 않은 오해"로 정리하려 합니다. 그러나 반반 낸 음식을 들고 나가는 쪽이 묻는 것과, 남는 쪽이 붙잡는 것은 같은 무게가 아닙니다.
문 앞에서 박스를 든 사람이 "이거 내가 가져갈게?" 하고 묻는 데는 3초면 충분합니다. 반대로 원고가 친구를 붙잡고 "그거 두고 가"라고 말하기는 훨씬 어렵습니다.
원고는 배상을 바라지 않습니다. 다음 피자 모임에서 남은 조각을 원고가 먼저 고르게 해 주면 충분합니다.', '최종변론입니다.
문 앞에서 박스를 든 사람이 "이거 내가 가져갈게?" 하고 묻는 데는 3초면 충분합니다.
원고는 배상을 바라지 않습니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -13050 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 48 MINUTE)),
  (30, 'D', 3, '피고 측 최종변론입니다. 원고의 마지막 제안은 공평하다고 생각합니다. 피고는 그 제안을 받아들이겠습니다.
다만 피고가 피자를 가져간 것은 욕심 때문이 아니었습니다. 배부르다는 친구 앞에서 음식이 버려질까 봐 챙긴 것입니다.
이 일로 두 사람이 다시는 피자를 같이 시키지 않게 되는 일이 없기를 바랍니다.', '피고 측 최종변론입니다.
다만 피고가 피자를 가져간 것은 욕심 때문이 아니었습니다.
이 일로 두 사람이 다시는 피자를 같이 시키지 않게 되는 일이 없기를 바랍니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -13050 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 54 MINUTE)),
  (31, 'P', 1, '원고 측 변호인입니다. 원고는 새벽 2시부터 4시까지 두 시간 동안 새로고침을 누르며 두 장의 표를 잡았습니다. 그중 한 장은 피고가 부탁한 표였습니다.
원고는 그 표로 피고와 함께 공연을 볼 생각이었습니다. 그런데 공연장 옆자리에는 모르는 사람이 앉아 있었고, 피고는 그 표로 10만 원을 더 받았습니다.
원고가 잡은 표가 피고의 돈벌이가 되었다는 것이 원고에게는 받아들이기 어렵습니다.', '원고 측 변호인입니다.
원고는 그 표로 피고와 함께 공연을 볼 생각이었습니다.
원고가 잡은 표가 피고의 돈벌이가 되었다는 것이 원고에게는 받아들이기 어렵습니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -11700 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 0 MINUTE)),
  (31, 'D', 1, '피고 측 변호인입니다. 피고는 표값 15만 원을 바로 원고에게 보냈습니다. 그 순간부터 그 표는 피고가 값을 치른 피고의 표입니다.
민법 제211조는 소유자가 법률의 범위에서 그 소유물을 사용, 수익, 처분할 권리가 있다고 정합니다. 피고는 회사의 갑작스러운 주말 출근 지시 때문에 공연에 갈 수 없게 되었고, 자기 표를 처분했습니다.
피고는 처음에 정가로 넘기려 했습니다. 25만 원은 피고가 부른 값이 아니라 양도 글을 보고 연락한 사람이 먼저 제안한 값이었습니다.', '피고 측 변호인입니다.
민법 제211조는 소유자가 법률의 범위에서 그 소유물을 사용, 수익, 처분할 권리가 있다고 정합니다.
피고는 처음에 정가로 넘기려 했습니다.', '[{"type":"LAW","ref":"민법 제211조","title":"소유권의 내용","plain":"내 물건은 법이 허락하는 범위에서 내 마음대로 쓰고, 빌려주고, 처분할 수 있습니다.","text":"제211조(소유권의 내용) 소유자는 법률의 범위내에서 그 소유물을 사용, 수익, 처분할 권리가 있다.","url":"https://www.law.go.kr/법령/민법/제211조"}]', NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -11700 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 6 MINUTE)),
  (31, 'P', 2, '피고 측은 표값을 냈으니 피고의 표라고 합니다. 그러나 표값 15만 원만으로는 그 표를 살 수 없었습니다. 그 표를 존재하게 한 것은 원고의 새벽 두 시간이었습니다.
피고가 표를 팔 수밖에 없었던 사정은 원고도 이해합니다. 다만 정가로 넘겼다면 원고는 아무 말도 하지 않았을 것입니다. 문제는 원고의 수고로 생긴 웃돈입니다.
원고의 노력이 만든 가치에서 생긴 이익이라면, 그 이익은 원고와 나누는 것이 공평합니다.', '피고 측은 표값을 냈으니 피고의 표라고 합니다.
피고가 표를 팔 수밖에 없었던 사정은 원고도 이해합니다.
원고의 노력이 만든 가치에서 생긴 이익이라면, 그 이익은 원고와 나누는 것이 공평합니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -11700 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 24 MINUTE)),
  (31, 'D', 2, '원고 측은 원고의 새벽 두 시간이 표를 존재하게 했다고 합니다. 피고도 그 수고에 고마워하고 있습니다. 그러나 원고도 같은 시간에 자기 표를 잡고 있었습니다. 피고의 표는 원고가 자기 표를 잡는 김에 함께 잡아 준 것입니다.
피고가 표를 넘긴 것은 돈을 벌려는 계획이 아니라, 갑작스러운 출근 지시 때문이었습니다. 피고도 공연을 정말 보고 싶었습니다.
10만 원 웃돈은 시장에서 그 표를 원한 사람이 정한 값입니다. 그 값이 원고의 몫이 될 근거는 없습니다.', '원고 측은 원고의 새벽 두 시간이 표를 존재하게 했다고 합니다.
피고가 표를 넘긴 것은 돈을 벌려는 계획이 아니라, 갑작스러운 출근 지시 때문이었습니다.
10만 원 웃돈은 시장에서 그 표를 원한 사람이 정한 값입니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -11700 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 30 MINUTE)),
  (31, 'P', 3, '최종변론입니다. 원고는 피고가 공연에 못 가게 된 사정을 안타깝게 생각합니다. 그날 혼자 공연을 보며 옆자리가 더 허전했습니다.
원고가 바라는 것은 10만 원 그 자체보다, 피고가 표를 넘기기 전에 원고에게 한마디 물어 주는 것이었습니다. 원고가 아는 사람에게 정가로 넘길 수도 있었습니다.
원고의 수고가 만든 표라면, 그 표의 행방은 원고와 상의했어야 합니다.', '최종변론입니다.
원고가 바라는 것은 10만 원 그 자체보다, 피고가 표를 넘기기 전에 원고에게 한마디 물어 주는 것이었습니다.
원고의 수고가 만든 표라면, 그 표의 행방은 원고와 상의했어야 합니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -11700 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 48 MINUTE)),
  (31, 'D', 3, '피고 측 최종변론입니다. 피고는 표를 넘기기 전에 원고에게 먼저 묻지 않은 것을 미안하게 생각합니다. 원고 주변에 가고 싶어 하는 사람이 있었을 수도 있었습니다.
피고는 그 미안함으로 차익의 절반을 원고와 나누고 싶습니다. 다만 그것은 원고의 권리라서가 아니라, 새벽 두 시간에 대한 고마움의 표현입니다.
다음 공연에는 피고가 새벽에 일어나 원고의 표를 잡겠습니다.', '피고 측 최종변론입니다.
피고는 그 미안함으로 차익의 절반을 원고와 나누고 싶습니다.
다음 공연에는 피고가 새벽에 일어나 원고의 표를 잡겠습니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -11700 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 54 MINUTE)),
  (32, 'P', 1, '원고 측 변호인입니다. 원고의 단말기에는 결제가 한 번만 기록되어 있습니다. 피고가 두 번 냈다는 돈은 적어도 원고에게 들어오지 않았습니다.
결제 알림이 두 번 오는 것은 카드사 승인과 취소, 또는 임시 승인 때문에 흔히 생기는 일입니다. 실제로 돈이 두 번 빠졌는지는 하루 이틀 지나 확정 내역을 봐야 압니다.
그런데 피고는 확인도 하기 전에 물건부터 가져갔습니다. 무인 가게는 손님을 믿고 문을 열어둔 곳입니다. 그 믿음은 "의심되면 먼저 말한다"는 약속 위에 서 있습니다.', '원고 측 변호인입니다.
결제 알림이 두 번 오는 것은 카드사 승인과 취소, 또는 임시 승인 때문에 흔히 생기는 일입니다.
그런데 피고는 확인도 하기 전에 물건부터 가져갔습니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -10620 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 0 MINUTE)),
  (32, 'D', 1, '피고 측 변호인입니다. 피고는 몰래 가져간 것이 아니라, 결제 알림 두 건을 보고 낸 만큼만 가져갔습니다.
민법 제741조는 법률상 원인 없이 남의 재산으로 이익을 얻은 사람은 그 이익을 돌려줘야 한다고 정합니다. 결제가 두 번 됐다면 돌려줘야 할 쪽은 원고였습니다.
그리고 피고는 연락하려고 했습니다. 가게 어디에도 전화번호가 없었습니다. 연락할 길을 막아둔 사장이 "먼저 연락하지 않았다"고 탓하는 것은 앞뒤가 맞지 않습니다.', '피고 측 변호인입니다.
민법 제741조는 법률상 원인 없이 남의 재산으로 이익을 얻은 사람은 그 이익을 돌려줘야 한다고 정합니다.
그리고 피고는 연락하려고 했습니다.', '[{"type":"LAW","ref":"민법 제741조","title":"부당이득의 내용","plain":"정당한 이유 없이 남의 돈이나 물건으로 이익을 봤다면 돌려줘야 합니다.","text":"제741조(부당이득의 내용) 법률상 원인없이 타인의 재산 또는 노무로 인하여 이익을 얻고 이로 인하여 타인에게 손해를 가한 자는 그 이익을 반환하여야 한다.","url":"https://www.law.go.kr/법령/민법/제741조"}]', NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -10620 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 6 MINUTE)),
  (32, 'P', 2, '피고 측은 민법 제741조를 들며 돌려받을 권리가 있었다고 합니다. 권리가 있다는 것과 그 권리를 스스로 집행해도 된다는 것은 전혀 다른 이야기입니다.
설령 돈이 두 번 빠졌더라도, 피고가 할 일은 카드사에 이의를 제기하거나 플레이스 채팅으로 알리는 것이었습니다. 원고는 전화번호 대신 채팅 창구를 문 앞에 적어두었고, 피고는 그 전단을 보지 않았습니다.
더구나 원고의 단말기에는 두 번째 결제가 없습니다. 피고는 "낸 만큼 가져갔다"고 하지만, 지금까지 확인된 것으로는 내지 않은 하나를 가져간 것입니다.', '피고 측은 민법 제741조를 들며 돌려받을 권리가 있었다고 합니다.
설령 돈이 두 번 빠졌더라도, 피고가 할 일은 카드사에 이의를 제기하거나 플레이스 채팅으로 알리는 것이었습니다.
더구나 원고의 단말기에는 두 번째 결제가 없습니다.', '[{"type":"LAW","ref":"민법 제741조","title":"부당이득의 내용","plain":"정당한 이유 없이 남의 돈이나 물건으로 이익을 봤다면 돌려줘야 합니다.","text":"제741조(부당이득의 내용) 법률상 원인없이 타인의 재산 또는 노무로 인하여 이익을 얻고 이로 인하여 타인에게 손해를 가한 자는 그 이익을 반환하여야 한다.","url":"https://www.law.go.kr/법령/민법/제741조"}]', NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -10620 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 24 MINUTE)),
  (32, 'D', 2, '원고 측은 채팅 창구를 적어두었다고 합니다. 밤 10시에 아이스크림을 들고 서 있는 손님에게 "가게 이름을 검색해서 플레이스 채팅을 찾으라"는 것은 사실상 연락하지 말라는 것과 같습니다.
피고가 가진 증거는 카드사 앱의 결제 알림 두 건입니다. 원고의 단말기 기록과 다르다면, 그것은 단말기와 카드사 사이에서 확인할 일이지 피고를 도둑으로 볼 근거가 아닙니다.
피고는 지금이라도 카드사 확정 내역을 보여줄 수 있습니다. 확인 결과 한 번만 결제됐다면, 피고는 2,500원을 바로 보내겠다고 했습니다.', '원고 측은 채팅 창구를 적어두었다고 합니다.
피고가 가진 증거는 카드사 앱의 결제 알림 두 건입니다.
피고는 지금이라도 카드사 확정 내역을 보여줄 수 있습니다.', NULL, '확정 내역 확인 후 정산하겠다고 먼저 제안해 주세요', DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -10620 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 30 MINUTE)),
  (32, 'P', 3, '최종변론입니다. 피고 측이 마지막에 "한 번만 결제됐다면 2,500원을 보내겠다"고 했습니다. 원고는 그 제안을 받아들입니다.
원고가 이 재판을 연 이유는 2,500원이 아니라, 무인 가게에서 "의심되면 일단 가져가도 된다"는 생각이 당연해지는 것이 두려웠기 때문입니다. 무인 가게는 그런 생각이 하나둘 늘면 문을 닫을 수밖에 없습니다.
원고도 연락처를 더 잘 보이게 붙이겠습니다. 다만 다음에 같은 일이 생기면, 물건보다 메모 한 장이 먼저이기를 바랍니다.', '최종변론입니다.
원고가 이 재판을 연 이유는 2,500원이 아니라, 무인 가게에서 "의심되면 일단 가져가도 된다"는 생각이 당연해지는 것이 두려웠기 때문입니다.
원고도 연락처를 더 잘 보이게 붙이겠습니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -10620 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 48 MINUTE)),
  (32, 'D', 3, '피고 측 최종변론입니다. 피고는 처음부터 원고를 속일 생각이 없었습니다. 그래서 연락이 닿자 숨기지 않고 바로 사정을 말했습니다.
결제 알림 두 건을 본 손님이 낸 만큼을 가져간 것은 법을 잘 몰라서 한 서툰 선택이었을 수는 있지만, 남의 것을 탐낸 행동은 아닙니다.
피고는 확정 내역을 확인해 정산하겠습니다. 원고도 무인 가게 손님들이 바로 연락할 수 있는 번호를 붙여 주시길 바랍니다.', '피고 측 최종변론입니다.
결제 알림 두 건을 본 손님이 낸 만큼을 가져간 것은 법을 잘 몰라서 한 서툰 선택이었을 수는 있지만, 남의 것을 탐낸 행동은 아닙니다.
피고는 확정 내역을 확인해 정산하겠습니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -10620 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 54 MINUTE)),
  (33, 'P', 1, '원고 측 변호인입니다. 피고는 넉 달 전 "월세가 밀려서 급해"라며 원고에게 100만 원을 빌렸습니다. 원고는 친구의 어려움을 외면하지 못했습니다.
그런데 지난주 피고의 인스타그램에는 4박 5일 일본 여행 사진이 올라왔습니다. 월세가 급하던 친구가 해외여행을 떠난 것입니다.
원고는 그 사진을 보고 돈보다 믿음이 무너지는 것을 느꼈습니다. 원고가 지금 돌려받고 싶은 것은 그 믿음입니다.', '원고 측 변호인입니다.
그런데 지난주 피고의 인스타그램에는 4박 5일 일본 여행 사진이 올라왔습니다.
원고는 그 사진을 보고 돈보다 믿음이 무너지는 것을 느꼈습니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -8880 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 0 MINUTE)),
  (33, 'D', 1, '피고 측 변호인입니다. 피고는 빌린 100만 원으로 밀린 월세 두 달 치를 냈습니다. 돈을 빌린 이유와 쓴 곳이 정확히 같습니다.
일본 여행은 돈을 빌리기 석 달 전, 그러니까 7개월 전에 이미 항공권과 숙소를 결제해 둔 것입니다. 현지에서 쓴 돈은 약 30만 원이었습니다.
민법 제153조는 기한이 채무자의 이익을 위한 것으로 추정한다고 정합니다. 두 사람이 정한 6개월은 피고가 매달 모아서 갚기 위한 기간이고, 그 날짜는 아직 두 달 남았습니다.', '피고 측 변호인입니다.
일본 여행은 돈을 빌리기 석 달 전, 그러니까 7개월 전에 이미 항공권과 숙소를 결제해 둔 것입니다.
민법 제153조는 기한이 채무자의 이익을 위한 것으로 추정한다고 정합니다.', '[{"type":"LAW","ref":"민법 제153조","title":"기한의 이익과 그 포기","plain":"갚을 날짜는 빌린 사람을 위해 정한 것으로 봅니다. 그 날짜까지는 갚으라고 재촉할 수 없습니다.","text":"제153조(기한의 이익과 그 포기) ①기한은 채무자의 이익을 위한 것으로 추정한다. ②기한의 이익은 이를 포기할 수 있다. 그러나 상대방의 이익을 해하지 못한다.","url":"https://www.law.go.kr/법령/민법/제153조"}]', NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -8880 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 6 MINUTE)),
  (33, 'P', 2, '피고 측은 여행이 미리 결제된 것이라고 합니다. 그렇다면 피고는 원고에게 돈을 빌릴 때 그 사실을 말할 수 있었습니다. "여행은 예약해 뒀는데 월세가 급하다"고 말했다면 원고도 이해했을 것입니다.
원고가 여행 사진을 보고 놀란 것은, 그 여행을 전혀 몰랐기 때문입니다. 그리고 현지에서 쓴 30만 원은 원고의 돈을 갚는 데 먼저 쓸 수도 있었습니다.
원고는 법이 정한 날짜를 모르는 것이 아닙니다. 다만 그 날짜를 정할 때의 믿음이 그대로인지 묻고 있는 것입니다.', '피고 측은 여행이 미리 결제된 것이라고 합니다.
원고가 여행 사진을 보고 놀란 것은, 그 여행을 전혀 몰랐기 때문입니다.
원고는 법이 정한 날짜를 모르는 것이 아닙니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -8880 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 24 MINUTE)),
  (33, 'D', 2, '원고 측은 여행 사실을 미리 말했어야 한다고 합니다. 피고도 돌아보면 말하는 것이 좋았겠다고 생각합니다. 그러나 미리 결제한 여행을 말하지 않은 것이 약속을 어긴 것은 아닙니다.
민법 제603조는 빌린 사람이 약정한 시기에 같은 만큼 반환하면 된다고 정합니다. 피고는 매달 20만 원씩 모으고 있고, 약속한 날에 100만 원을 갚을 것입니다.
갚기 전까지 아무것도 즐기지 말라는 것은 돈을 빌려준 조건이 아니었습니다.', '원고 측은 여행 사실을 미리 말했어야 한다고 합니다.
민법 제603조는 빌린 사람이 약정한 시기에 같은 만큼 반환하면 된다고 정합니다.
갚기 전까지 아무것도 즐기지 말라는 것은 돈을 빌려준 조건이 아니었습니다.', '[{"type":"LAW","ref":"민법 제603조","title":"반환시기","plain":"빌린 사람은 약속한 날에 같은 만큼 돌려주면 됩니다.","text":"제603조(반환시기) ①차주는 약정시기에 차용물과 같은 종류, 품질 및 수량의 물건을 반환하여야 한다. ②반환시기의 약정이 없는 때에는 대주는 상당한 기간을 정하여 반환을 최고하여야 한다. 그러나 차주는 언제든지 반환할 수 있다.","url":"https://www.law.go.kr/법령/민법/제603조"}]', NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -8880 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 30 MINUTE)),
  (33, 'P', 3, '최종변론입니다. 원고는 피고가 약속한 날에 갚겠다는 말을 믿고 싶습니다. 그러려면 지금 그 믿음을 확인할 수 있는 무언가가 필요합니다.
피고가 매달 20만 원씩 모으고 있다면, 그 돈을 모아 두는 대신 원고에게 매달 보내 주면 됩니다. 원고는 당장 100만 원이 아니라, 지금부터 나눠서라도 갚기 시작하는 것을 바랍니다.
돈을 빌려준 친구가 불안해하지 않게 하는 것도 빌린 사람의 몫입니다.', '최종변론입니다.
피고가 매달 20만 원씩 모으고 있다면, 그 돈을 모아 두는 대신 원고에게 매달 보내 주면 됩니다.
돈을 빌려준 친구가 불안해하지 않게 하는 것도 빌린 사람의 몫입니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -8880 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 48 MINUTE)),
  (33, 'D', 3, '피고 측 최종변론입니다. 피고는 원고가 여행 사진을 보고 얼마나 불안했을지 이해합니다. 미리 말하지 않은 것은 피고의 부족함이었습니다.
피고는 원고의 제안을 받아들입니다. 이번 달부터 매달 20만 원씩 원고에게 바로 보내, 약속한 날보다 먼저 갚기를 마치겠습니다.
다만 이 판결이 "돈을 빌렸으면 갚을 때까지 아무것도 하지 마라"는 기준이 되지 않기를 바랍니다.', '피고 측 최종변론입니다.
피고는 원고의 제안을 받아들입니다.
다만 이 판결이 "돈을 빌렸으면 갚을 때까지 아무것도 하지 마라"는 기준이 되지 않기를 바랍니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -8880 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 54 MINUTE)),
  (34, 'P', 1, '원고 측 변호인입니다. 회사가 나눠준 순간, 그 선물세트는 원고의 물건이 되었습니다. 상자에는 원고 이름 스티커까지 붙어 있었습니다.
피고는 그 상자를 뜯어 샴푸와 바디워시를 반쯤 썼습니다. 피고의 실수였다고 해도, 원고가 받은 새 선물은 이미 쓰던 물건이 되었습니다.
민법 제750조는 과실로 남에게 손해를 끼친 사람도 배상해야 한다고 정합니다. 원고가 바라는 것은 그 배상을, 같은 세트로 해 달라는 것입니다.', '원고 측 변호인입니다.
피고는 그 상자를 뜯어 샴푸와 바디워시를 반쯤 썼습니다.
민법 제750조는 과실로 남에게 손해를 끼친 사람도 배상해야 한다고 정합니다.', '[{"type":"LAW","ref":"민법 제750조","title":"불법행위의 내용","plain":"일부러 또는 부주의로 남에게 손해를 끼쳤다면 배상해야 합니다.","text":"제750조(불법행위의 내용) 고의 또는 과실로 인한 위법행위로 타인에게 손해를 가한 자는 그 손해를 배상할 책임이 있다.","url":"https://www.law.go.kr/법령/민법/제750조"}]', NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -7590 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 0 MINUTE)),
  (34, 'D', 1, '피고 측 변호인입니다. 피고는 남의 물건을 탐낸 것이 아니라, 똑같이 생긴 상자 두 개 중 자기 것을 잘못 고른 것입니다.
피고 자리의 세트는 이름 스티커가 떨어져 있었습니다. 두 상자가 나란히 놓인 상황에서 착각은 누구에게나 일어날 수 있습니다.
그리고 원고에게는 피고 자리에 남아 있는 뜯지 않은 세트가 있습니다. 그것을 가져가면 원고는 아무것도 잃지 않습니다. 굳이 새로 살 필요가 없습니다.', '피고 측 변호인입니다.
피고 자리의 세트는 이름 스티커가 떨어져 있었습니다.
그리고 원고에게는 피고 자리에 남아 있는 뜯지 않은 세트가 있습니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -7590 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 6 MINUTE)),
  (34, 'P', 2, '피고 측은 "피고 자리에 남은 세트를 가져가면 된다"고 합니다. 그 세트는 피고의 몫입니다. 결국 피고가 쓴 것은 피고의 세트였다고 정리하자는 말과 같습니다.
그렇다면 원고가 처음 들은 "총무팀에 말해서 바꾸면 되잖아"라는 말은 무엇이었습니까? 피고는 자기 세트를 내놓을 생각이 아니라, 회사에 한 세트를 더 받아내려고 했습니다.
원고는 피고 자리의 세트를 받는 것으로 정리할 수 있습니다. 다만 그 제안은 처음부터 피고가 먼저 했어야 합니다.', '피고 측은 "피고 자리에 남은 세트를 가져가면 된다"고 합니다.
그렇다면 원고가 처음 들은 "총무팀에 말해서 바꾸면 되잖아"라는 말은 무엇이었습니까?
원고는 피고 자리의 세트를 받는 것으로 정리할 수 있습니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -7590 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 24 MINUTE)),
  (34, 'D', 2, '원고 측 말대로 피고의 첫마디가 서툴렀던 것은 인정합니다. 피고는 당황해서 총무팀 이야기를 먼저 꺼냈습니다.
하지만 피고가 처음부터 자기 세트를 숨긴 것은 아닙니다. 피고 자리의 세트는 원고 눈앞에 그대로 있었습니다.
피고는 지금 그 세트를 원고에게 건네겠다고 분명히 말합니다. 새 세트를 따로 사는 것은 같은 물건을 하나 더 만드는 일일 뿐, 원고가 잃은 것을 채우는 데 꼭 필요하지 않습니다.', '원고 측 말대로 피고의 첫마디가 서툴렀던 것은 인정합니다.
하지만 피고가 처음부터 자기 세트를 숨긴 것은 아닙니다.
피고는 지금 그 세트를 원고에게 건네겠다고 분명히 말합니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -7590 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 30 MINUTE)),
  (34, 'P', 3, '최종변론입니다. 이제 양측의 차이는 거의 없습니다. 피고가 자기 몫의 뜯지 않은 세트를 원고에게 주면, 원고가 잃은 것은 채워집니다.
원고가 마지막으로 말하고 싶은 것은 "회사가 준 거니까"라는 말입니다. 회사가 준 물건도 받은 사람의 물건입니다. 남의 이름이 붙은 상자를 뜯기 전에 한 번 확인하는 것은 기본입니다.
원고는 새 세트를 고집하지 않겠습니다. 피고의 세트와, 확인 없이 뜯은 일에 대한 사과면 충분합니다.', '최종변론입니다.
원고가 마지막으로 말하고 싶은 것은 "회사가 준 거니까"라는 말입니다.
원고는 새 세트를 고집하지 않겠습니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -7590 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 48 MINUTE)),
  (34, 'D', 3, '피고 측 최종변론입니다. 피고는 원고 측의 말을 받아들입니다. 이름 스티커를 확인하지 않은 것도, 첫마디로 총무팀을 꺼낸 것도 피고의 잘못입니다.
피고는 판결이 나오기 전이라도 자기 세트를 원고에게 건네고, 반쯤 쓴 세트는 피고가 갖겠습니다.
배심원 여러분, 이 사건은 그렇게 정리될 수 있다고 생각합니다.', '피고 측 최종변론입니다.
피고는 판결이 나오기 전이라도 자기 세트를 원고에게 건네고, 반쯤 쓴 세트는 피고가 갖겠습니다.
배심원 여러분, 이 사건은 그렇게 정리될 수 있다고 생각합니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -7590 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 54 MINUTE)),
  (35, 'P', 1, '원고 측 변호인입니다. 원고는 밤 11시부터 새벽 4시까지 다섯 시간 동안 피고의 자소서를 고쳤습니다. 문장 구조와 소제목을 새로 쓰고 경험의 순서를 바꾼, 사실상 새로 쓰는 작업이었습니다.
그 자소서는 피고의 서류 합격에 도움이 되었습니다. 원고는 그것만으로 기뻤습니다.
그런데 한 달 뒤, 원고는 그 자소서를 다른 스터디원에게서 "합격 자소서"라는 이름으로 받았습니다. 원고의 다섯 시간이 원고도 모르게 돌고 있었습니다.', '원고 측 변호인입니다.
그 자소서는 피고의 서류 합격에 도움이 되었습니다.
그런데 한 달 뒤, 원고는 그 자소서를 다른 스터디원에게서 "합격 자소서"라는 이름으로 받았습니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -6030 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 0 MINUTE)),
  (35, 'D', 1, '피고 측 변호인입니다. 자소서에 담긴 경험과 성과는 모두 피고가 직접 겪은 일입니다. 원고가 문장을 다듬었지만, 그 문장이 말하는 이야기는 피고의 삶입니다.
피고는 취업을 준비하는 후배 세 명이 부탁해서 참고용으로 보여 주었을 뿐입니다. 돈을 받거나 자기가 쓴 글이라고 자랑한 것도 아닙니다.
피고는 원고가 고쳐 준 부분이 많다는 것을 부정하지 않습니다. 다만 그것이 피고의 자소서를 원고의 글로 만들지는 않는다고 생각합니다.', '피고 측 변호인입니다.
피고는 취업을 준비하는 후배 세 명이 부탁해서 참고용으로 보여 주었을 뿐입니다.
피고는 원고가 고쳐 준 부분이 많다는 것을 부정하지 않습니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -6030 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 6 MINUTE)),
  (35, 'P', 2, '피고 측은 경험이 피고의 것이라고 합니다. 맞습니다. 그러나 후배들이 "합격 자소서"에서 배우려는 것은 피고의 경험이 아니라, 그 경험을 풀어낸 구조와 문장입니다. 그 구조와 문장은 원고가 쓴 것입니다.
저작권법 제5조는 원저작물을 변형해 새로 작성한 창작물도 독자적인 저작물로 보호한다고 정합니다. 원고가 다섯 시간 동안 만든 구조와 문장에는 원고의 창작이 담겨 있습니다.
원고는 공유 자체를 막으려는 것이 아닙니다. 그 자소서가 돌 때 원고의 손이 거쳤다는 것을 표시해 달라는 것입니다.', '피고 측은 경험이 피고의 것이라고 합니다.
저작권법 제5조는 원저작물을 변형해 새로 작성한 창작물도 독자적인 저작물로 보호한다고 정합니다.
원고는 공유 자체를 막으려는 것이 아닙니다.', '[{"type":"LAW","ref":"저작권법 제5조","title":"2차적저작물","plain":"남의 글을 고쳐 새로 만든 창작물도 보호받지만, 원래 글쓴이의 권리는 그대로 남습니다.","text":"제5조(2차적저작물) ①원저작물을 번역ㆍ편곡ㆍ변형ㆍ각색ㆍ영상제작 그 밖의 방법으로 작성한 창작물(이하 \\"2차적저작물\\"이라 한다)은 독자적인 저작물로서 보호된다. ②2차적저작물의 보호는 그 원저작물의 저작자의 권리에 영향을 미치지 아니한다.","url":"https://www.law.go.kr/법령/저작권법/제5조"}]', NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -6030 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 24 MINUTE)),
  (35, 'D', 2, '원고 측은 구조와 문장이 원고의 것이라고 합니다. 그러나 같은 조항은 2차적저작물의 보호가 원저작물 저자의 권리에 영향을 미치지 않는다고도 정합니다. 그 자소서의 출발은 피고가 쓴 초안과 피고의 경험입니다.
게다가 자소서는 한 사람의 지원서입니다. 거기에 "첨삭: 원고"라고 적으면, 피고가 혼자 쓴 글이 아니라고 스스로 밝히는 셈이 됩니다. 피고에게는 부담스러운 일입니다.
피고는 앞으로 자소서를 보여 줄 때 원고에게 먼저 묻겠습니다. 그것이 두 사람의 몫을 모두 존중하는 방법이라고 생각합니다.', '원고 측은 구조와 문장이 원고의 것이라고 합니다.
게다가 자소서는 한 사람의 지원서입니다.
피고는 앞으로 자소서를 보여 줄 때 원고에게 먼저 묻겠습니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -6030 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 30 MINUTE)),
  (35, 'P', 3, '최종변론입니다. 피고가 앞으로 원고에게 먼저 묻겠다고 한 것은 원고가 바라던 첫걸음입니다. 원고는 그 약속을 고맙게 받습니다.
다만 이미 돌고 있는 파일이 있습니다. 원고는 적어도 피고가 직접 보낸 후배들에게라도 "이 자소서는 친구가 많이 고쳐 줬다"고 한마디 전해 주기를 바랍니다.
원고가 원하는 것은 이름을 내세우는 것이 아니라, 원고의 밤샘이 없던 일이 되지 않는 것입니다.', '최종변론입니다.
다만 이미 돌고 있는 파일이 있습니다.
원고가 원하는 것은 이름을 내세우는 것이 아니라, 원고의 밤샘이 없던 일이 되지 않는 것입니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -6030 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 48 MINUTE)),
  (35, 'D', 3, '피고 측 최종변론입니다. 피고는 원고의 다섯 시간이 없었다면 합격하지 못했을 수도 있다는 것을 압니다.
피고는 직접 보낸 후배 세 명에게 원고가 많이 고쳐 준 자소서라는 것을 알리고, 더 이상 다른 사람에게 퍼뜨리지 말아 달라고 부탁하겠습니다.
자소서는 피고의 이야기로 남기되, 그 이야기를 빛나게 해 준 친구의 이름은 피고가 직접 말하겠습니다.', '피고 측 최종변론입니다.
피고는 직접 보낸 후배 세 명에게 원고가 많이 고쳐 준 자소서라는 것을 알리고, 더 이상 다른 사람에게 퍼뜨리지 말아 달라고 부탁하겠습니다.
자소서는 피고의 이야기로 남기되, 그 이야기를 빛나게 해 준 친구의 이름은 피고가 직접 말하겠습니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -6030 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 54 MINUTE)),
  (36, 'P', 1, '원고 측 변호인입니다. 원고는 석 달 동안 밤마다 천장에서 울리는 소리를 참아 왔고, 직접 올라가는 대신 관리사무소를 통해 정중하게 이야기했습니다.
공동주택관리법 제20조 제1항은 입주자가 뛰거나 걷는 소리로 이웃에게 피해를 주지 않도록 노력해야 한다고 정합니다. 윗집은 편지와 과일로 마음을 전했지만, 원고에게 필요한 것은 마음이 아니라 줄어든 소음이었습니다.
편지를 받은 뒤 일주일 동안에도 밤 10시가 넘어 다섯 번 소리가 났습니다. 원고는 그 시간과 소음 크기를 모두 기록해 두었습니다.', '원고 측 변호인입니다.
공동주택관리법 제20조 제1항은 입주자가 뛰거나 걷는 소리로 이웃에게 피해를 주지 않도록 노력해야 한다고 정합니다.
편지를 받은 뒤 일주일 동안에도 밤 10시가 넘어 다섯 번 소리가 났습니다.', '[{"type":"LAW","ref":"공동주택관리법 제20조 제1항","title":"층간소음의 방지 등","plain":"공동주택 입주자는 뛰거나 걷는 소리, 음향기기 소리 등으로 이웃에게 피해를 주지 않도록 노력해야 합니다.","text":"제20조(층간소음의 방지 등) ① 공동주택의 입주자등(임대주택의 임차인을 포함한다. 이하 이 조에서 같다)은 공동주택에서 뛰거나 걷는 동작에서 발생하는 소음이나 음향기기를 사용하는 등의 활동에서 발생하는 소음 등 층간소음[벽간소음 등 인접한 세대 간의 소음(대각선에 위치한 세대 간의 소음을 포함한다)을 포함하며, 이하 \\"층간소음\\"이라 한다]으로 인하여 다른 입주자등에게 피해를 주지 아니하도록 노력하여야 한다.","url":"https://www.law.go.kr/법령/공동주택관리법/제20조"}]', NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -5940 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 0 MINUTE)),
  (36, 'D', 1, '피고 측 변호인입니다. 피고는 소음 이야기를 듣자마자 사과 편지와 과일을 준비했습니다. 소음을 부정하지도, 변명하지도 않았습니다.
피고의 집에는 다섯 살 아이가 있습니다. 피고는 이미 거실에 놀이 매트를 깔았고, 편지를 보낸 뒤로는 아이를 밤 9시 반에 재우려고 애쓰고 있습니다.
일주일 만에 다섯 살 아이의 습관이 완전히 바뀌기는 어렵습니다. 피고가 노력하고 있다는 것을 원고가 조금만 더 기다려 주길 바랍니다.', '피고 측 변호인입니다.
피고의 집에는 다섯 살 아이가 있습니다.
일주일 만에 다섯 살 아이의 습관이 완전히 바뀌기는 어렵습니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -5940 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 6 MINUTE)),
  (36, 'P', 2, '피고 측은 놀이 매트를 깔았다고 합니다. 그러나 진술서에 따르면 그 매트는 두께 1.5cm이고 거실에만 있습니다. 원고가 기록한 소리의 대부분은 거실이 아니라 안방 쪽에서 들렸습니다.
공동주택 층간소음의 범위와 기준에 관한 규칙 제2조는 뛰거나 걷는 직접충격 소음을 층간소음으로 정합니다. 원고가 겪는 소리는 바로 그 소음이고, 밤 10시 이후라면 더 무겁게 봐야 합니다.
원고는 피고에게 아이를 뛰지 못하게 하라는 것이 아닙니다. 아이가 밤에 주로 노는 방에도 매트를 깔아 달라는 것입니다.', '피고 측은 놀이 매트를 깔았다고 합니다.
공동주택 층간소음의 범위와 기준에 관한 규칙 제2조는 뛰거나 걷는 직접충격 소음을 층간소음으로 정합니다.
원고는 피고에게 아이를 뛰지 못하게 하라는 것이 아닙니다.', '[{"type":"LAW","ref":"공동주택 층간소음의 범위와 기준에 관한 규칙 제2조","title":"층간소음의 범위","plain":"뛰거나 걷는 직접충격 소음과 TV · 음향기기 같은 공기전달 소음이 층간소음입니다.","text":"제2조(층간소음의 범위) 공동주택 층간소음의 범위는 입주자 또는 사용자의 활동으로 인하여 발생하는 소음으로서 다른 입주자 또는 사용자에게 피해를 주는 다음 각 호의 소음으로 한다. 다만, 욕실, 화장실 및 다용도실 등에서 급수ㆍ배수로 인하여 발생하는 소음은 제외한다. 1. 직접충격 소음: 뛰거나 걷는 동작 등으로 인하여 발생하는 소음 2. 공기전달 소음: 텔레비전, 음향기기 등의 사용으로 인하여 발생하는 소음","url":"https://www.law.go.kr/법령/공동주택층간소음의범위와기준에관한규칙/제2조"}]', NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -5940 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 24 MINUTE)),
  (36, 'D', 2, '원고 측이 안방 쪽 소리를 지적한 것은 피고도 이번에 처음 알았습니다. 아이가 잠들기 전 안방 침대에서 뛰어내리며 노는 버릇이 있는데, 피고는 그 소리가 아래층까지 갈 줄 몰랐습니다.
피고는 안방에도 매트를 깔겠습니다. 다만 두꺼운 매트를 집 전체에 까는 데에는 비용이 드는 만큼, 우선 아이가 노는 안방과 거실 동선부터 시작하겠습니다.
민법 제217조 제2항은 이웃이 통상의 생활 소음은 참아야 한다고도 정합니다. 피고도 노력하겠지만, 아이가 걷는 소리까지 모두 없앨 수는 없다는 점을 원고가 이해해 주길 바랍니다.', '원고 측이 안방 쪽 소리를 지적한 것은 피고도 이번에 처음 알았습니다.
피고는 안방에도 매트를 깔겠습니다.
민법 제217조 제2항은 이웃이 통상의 생활 소음은 참아야 한다고도 정합니다.', '[{"type":"LAW","ref":"민법 제217조","title":"매연 등에 의한 인지에 대한 방해금지","plain":"소음 · 진동처럼 이웃의 생활을 괴롭히는 일이 없도록 조치할 의무가 있고, 보통 생활 수준의 소리는 이웃이 참아야 합니다.","text":"제217조(매연 등에 의한 인지에 대한 방해금지) ①토지소유자는 매연, 열기체, 액체, 음향, 진동 기타 이에 유사한 것으로 이웃 토지의 사용을 방해하거나 이웃 거주자의 생활에 고통을 주지 아니하도록 적당한 조처를 할 의무가 있다. ②이웃 거주자는 전항의 사태가 이웃 토지의 통상의 용도에 적당한 것인 때에는 이를 인용할 의무가 있다.","url":"https://www.law.go.kr/법령/민법/제217조"}]', '안방 소리는 몰랐다고 인정하고 매트 추가를 먼저 제안해 주세요', DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -5940 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 30 MINUTE)),
  (36, 'P', 3, '최종변론입니다. 피고 측이 안방에도 매트를 깔겠다고 했습니다. 원고가 이 재판에서 바란 것이 바로 그런 실제 조치였습니다.
원고는 아이가 걷는 소리, 낮에 노는 소리까지 문제 삼지 않습니다. 원고가 바라는 것은 밤 10시 이후, 사람들이 잠드는 시간의 쿵쿵 소리가 줄어드는 것입니다.
원고도 피고의 사과 편지를 냉장고에 붙여 두었습니다. 원고는 이웃과 싸우고 싶은 것이 아니라 잘 자고 싶을 뿐입니다.', '최종변론입니다.
원고는 아이가 걷는 소리, 낮에 노는 소리까지 문제 삼지 않습니다.
원고도 피고의 사과 편지를 냉장고에 붙여 두었습니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -5940 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 48 MINUTE)),
  (36, 'D', 3, '피고 측 최종변론입니다. 피고는 원고가 직접 올라오지 않고 관리사무소를 통해 이야기해 준 것에 감사합니다.
피고는 이번 주 안에 안방에 매트를 깔고, 밤 10시 이후에는 아이가 침대에서 뛰어내리지 않도록 잠자리 습관을 바꾸겠습니다. 한 달 뒤에 원고에게 소리가 어떤지 직접 여쭤보겠습니다.
과일 상자로 끝내려던 것이 아니라 시작이었다는 것을 앞으로 보여 드리겠습니다.', '피고 측 최종변론입니다.
피고는 이번 주 안에 안방에 매트를 깔고, 밤 10시 이후에는 아이가 침대에서 뛰어내리지 않도록 잠자리 습관을 바꾸겠습니다.
과일 상자로 끝내려던 것이 아니라 시작이었다는 것을 앞으로 보여 드리겠습니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -5940 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 54 MINUTE)),
  (37, 'P', 1, '원고 측 변호인입니다. 원고는 부모님 집이 부모님의 것이라는 것을 잘 압니다. 방을 어떻게 쓰든 부모님이 정할 일입니다.
원고가 서운한 것은 방의 용도가 바뀐 것이 아니라, 한 달 만에 아무 연락 없이 원고의 책상과 책장이 베란다로 나갔다는 것입니다. 원고는 그 방에서 20년을 살았습니다.
원고가 바라는 것은 방을 돌려 달라는 것이 아니라, 원고의 물건을 원고가 정리할 기회입니다.', '원고 측 변호인입니다.
원고가 서운한 것은 방의 용도가 바뀐 것이 아니라, 한 달 만에 아무 연락 없이 원고의 책상과 책장이 베란다로 나갔다는 것입니다.
원고가 바라는 것은 방을 돌려 달라는 것이 아니라, 원고의 물건을 원고가 정리할 기회입니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -4650 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 0 MINUTE)),
  (37, 'D', 1, '피고 측 변호인입니다. 민법 제211조는 소유자가 자기 물건을 법 테두리 안에서 자유롭게 사용할 수 있다고 정합니다. 집은 부모님 소유이고, 방을 창고로 쓰는 것은 부모님의 결정입니다.
게다가 원고는 독립하며 "필요한 건 다 가져간다"고 말했습니다. 부모님은 그 말을 남은 물건은 정리해도 된다는 뜻으로 들었습니다.
부모님은 앨범과 상장처럼 소중한 물건은 버리지 않고 상자에 따로 담아 두었습니다. 원고의 추억을 함부로 다룬 것이 아닙니다.', '피고 측 변호인입니다.
게다가 원고는 독립하며 "필요한 건 다 가져간다"고 말했습니다.
부모님은 앨범과 상장처럼 소중한 물건은 버리지 않고 상자에 따로 담아 두었습니다.', '[{"type":"LAW","ref":"민법 제211조","title":"소유권의 내용","plain":"내 물건은 법이 허락하는 범위에서 내 마음대로 쓰고, 빌려주고, 처분할 수 있습니다.","text":"제211조(소유권의 내용) 소유자는 법률의 범위내에서 그 소유물을 사용, 수익, 처분할 권리가 있다.","url":"https://www.law.go.kr/법령/민법/제211조"}]', NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -4650 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 6 MINUTE)),
  (37, 'P', 2, '피고 측은 원고가 "필요한 건 다 가져간다"고 했다고 합니다. 원룸으로 가는 사람이 가져갈 수 있는 것은 옷과 노트북 정도입니다. 책상과 책장, 20년치 물건은 가져가고 싶어도 가져갈 수 없었습니다.
원고에게 그 말은 "당장 필요한 것만 챙긴다"는 뜻이었습니다. 원고는 한 달이 지나 이렇게 방이 바뀔 거라고는 상상하지 못했습니다.
부모님이 앨범을 챙겨 주신 것은 감사합니다. 그런데 원고에게 소중한 것은 앨범만이 아니라 책장 맨 아래 칸의 편지 상자이기도 했습니다. 원고는 그 상자가 지금 어디 있는지 모릅니다.', '피고 측은 원고가 "필요한 건 다 가져간다"고 했다고 합니다.
원고에게 그 말은 "당장 필요한 것만 챙긴다"는 뜻이었습니다.
부모님이 앨범을 챙겨 주신 것은 감사합니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -4650 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 24 MINUTE)),
  (37, 'D', 2, '원고 측이 말한 편지 상자는 베란다의 책장 안에 그대로 있습니다. 부모님은 책장을 통째로 옮겼을 뿐, 안의 물건을 버리지 않았습니다.
부모님이 서두른 것은 김장철이 다가왔기 때문입니다. 방 세 개짜리 집에서 해마다 거실에 짐을 쌓아 두던 불편을 이제야 덜 수 있게 된 것입니다.
다만 부모님도 원고에게 미리 전화 한 통 하지 않은 것은 아쉬웠다고 말씀하십니다. 원고가 그렇게 서운해할 줄 몰랐다고 하셨습니다.', '원고 측이 말한 편지 상자는 베란다의 책장 안에 그대로 있습니다.
부모님이 서두른 것은 김장철이 다가왔기 때문입니다.
다만 부모님도 원고에게 미리 전화 한 통 하지 않은 것은 아쉬웠다고 말씀하십니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -4650 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 30 MINUTE)),
  (37, 'P', 3, '최종변론입니다. 편지 상자가 무사하다는 이야기를 듣고 원고는 안심했습니다. 원고도 부모님이 물건을 버리지 않으셨다는 것을 압니다.
원고는 부모님의 결정을 되돌려 달라고 하지 않겠습니다. 다만 베란다에 나간 원고의 물건을 원고가 직접 정리하는 주말을 하루 정해 주셨으면 합니다. 가져갈 것과 버릴 것은 원고가 고르고 싶습니다.
그리고 다음에 원고의 물건을 옮길 일이 있으면 전화 한 통만 부탁드립니다.', '최종변론입니다.
원고는 부모님의 결정을 되돌려 달라고 하지 않겠습니다.
그리고 다음에 원고의 물건을 옮길 일이 있으면 전화 한 통만 부탁드립니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -4650 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 48 MINUTE)),
  (37, 'D', 3, '피고 측 최종변론입니다. 부모님은 원고의 제안을 받아들이십니다. 원고가 오는 주말에 함께 베란다를 정리하고, 원고가 원하는 물건은 따로 보관하시겠다고 합니다.
부모님은 원고가 독립한 것이 대견하면서도 허전해서, 빈방을 오래 보고 있기 힘드셨다고 합니다. 방을 빨리 바꾼 것에는 그런 마음도 섞여 있었습니다.
배심원 여러분께서 부모님의 권리와 원고의 서운함을 함께 헤아려 주시기 바랍니다.', '피고 측 최종변론입니다.
부모님은 원고가 독립한 것이 대견하면서도 허전해서, 빈방을 오래 보고 있기 힘드셨다고 합니다.
배심원 여러분께서 부모님의 권리와 원고의 서운함을 함께 헤아려 주시기 바랍니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -4650 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 54 MINUTE)),
  (38, 'P', 1, '원고 측 변호인입니다. 친구 네 명은 한 달 전 함께 제주도 숙소를 골랐습니다. 4인 기준 60만 원, 한 사람당 15만 원이었습니다.
숙소는 출발 7일 전부터 환불이 안 되는 조건이었고, 네 사람 모두 그 조건을 알고 예약에 동의했습니다. 피고가 빠진 것은 출발 3일 전이었습니다.
결국 남은 세 사람이 20만 원씩 냈습니다. 피고가 빠진 15만 원을 세 친구가 5만 원씩 나눠 떠안은 것입니다.', '원고 측 변호인입니다.
숙소는 출발 7일 전부터 환불이 안 되는 조건이었고, 네 사람 모두 그 조건을 알고 예약에 동의했습니다.
결국 남은 세 사람이 20만 원씩 냈습니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -3120 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 0 MINUTE)),
  (38, 'D', 1, '피고 측 변호인입니다. 피고는 출발 3일 전 회사에서 갑자기 부산 출장 지시를 받았습니다. 직장인에게 출장 지시는 거절할 수 있는 선택지가 아닙니다.
피고는 지시를 받은 그날 바로 단톡방에 알렸습니다. 여행을 가기 싫어서 빠진 것이 아니라, 가고 싶었지만 갈 수 없게 된 것입니다.
그리고 친구들은 4인실을 셋이서 넓게 썼습니다. 피고의 빈자리가 친구들에게 아무 의미도 없었던 것은 아닙니다.', '피고 측 변호인입니다.
피고는 지시를 받은 그날 바로 단톡방에 알렸습니다.
그리고 친구들은 4인실을 셋이서 넓게 썼습니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -3120 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 6 MINUTE)),
  (38, 'P', 2, '피고 측은 출장이 어쩔 수 없는 사정이었다고 합니다. 원고도 그 점은 의심하지 않습니다. 그러나 어쩔 수 없는 사정이었다는 것과 그 비용을 누가 내느냐는 다른 문제입니다.
원고와 친구들에게도 출장은 어쩔 수 없는 일이었습니다. 그들이 피고의 출장을 막을 수 없었던 것처럼, 숙소비 환불도 막을 수 없었습니다.
민법 제2조는 권리의 행사와 의무의 이행을 신의에 따라 성실히 하라고 정합니다. 함께 예약한 약속에서 빠진 사람이 자기 몫을 내는 것이 신의입니다.', '피고 측은 출장이 어쩔 수 없는 사정이었다고 합니다.
원고와 친구들에게도 출장은 어쩔 수 없는 일이었습니다.
민법 제2조는 권리의 행사와 의무의 이행을 신의에 따라 성실히 하라고 정합니다.', '[{"type":"LAW","ref":"민법 제2조","title":"신의성실","plain":"권리를 행사하거나 의무를 다할 때는 상대를 배려하며 성실하게 해야 하고, 권리를 지나치게 휘둘러서는 안 됩니다.","text":"제2조(신의성실) ①권리의 행사와 의무의 이행은 신의에 좇아 성실히 하여야 한다. ②권리는 남용하지 못한다.","url":"https://www.law.go.kr/법령/민법/제2조"}]', NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -3120 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 24 MINUTE)),
  (38, 'D', 2, '원고 측은 신의를 말합니다. 그렇다면 친구 사이의 신의는 갑자기 출장이 잡힌 친구에게 15만 원 전부를 요구하는 것일까요.
넷이 함께 정한 여행이었고, 그 여행이 어그러질 위험도 넷이 함께 졌다고 볼 수 있습니다. 피고 혼자 그 위험을 다 떠안는 것은 공평하지 않습니다.
피고는 자기 몫을 하나도 내지 않겠다는 것이 아닙니다. 빈자리를 넓게 쓴 친구들과 손해를 나누자는 것입니다.', '원고 측은 신의를 말합니다.
넷이 함께 정한 여행이었고, 그 여행이 어그러질 위험도 넷이 함께 졌다고 볼 수 있습니다.
피고는 자기 몫을 하나도 내지 않겠다는 것이 아닙니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -3120 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 30 MINUTE)),
  (38, 'P', 3, '최종변론입니다. 원고는 피고가 일부러 빠진 것이 아니라는 것을 압니다. 그래서 이 재판을 하면서도 마음이 편하지 않았습니다.
그러나 숙소비는 네 사람이 함께 정한 금액이고, 피고가 빠져도 줄어들지 않았습니다. 넓게 쓴 방은 친구들이 원한 것이 아니라 어쩔 수 없이 생긴 것입니다.
원고는 15만 원 전부가 아니라도 좋습니다. 다만 피고가 "미안해, 내 몫은 낼게"라고 먼저 말해 주기를 바랐습니다.', '최종변론입니다.
그러나 숙소비는 네 사람이 함께 정한 금액이고, 피고가 빠져도 줄어들지 않았습니다.
원고는 15만 원 전부가 아니라도 좋습니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -3120 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 48 MINUTE)),
  (38, 'D', 3, '피고 측 최종변론입니다. 피고는 그 말을 먼저 하지 못한 것을 미안하게 생각합니다. 출장 준비에 정신이 없어서 친구들이 대신 낸 돈까지 챙기지 못했습니다.
피고는 자기 몫의 절반을 내겠습니다. 나머지 절반은 넓게 쓴 방과 함께, 넷이 함께 진 위험으로 봐 주시기를 바랍니다.
다음 여행 숙소는 피고가 먼저 알아보고, 예약도 피고가 하겠습니다.', '피고 측 최종변론입니다.
피고는 자기 몫의 절반을 내겠습니다.
다음 여행 숙소는 피고가 먼저 알아보고, 예약도 피고가 하겠습니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -3120 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 54 MINUTE)),
  (39, 'P', 1, '원고 측 변호인입니다. 원고가 바라는 것은 대단한 것이 아닙니다. 헤어진 사람의 이름이 뜨는 계정에서 나와 달라는 것입니다.
피고는 연락도 안 하고 돈도 안 낸다고 합니다. 그러나 계정 주인은 언제든 시청 기록을 볼 수 있고, 피고가 무엇을 보는지, 언제 보는지가 전 애인에게 그대로 남습니다.
원고는 피고의 마음을 의심하는 것이 아닙니다. 다만 매번 그 이름을 눌러야 하는 화면 앞에서, 원고가 불편한 것은 당연합니다.', '원고 측 변호인입니다.
피고는 연락도 안 하고 돈도 안 낸다고 합니다.
원고는 피고의 마음을 의심하는 것이 아닙니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -3000 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 0 MINUTE)),
  (39, 'D', 1, '피고 측 변호인입니다. 피고에게 그 계정은 추억이 아니라 그냥 무료로 쓰는 영상 서비스입니다.
피고는 헤어진 뒤 1년 넘게 전 애인과 연락한 적이 없습니다. 계정 정리 이야기를 하지 않은 것은 다시 연락하기 싫어서였습니다. 계정을 정리하려면 오히려 전 애인에게 먼저 연락해야 합니다.
피고가 원고를 덜 사랑해서 계정을 쓰는 것이 아닙니다. 이 문제를 감정의 증거로 보는 것은 지나칩니다.', '피고 측 변호인입니다.
피고는 헤어진 뒤 1년 넘게 전 애인과 연락한 적이 없습니다.
피고가 원고를 덜 사랑해서 계정을 쓰는 것이 아닙니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -3000 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 6 MINUTE)),
  (39, 'P', 2, '피고 측은 "계정을 정리하려면 오히려 연락해야 한다"고 합니다. 그렇지 않습니다. 피고가 그냥 로그아웃하고 새로 가입하면 됩니다. 연락은 필요 없습니다.
피고가 실제로 꺼린 것은 연락이 아니라, 진술서에 적힌 대로 "매달 나가는 돈"입니다. 그렇다면 이 사건은 감정 문제가 아니라 1만 원대 구독료 문제입니다.
원고는 그 구독료를 반씩 내자고 제안할 수 있습니다. 1년 넘게 남의 이름으로 공짜로 보던 영상을 이제 둘의 이름으로 보자는 것입니다.', '피고 측은 "계정을 정리하려면 오히려 연락해야 한다"고 합니다.
피고가 실제로 꺼린 것은 연락이 아니라, 진술서에 적힌 대로 "매달 나가는 돈"입니다.
원고는 그 구독료를 반씩 내자고 제안할 수 있습니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -3000 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 24 MINUTE)),
  (39, 'D', 2, '원고 측이 구독료 반반을 제안한 것은 고맙게 생각합니다. 다만 피고가 하고 싶은 말은, 이 일이 "정리를 안 하면 마음이 남은 것"으로 해석되는 게 억울하다는 것입니다.
피고는 시청 기록 이야기는 미처 생각하지 못했다고 인정합니다. 원고가 그 부분이 불편했다면 충분히 이해합니다.
그러나 원고의 진술서를 보면 원고가 처음 화가 난 것은 화면에 뜬 "이름"이었습니다. 이름이 문제였다면, 피고에게 먼저 차분히 말해 줬어도 됐습니다.', '원고 측이 구독료 반반을 제안한 것은 고맙게 생각합니다.
피고는 시청 기록 이야기는 미처 생각하지 못했다고 인정합니다.
그러나 원고의 진술서를 보면 원고가 처음 화가 난 것은 화면에 뜬 "이름"이었습니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -3000 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 30 MINUTE)),
  (39, 'P', 3, '최종변론입니다. 피고 측도 시청 기록 문제를 인정했고, 원고는 구독료를 나누자고 했습니다. 이제 남은 것은 결정뿐입니다.
원고가 이 일로 상처받은 것은 계정 그 자체가 아니라, "그게 뭐가 문제냐"는 피고의 첫 반응이었습니다. 연인의 불편함을 먼저 묻기보다 이상한 사람 취급을 했기 때문입니다.
이 판결이 계정 하나를 정리하는 것으로 끝나지 않고, 서로 불편한 것을 말할 때 "그럴 수 있겠다"부터 시작하는 계기가 되기를 바랍니다.', '최종변론입니다.
원고가 이 일로 상처받은 것은 계정 그 자체가 아니라, "그게 뭐가 문제냐"는 피고의 첫 반응이었습니다.
이 판결이 계정 하나를 정리하는 것으로 끝나지 않고, 서로 불편한 것을 말할 때 "그럴 수 있겠다"부터 시작하는 계기가 되기를 바랍니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -3000 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 48 MINUTE)),
  (39, 'D', 3, '피고 측 최종변론입니다. 피고는 원고의 말대로 첫 반응이 날카로웠다는 것을 받아들입니다.
피고는 이번 주 안에 계정에서 나오고 둘이 함께 쓸 계정을 새로 만드는 데 동의합니다. 다만 그것은 판결이 시켜서가 아니라, 원고가 불편해한다는 것을 이제 알았기 때문입니다.
배심원 여러분께는, 피고가 마음이 남아서 버틴 것이 아니라 귀찮음과 돈 때문에 미뤘던 것이라는 점만 전하고 싶습니다.', '피고 측 최종변론입니다.
피고는 이번 주 안에 계정에서 나오고 둘이 함께 쓸 계정을 새로 만드는 데 동의합니다.
배심원 여러분께는, 피고가 마음이 남아서 버틴 것이 아니라 귀찮음과 돈 때문에 미뤘던 것이라는 점만 전하고 싶습니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -3000 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 54 MINUTE)),
  (40, 'P', 1, '원고 측 변호인입니다. 원고는 이직 소식을 단 한 사람, 가장 친한 친구인 피고에게만 먼저 알렸습니다. 그것은 축하받고 싶어서이기도 하지만, 그만큼 피고를 믿었기 때문입니다.
그런데 다음 날 아침, 그 소식은 23명이 있는 동창 단톡방에 올라갔습니다. 그 단톡방에는 원고가 지금 다니는 회사 동료와 가까운 동창도 있었습니다.
원고는 아직 회사에 퇴사 의사를 밝히기 전이었습니다. 원고의 소식이 원고보다 먼저 원고의 회사에 닿을 수도 있었습니다.', '원고 측 변호인입니다.
그런데 다음 날 아침, 그 소식은 23명이 있는 동창 단톡방에 올라갔습니다.
원고는 아직 회사에 퇴사 의사를 밝히기 전이었습니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -1500 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 0 MINUTE)),
  (40, 'D', 1, '피고 측 변호인입니다. 피고는 원고의 소식을 퍼뜨린 것이 아니라, 친구들에게 축하받게 해 주고 싶었습니다. 이직은 나쁜 소식이 아니라 축하할 일입니다.
원고는 전화로 이야기할 때 "아직 비밀"이라는 말을 하지 않았습니다. 피고는 원고가 회사에 아직 말하지 않았다는 사정도 몰랐습니다.
피고의 행동에는 악의가 전혀 없었습니다. 친구의 좋은 소식을 함께 기뻐한 것이 잘못이라고 하기는 어렵습니다.', '피고 측 변호인입니다.
원고는 전화로 이야기할 때 "아직 비밀"이라는 말을 하지 않았습니다.
피고의 행동에는 악의가 전혀 없었습니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -1500 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 6 MINUTE)),
  (40, 'P', 2, '피고 측은 원고가 "비밀로 해 달라"고 하지 않았다고 합니다. 그런데 원고가 그 소식을 23명이 아니라 단 한 사람에게만 말했다는 것 자체가 신호였습니다.
좋은 소식이라도, 그 소식을 언제 누구에게 어떻게 알릴지는 소식의 주인이 정합니다. 이직은 특히 회사, 동료, 연봉처럼 여러 사정이 얽혀 있어 알리는 순서가 중요한 소식입니다.
피고가 단톡방에 올리기 전 "이거 다들한테 말해도 돼?"라고 한 줄만 물었다면, 원고는 "회사에 말하고 나서 하자"고 답했을 것입니다.', '피고 측은 원고가 "비밀로 해 달라"고 하지 않았다고 합니다.
좋은 소식이라도, 그 소식을 언제 누구에게 어떻게 알릴지는 소식의 주인이 정합니다.
피고가 단톡방에 올리기 전 "이거 다들한테 말해도 돼?"라고 한 줄만 물었다면, 원고는 "회사에 말하고 나서 하자"고 답했을 것입니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -1500 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 24 MINUTE)),
  (40, 'D', 2, '원고 측 말대로, 피고도 돌아보면 한 줄 물어보는 것이 맞았습니다. 피고는 그 점을 인정합니다.
다만 피고는 이 일로 원고가 회사에서 실제로 곤란해진 일은 없었다는 점을 말씀드리고 싶습니다. 단톡방의 그 동료는 원고에게 따로 축하 메시지를 보냈을 뿐, 회사에 말하지 않았습니다.
피고는 원고를 곤란하게 만들 뻔했다는 것을 알고 많이 미안해하고 있습니다. 그래도 그 마음의 출발이 축하였다는 것만은 봐 주시기 바랍니다.', '원고 측 말대로, 피고도 돌아보면 한 줄 물어보는 것이 맞았습니다.
다만 피고는 이 일로 원고가 회사에서 실제로 곤란해진 일은 없었다는 점을 말씀드리고 싶습니다.
피고는 원고를 곤란하게 만들 뻔했다는 것을 알고 많이 미안해하고 있습니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -1500 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 30 MINUTE)),
  (40, 'P', 3, '최종변론입니다. 다행히 회사에서 곤란한 일은 없었습니다. 그러나 원고가 그날 하루 동안 느낀 불안은 실제였습니다.
원고는 피고의 축하하는 마음을 의심하지 않습니다. 원고가 바라는 것은 앞으로 원고의 소식을, 그것이 아무리 좋은 소식이라도 원고에게 먼저 묻고 알려 달라는 약속입니다.
좋은 친구는 기쁜 소식을 함께 기뻐하는 사람이기도 하지만, 그 소식을 지켜 주는 사람이기도 합니다.', '최종변론입니다.
원고는 피고의 축하하는 마음을 의심하지 않습니다.
좋은 친구는 기쁜 소식을 함께 기뻐하는 사람이기도 하지만, 그 소식을 지켜 주는 사람이기도 합니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -1500 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 48 MINUTE)),
  (40, 'D', 3, '피고 측 최종변론입니다. 피고는 원고의 마지막 말에 동의합니다. 앞으로 원고의 소식은 원고에게 먼저 묻겠습니다.
피고가 바라는 것은, 이 일로 원고가 다음 좋은 소식을 피고에게 가장 먼저 말하지 않게 되는 것만은 피하고 싶다는 것입니다.
배심원 여러분께서 축하의 마음과 서툰 방식을 나누어 판단해 주시길 바랍니다.', '피고 측 최종변론입니다.
피고가 바라는 것은, 이 일로 원고가 다음 좋은 소식을 피고에게 가장 먼저 말하지 않게 되는 것만은 피하고 싶다는 것입니다.
배심원 여러분께서 축하의 마음과 서툰 방식을 나누어 판단해 주시길 바랍니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -1500 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 54 MINUTE)),
  (41, 'P', 1, '원고 측 변호인입니다. 민법 제554조는 증여를 "주겠다는 의사"와 "받겠다는 승낙"이 만나 이루어지는 것으로 정합니다. 무엇을 줄지는 주는 사람이 정하는 것이 원칙입니다.
원고와 친구들은 무선 이어폰을 고르며 생일자를 떠올렸습니다. 그런데 생일자는 그 과정을 "고생"이라 부르며 계좌번호를 내밀었습니다.
원고는 피고가 노트북 수리비가 필요한 사정을 몰랐습니다. 그 사정을 알았다면 이야기는 달라졌을 것입니다. 원고가 서운한 것은 사정을 말하지 않고 현금만 요구했다는 점입니다.', '원고 측 변호인입니다.
원고와 친구들은 무선 이어폰을 고르며 생일자를 떠올렸습니다.
원고는 피고가 노트북 수리비가 필요한 사정을 몰랐습니다.', '[{"type":"LAW","ref":"민법 제554조","title":"증여의 의의","plain":"선물(증여)은 주겠다는 뜻과 받겠다는 뜻이 만나면 성립하고, 대가를 바라지 않는 것이 원칙입니다.","text":"제554조(증여의 의의) 증여는 당사자 일방이 무상으로 재산을 상대방에 수여하는 의사를 표시하고 상대방이 이를 승낙함으로써 그 효력이 생긴다.","url":"https://www.law.go.kr/법령/민법/제554조"}]', NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -180 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 0 MINUTE)),
  (41, 'D', 1, '피고 측 변호인입니다. 피고는 작년에 받은 선물 세 개 중 두 개를 거의 쓰지 못했습니다. 친구들의 돈과 시간이 서랍 속에서 잠든 것입니다.
피고는 이번 달 노트북 수리비가 급했습니다. 친구들이 모아 준 돈으로 노트북을 고친다면, 그것은 1년 내내 친구들을 떠올리게 하는 선물이 됩니다.
선물의 목적은 받는 사람이 기뻐하는 것입니다. 피고는 무엇이 자기를 가장 기쁘게 하는지 솔직하게 말했을 뿐입니다.', '피고 측 변호인입니다.
피고는 이번 달 노트북 수리비가 급했습니다.
선물의 목적은 받는 사람이 기뻐하는 것입니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -180 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 6 MINUTE)),
  (41, 'P', 2, '피고 측은 노트북 수리비 사정을 말합니다. 바로 그 사정을 처음부터 단톡방에 말했다면, 원고를 포함한 친구들은 기꺼이 "노트북 수리 기금"이라고 이름 붙여 돈을 모았을 것입니다.
피고가 한 말은 "필요한 거 내가 살게, 그냥 현금으로"였습니다. 받는 사람이 무엇을 받을지 정해 버리면, 주는 사람에게 남는 것은 송금 버튼뿐입니다.
또 작년 선물을 쓰지 않았다는 이야기는 친구들 앞에서 해서는 안 되는 말이었습니다. 그 선물을 고른 사람이 지금 이 단톡방에 있습니다.', '피고 측은 노트북 수리비 사정을 말합니다.
피고가 한 말은 "필요한 거 내가 살게, 그냥 현금으로"였습니다.
또 작년 선물을 쓰지 않았다는 이야기는 친구들 앞에서 해서는 안 되는 말이었습니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -180 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 24 MINUTE)),
  (41, 'D', 2, '원고 측은 "사정을 말했으면 달랐을 것"이라고 합니다. 피고도 그 점은 돌아보고 있습니다. 노트북 이야기를 하면 친구들이 부담을 느낄까 봐 말하지 않았던 것입니다.
작년 선물 이야기는 피고가 이번 재판에서 사정을 설명하려다 나온 것이지, 단톡방에서 한 말이 아닙니다. 그 점은 바로잡고 싶습니다.
피고는 친구들이 고른 선물을 무시하는 것이 아니라, 친구들의 돈이 정말 필요한 곳에 쓰이길 바란 것입니다.', '원고 측은 "사정을 말했으면 달랐을 것"이라고 합니다.
작년 선물 이야기는 피고가 이번 재판에서 사정을 설명하려다 나온 것이지, 단톡방에서 한 말이 아닙니다.
피고는 친구들이 고른 선물을 무시하는 것이 아니라, 친구들의 돈이 정말 필요한 곳에 쓰이길 바란 것입니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -180 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 30 MINUTE)),
  (41, 'P', 3, '최종변론입니다. 원고 측은 피고의 사정을 이제 이해합니다. 그래서 원고는 한 가지 절충안을 제안합니다.
모은 돈의 대부분은 피고의 노트북 수리에 보태되, 그 돈은 "생일 선물"이라는 이름으로 친구들이 직접 수리점에 함께 가거나, 적어도 생일 카드 한 장과 함께 건네는 것입니다.
송금과 선물의 차이는 금액이 아니라 마음을 전하는 방식입니다. 원고는 그 방식을 지키고 싶습니다.', '최종변론입니다.
모은 돈의 대부분은 피고의 노트북 수리에 보태되, 그 돈은 "생일 선물"이라는 이름으로 친구들이 직접 수리점에 함께 가거나, 적어도 생일 카드 한 장과 함께 건네는 것입니다.
송금과 선물의 차이는 금액이 아니라 마음을 전하는 방식입니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -180 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 48 MINUTE)),
  (41, 'D', 3, '피고 측 최종변론입니다. 원고의 절충안을 피고는 고맙게 받아들입니다. 생일 카드와 함께라면 피고에게도 더 의미 있는 선물이 될 것입니다.
피고가 바랐던 것은 돈 자체가 아니라, 친구들의 마음이 쓸모 있게 남는 것이었습니다. 그 바람과 원고의 서운함이 이렇게 만날 수 있어 다행입니다.
다음부터 피고는 받고 싶은 것이 있으면, 이유와 함께 먼저 말하겠습니다.', '피고 측 최종변론입니다.
피고가 바랐던 것은 돈 자체가 아니라, 친구들의 마음이 쓸모 있게 남는 것이었습니다.
다음부터 피고는 받고 싶은 것이 있으면, 이유와 함께 먼저 말하겠습니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -180 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 54 MINUTE)),
  (42, 'P', 1, '원고 측 변호인입니다. 원고는 2년 동안 거의 매일 아침저녁으로 고양이에게 밥을 주고 화장실을 치웠습니다. 피고가 야근으로 밤 11시 넘어 들어오는 동안, 고양이 곁에 있던 사람은 원고였습니다.
고양이는 지금도 밤마다 원고의 방에서 잡니다. 고양이에게 누가 가족인지는 고양이가 이미 보여 주고 있습니다.
원고는 고양이를 소유물로 다투려는 것이 아닙니다. 고양이가 가장 편하게 지낼 곳이 어디인지 봐 달라는 것입니다.', '원고 측 변호인입니다.
고양이는 지금도 밤마다 원고의 방에서 잡니다.
원고는 고양이를 소유물로 다투려는 것이 아닙니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -90 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 0 MINUTE)),
  (42, 'D', 1, '피고 측 변호인입니다. 피고는 2년 전 보호소에서 직접 입양 절차를 밟았고, 입양 서류와 동물 등록에 피고의 이름이 올라 있습니다.
피고는 2년 동안 사료와 모래, 예방접종과 중성화 수술을 포함해 약 180만 원을 혼자 냈습니다. 평일에는 야근이 잦았지만, 주말에는 피고가 돌보고 병원에도 직접 데려갔습니다.
민법 제211조는 소유자가 그 소유물을 사용, 수익, 처분할 권리가 있다고 정합니다. 법은 아직 동물을 물건으로 보고 있고, 이 고양이의 주인은 피고입니다.', '피고 측 변호인입니다.
피고는 2년 동안 사료와 모래, 예방접종과 중성화 수술을 포함해 약 180만 원을 혼자 냈습니다.
민법 제211조는 소유자가 그 소유물을 사용, 수익, 처분할 권리가 있다고 정합니다.', '[{"type":"LAW","ref":"민법 제211조","title":"소유권의 내용","plain":"내 물건은 법이 허락하는 범위에서 내 마음대로 쓰고, 빌려주고, 처분할 수 있습니다.","text":"제211조(소유권의 내용) 소유자는 법률의 범위내에서 그 소유물을 사용, 수익, 처분할 권리가 있다.","url":"https://www.law.go.kr/법령/민법/제211조"}]', NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -90 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 6 MINUTE)),
  (42, 'P', 2, '피고 측은 법이 동물을 물건으로 본다고 합니다. 그러나 고양이는 서류가 아니라 사람과의 관계 속에서 삽니다. 2년 동안 매일 밥을 준 사람과 갑자기 떨어지는 것은 고양이에게도 큰 변화입니다.
피고가 돈을 낸 것은 원고도 인정합니다. 그러나 원고가 매일 쓴 시간도 값으로 따지면 결코 적지 않습니다. 하루 30분씩 2년이면 365시간이 넘습니다.
원고는 피고가 낸 돈의 일부를 돌려줄 생각도 있습니다. 고양이와 함께할 수 있다면 그 정도는 감수하겠습니다.', '피고 측은 법이 동물을 물건으로 본다고 합니다.
피고가 돈을 낸 것은 원고도 인정합니다.
원고는 피고가 낸 돈의 일부를 돌려줄 생각도 있습니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -90 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 24 MINUTE)),
  (42, 'D', 2, '원고 측은 시간의 값을 말합니다. 피고는 원고가 쓴 시간에 진심으로 고마워하고 있습니다. 그러나 그 시간은 함께 사는 룸메이트로서 나눠 맡은 일이었고, 피고는 그 대신 모든 비용을 냈습니다.
고양이가 원고의 방에서 잔다는 것도, 피고가 늦게 들어오는 동안의 습관일 수 있습니다. 주말마다 피고의 무릎에 올라오는 것도 같은 고양이입니다.
피고는 입양할 때 이 고양이를 평생 책임지겠다고 보호소에 약속했습니다. 그 약속을 지키는 것이 피고의 몫입니다.', '원고 측은 시간의 값을 말합니다.
고양이가 원고의 방에서 잔다는 것도, 피고가 늦게 들어오는 동안의 습관일 수 있습니다.
피고는 입양할 때 이 고양이를 평생 책임지겠다고 보호소에 약속했습니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -90 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 30 MINUTE)),
  (42, 'P', 3, '최종변론입니다. 원고는 피고가 보호소와 한 약속의 무게를 압니다. 그래서 원고는 마지막으로 하나만 부탁하고 싶습니다.
고양이가 누구와 살게 되든, 다른 한 사람이 고양이를 만날 수 있게 해 주십시오. 2년 동안 함께 산 세 식구가 하루아침에 남이 되지 않게 해 주십시오.
원고에게 이 고양이는 룸메이트의 고양이가 아니라 원고의 가족이었습니다.', '최종변론입니다.
고양이가 누구와 살게 되든, 다른 한 사람이 고양이를 만날 수 있게 해 주십시오.
원고에게 이 고양이는 룸메이트의 고양이가 아니라 원고의 가족이었습니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -90 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 48 MINUTE)),
  (42, 'D', 3, '피고 측 최종변론입니다. 피고는 원고의 마지막 부탁을 기꺼이 받아들입니다. 원고가 없었다면 고양이가 이렇게 건강하게 자라지 못했을 것입니다.
피고는 고양이를 데려가되, 원고가 언제든 고양이를 보러 올 수 있게 하겠습니다. 피고가 출장이나 여행을 갈 때는 가장 먼저 원고에게 돌봄을 부탁하겠습니다.
고양이에게 가족이 둘이라는 것은, 다툴 일이 아니라 고마운 일입니다.', '피고 측 최종변론입니다.
피고는 고양이를 데려가되, 원고가 언제든 고양이를 보러 올 수 있게 하겠습니다.
고양이에게 가족이 둘이라는 것은, 다툴 일이 아니라 고마운 일입니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -90 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 54 MINUTE)),
  (43, 'P', 1, '원고 측 변호인입니다. 당첨된 번호 여섯 개는 원고의 생일과 휴대폰 번호 뒷자리를 섞어 원고가 직접 만든 것입니다. 원고가 그 번호를 부르지 않았다면 이 당첨은 없었습니다.
복권에서 가장 중요한 것은 번호입니다. 5천 원은 누구나 낼 수 있지만, 당첨 번호는 원고만이 불러 줄 수 있었습니다.
원고는 당첨금 전부가 아니라 절반을 바랍니다. 번호를 낸 사람과 돈을 낸 사람이 반씩 나누는 것이 공평하다고 생각합니다.', '원고 측 변호인입니다.
복권에서 가장 중요한 것은 번호입니다.
원고는 당첨금 전부가 아니라 절반을 바랍니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 1200 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 0 MINUTE)),
  (43, 'D', 1, '피고 측 변호인입니다. 피고가 "번호 뭐 할까?"라고 묻자, 원고는 장난스럽게 번호를 불러 주었습니다. 그때 당첨금을 나누자는 이야기는 한마디도 없었습니다.
복권값 5천 원은 피고가 냈고, 판매점에 가서 산 것도 피고입니다. 당첨되지 않았다면 5천 원은 그대로 피고의 손해였습니다.
민법 제703조는 둘 이상이 서로 출자해 공동사업을 하기로 약정해야 조합이 생긴다고 정합니다. 두 사람은 함께 복권을 사기로 약속한 적이 없습니다.', '피고 측 변호인입니다.
복권값 5천 원은 피고가 냈고, 판매점에 가서 산 것도 피고입니다.
민법 제703조는 둘 이상이 서로 출자해 공동사업을 하기로 약정해야 조합이 생긴다고 정합니다.', '[{"type":"LAW","ref":"민법 제703조","title":"조합의 의의","plain":"둘 이상이 함께 사업을 하기로 약속하고 돈이나 노력을 내야 동업 관계가 생깁니다.","text":"제703조(조합의 의의) ①조합은 2인 이상이 상호출자하여 공동사업을 경영할 것을 약정함으로써 그 효력이 생긴다. ②전항의 출자는 금전 기타 재산 또는 노무로 할 수 있다.","url":"https://www.law.go.kr/법령/민법/제703조"}]', NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 1200 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 6 MINUTE)),
  (43, 'P', 2, '피고 측은 약속이 없었다고 합니다. 그러나 같은 조항은 출자가 금전뿐 아니라 노무로도 할 수 있다고 정합니다. 원고가 낸 것은 번호라는 노력이었습니다.
피고가 당첨 다음 날 고맙다며 커피를 산 것도, 피고 스스로 원고의 번호가 당첨에 기여했다는 것을 알았기 때문입니다.
150만 원의 행운이 원고의 번호에서 나왔다면, 커피 한 잔보다는 큰 몫이 원고에게 돌아가는 것이 맞습니다.', '피고 측은 약속이 없었다고 합니다.
피고가 당첨 다음 날 고맙다며 커피를 산 것도, 피고 스스로 원고의 번호가 당첨에 기여했다는 것을 알았기 때문입니다.
150만 원의 행운이 원고의 번호에서 나왔다면, 커피 한 잔보다는 큰 몫이 원고에게 돌아가는 것이 맞습니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 1200 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 24 MINUTE)),
  (43, 'D', 2, '원고 측은 번호가 노무 출자라고 합니다. 그러나 출자가 되려면 먼저 "함께 사업을 하자"는 약정이 있어야 합니다. 원고는 그저 장난처럼 번호를 불러 주었을 뿐, 함께 복권을 사자고 하지 않았습니다.
만약 그 번호가 꽝이었다면 원고는 5천 원의 절반을 냈을까요. 위험을 나누지 않은 사람이 이익만 나누자고 하는 것은 공평하지 않습니다.
피고가 커피를 산 것은 고마움이지, 당첨금에 대한 원고의 권리를 인정한 것이 아닙니다.', '원고 측은 번호가 노무 출자라고 합니다.
만약 그 번호가 꽝이었다면 원고는 5천 원의 절반을 냈을까요.
피고가 커피를 산 것은 고마움이지, 당첨금에 대한 원고의 권리를 인정한 것이 아닙니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 1200 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 30 MINUTE)),
  (43, 'P', 3, '최종변론입니다. 원고는 법적으로 동업이 아니었다는 피고 측의 말을 이해합니다. 그러나 이 사건은 법보다 운과 마음의 문제입니다.
같은 사무실에서 매일 보는 동기가 원고의 번호로 150만 원을 받았습니다. 원고가 바란 것은 그 행운을 조금 함께 기뻐하는 것이었고, 커피 한 잔은 그 행운에 비해 너무 작았습니다.
원고는 75만 원이 아니라도 좋습니다. 다만 행운을 준 사람에게 조금 더 마음을 써 주기를 바랍니다.', '최종변론입니다.
같은 사무실에서 매일 보는 동기가 원고의 번호로 150만 원을 받았습니다.
원고는 75만 원이 아니라도 좋습니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 1200 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 48 MINUTE)),
  (43, 'D', 3, '피고 측 최종변론입니다. 피고는 원고의 번호 덕분에 당첨된 것을 고맙게 생각합니다. 커피 한 잔이 부족했다면, 피고는 기꺼이 더 큰 마음을 전하겠습니다.
피고는 원고와 팀 동기들에게 저녁을 사겠습니다. 다만 그것은 당첨금을 나눌 의무가 있어서가 아니라, 행운을 함께 기뻐하고 싶어서입니다.
이 판결이 "말로 불러 준 번호에도 지분이 있다"는 기준이 되지 않기를 바랍니다.', '피고 측 최종변론입니다.
피고는 원고와 팀 동기들에게 저녁을 사겠습니다.
이 판결이 "말로 불러 준 번호에도 지분이 있다"는 기준이 되지 않기를 바랍니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 1200 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 54 MINUTE)),
  (44, 'P', 1, '원고 측 변호인입니다. 원고는 4년 동안 매달 9만 5천 원이 넘는 돈을 부모님 통신비로 냈습니다. 4년이면 450만 원이 넘습니다.
원고는 처음에 휴대폰을 바꿔 드리며 잠깐 낼 생각이었지만, 자동이체가 걸린 채 시간이 흘렀습니다. 원고는 언니에게 말을 꺼낼 타이밍을 계속 놓쳤습니다.
원고가 바라는 것은 앞으로 이 비용을 나눠 내는 것입니다. 지난 4년치를 돌려 달라는 것이 아닙니다.', '원고 측 변호인입니다.
원고는 처음에 휴대폰을 바꿔 드리며 잠깐 낼 생각이었지만, 자동이체가 걸린 채 시간이 흘렀습니다.
원고가 바라는 것은 앞으로 이 비용을 나눠 내는 것입니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 1320 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 0 MINUTE)),
  (44, 'D', 1, '피고 측 변호인입니다. 피고는 원고가 앞으로 나눠 내자는 제안에 동의합니다. 피고도 사정을 알았다면 처음부터 나눠 냈을 것입니다.
다만 피고가 서운했던 것은, 명절에 그 이야기가 나왔을 때 마치 피고가 4년 동안 무심했던 것처럼 비친 점입니다. 피고는 부모님 생신과 명절마다 용돈과 선물을 따로 챙겨 왔습니다.
피고가 "알아서 물어봤어야 해?"라고 한 것은 억울함에서 나온 말이었습니다. 말하지 않은 일을 모른 것은 피고의 잘못이 아닙니다.', '피고 측 변호인입니다.
다만 피고가 서운했던 것은, 명절에 그 이야기가 나왔을 때 마치 피고가 4년 동안 무심했던 것처럼 비친 점입니다.
피고가 "알아서 물어봤어야 해?"라고 한 것은 억울함에서 나온 말이었습니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 1320 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 6 MINUTE)),
  (44, 'P', 2, '피고 측은 말하지 않은 일을 몰랐을 뿐이라고 합니다. 그 말은 맞습니다. 원고도 언니를 무심하다고 탓하려던 것이 아닙니다.
원고가 아쉬운 것은 명절에 이 이야기가 나왔을 때 언니의 첫마디가 "고생했다"가 아니라 "왜 말을 안 했어"였다는 점입니다. 원고는 4년 동안 혼자 낸 것을 그 순간 처음으로 인정받고 싶었습니다.
원고는 앞으로 나눠 내는 방법으로 언니와 원고가 반씩, 매달 4만 7천 원 정도를 내는 것을 제안합니다.', '피고 측은 말하지 않은 일을 몰랐을 뿐이라고 합니다.
원고가 아쉬운 것은 명절에 이 이야기가 나왔을 때 언니의 첫마디가 "고생했다"가 아니라 "왜 말을 안 했어"였다는 점입니다.
원고는 앞으로 나눠 내는 방법으로 언니와 원고가 반씩, 매달 4만 7천 원 정도를 내는 것을 제안합니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 1320 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 24 MINUTE)),
  (44, 'D', 2, '원고 측의 말을 들으니 피고도 그날 첫마디가 날카로웠다는 것을 압니다. 피고는 동생이 4년 동안 혼자 냈다는 것을 듣고 미안함과 당황함이 섞여서 그렇게 말했습니다.
피고는 반반 제안을 받아들입니다. 그리고 지난 4년치를 돌려줄 의무는 없다고 보지만, 동생의 수고를 생각해 이번 부모님 생신 선물은 피고가 혼자 준비하겠다고 합니다.
앞으로 부모님께 정기적으로 나가는 돈은 남매가 단톡방에서 함께 정리하자고 제안합니다.', '원고 측의 말을 들으니 피고도 그날 첫마디가 날카로웠다는 것을 압니다.
피고는 반반 제안을 받아들입니다.
앞으로 부모님께 정기적으로 나가는 돈은 남매가 단톡방에서 함께 정리하자고 제안합니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 1320 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 30 MINUTE)),
  (44, 'P', 3, '최종변론입니다. 피고 측이 반반과 생신 선물, 그리고 앞으로의 정리 방법까지 제안했습니다. 원고는 그 제안에 고마워합니다.
원고도 말하지 않은 것이 이 일을 키웠다는 것을 압니다. 원고가 처음부터 "이거 같이 내자"고 했다면 4년 동안 서운함이 쌓일 일도 없었습니다.
원고는 앞으로 부모님께 드는 돈을 남매가 함께 보는 표를 만들겠습니다.', '최종변론입니다.
원고도 말하지 않은 것이 이 일을 키웠다는 것을 압니다.
원고는 앞으로 부모님께 드는 돈을 남매가 함께 보는 표를 만들겠습니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 1320 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 48 MINUTE)),
  (44, 'D', 3, '피고 측 최종변론입니다. 피고는 동생에게 4년 동안 고생했다는 말을 이제야 하고 싶습니다.
이 사건은 누가 잘못했느냐보다, 가족 사이에도 돈 이야기는 일찍 꺼내야 한다는 것을 보여줍니다. 피고와 원고 모두 그 점을 배웠습니다.
배심원 여러분, 앞으로를 위한 판결을 부탁드립니다.', '피고 측 최종변론입니다.
이 사건은 누가 잘못했느냐보다, 가족 사이에도 돈 이야기는 일찍 꺼내야 한다는 것을 보여줍니다.
배심원 여러분, 앞으로를 위한 판결을 부탁드립니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 1320 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 54 MINUTE)),
  (45, 'P', 1, '원고 측 변호인입니다. 푸딩에는 원고의 이름이 붙어 있었습니다. 이름을 붙이는 것은 "이건 내 것이니 손대지 말아 달라"는 가장 분명한 표시입니다.
유통기한이 그날이라는 것은 그날 안에 먹으면 된다는 뜻입니다. 원고는 퇴근 전에 먹을 계획이었고, 실제로 오후 5시에 냉장고를 열었습니다.
민법 제750조는 과실로라도 남에게 손해를 끼치면 배상해야 한다고 정합니다. 원고가 바라는 것은 3,800원짜리 같은 푸딩 하나입니다.', '원고 측 변호인입니다.
유통기한이 그날이라는 것은 그날 안에 먹으면 된다는 뜻입니다.
민법 제750조는 과실로라도 남에게 손해를 끼치면 배상해야 한다고 정합니다.', '[{"type":"LAW","ref":"민법 제750조","title":"불법행위의 내용","plain":"일부러 또는 부주의로 남에게 손해를 끼쳤다면 배상해야 합니다.","text":"제750조(불법행위의 내용) 고의 또는 과실로 인한 위법행위로 타인에게 손해를 가한 자는 그 손해를 배상할 책임이 있다.","url":"https://www.law.go.kr/법령/민법/제750조"}]', NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 2430 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 0 MINUTE)),
  (45, 'D', 1, '피고 측 변호인입니다. 그 냉장고는 매주 월요일 오후 3시에 총무팀이 유통기한이 지난 음식을 정리합니다.
피고는 오후 2시에 푸딩의 날짜를 보고, 한 시간 뒤면 버려질 음식이라고 판단했습니다. 피고가 먹지 않았다면 푸딩은 원고 입이 아니라 쓰레기통으로 갔을 가능성이 큽니다.
음식이 버려지는 것을 막은 피고에게 남의 것을 탐냈다는 비난은 지나칩니다.', '피고 측 변호인입니다.
피고는 오후 2시에 푸딩의 날짜를 보고, 한 시간 뒤면 버려질 음식이라고 판단했습니다.
음식이 버려지는 것을 막은 피고에게 남의 것을 탐냈다는 비난은 지나칩니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 2430 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 6 MINUTE)),
  (45, 'P', 2, '피고 측은 3시 정리 때 버려졌을 거라고 합니다. 그런데 총무팀은 "유통기한이 지난" 음식을 버립니다. 그날이 유통기한인 푸딩은 지난 것이 아닙니다.
피고의 판단은 확인이 아니라 추측이었습니다. 정말 버려질까 걱정됐다면 원고에게 메신저 한 줄을 보내면 됐습니다. 원고는 같은 층에 있었습니다.
그리고 피고는 먹은 뒤에도 원고에게 먼저 말하지 않았습니다. 원고가 빈 냉장고를 보고 물었을 때에야 이야기했습니다.', '피고 측은 3시 정리 때 버려졌을 거라고 합니다.
피고의 판단은 확인이 아니라 추측이었습니다.
그리고 피고는 먹은 뒤에도 원고에게 먼저 말하지 않았습니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 2430 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 24 MINUTE)),
  (45, 'D', 2, '원고 측 말대로 총무팀 정리 기준을 피고가 정확히 확인하지 않은 것은 맞습니다. 피고는 그동안 날짜가 당일인 음식도 정리되는 것을 몇 번 봐서 그렇게 생각했습니다.
민법 제734조는 부탁받지 않고 남의 일을 처리할 때는 그 사람에게 가장 이익이 되는 방법으로 해야 한다고 정합니다. 피고도 돌아보면, 원고에게 가장 이익이 되는 방법은 먹는 것이 아니라 알려주는 것이었습니다.
피고는 그 점을 인정하고, 원고에게 같은 푸딩을 사 주겠다고 했습니다.', '원고 측 말대로 총무팀 정리 기준을 피고가 정확히 확인하지 않은 것은 맞습니다.
민법 제734조는 부탁받지 않고 남의 일을 처리할 때는 그 사람에게 가장 이익이 되는 방법으로 해야 한다고 정합니다.
피고는 그 점을 인정하고, 원고에게 같은 푸딩을 사 주겠다고 했습니다.', '[{"type":"LAW","ref":"민법 제734조","title":"사무관리의 내용","plain":"부탁받지 않았어도 남의 일을 대신 처리했다면, 그 사람에게 가장 이익이 되는 방식으로, 그 사람의 뜻에 맞게 처리해야 합니다.","text":"제734조(사무관리의 내용) ①의무없이 타인을 위하여 사무를 관리하는 자는 그 사무의 성질에 좇아 가장 본인에게 이익되는 방법으로 이를 관리하여야 한다. ②관리자가 본인의 의사를 알거나 알 수 있는 때에는 그 의사에 적합하도록 관리하여야 한다. ③관리자가 전2항의 규정에 위반하여 사무를 관리한 경우에는 과실없는 때에도 이로 인한 손해를 배상할 책임이 있다. 그러나 그 관리행위가 공공의 이익에 적합한 때에는 중대한 과실이 없으면 배상할 책임이 없다.","url":"https://www.law.go.kr/법령/민법/제734조"}]', '민법 제734조로 스스로 인정하면서 선처를 구해 주세요', DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 2430 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 30 MINUTE)),
  (45, 'P', 3, '최종변론입니다. 피고 측이 스스로 민법 제734조를 들어 "먹는 것보다 알려주는 것이 맞았다"고 인정했습니다. 원고는 그 솔직함에 감사합니다.
이 사건에서 원고가 바로잡고 싶은 것은 "버려질 것 같으면 먹어도 된다"는 생각입니다. 그 생각이 퍼지면 공용 냉장고에 이름을 붙이는 것이 아무 의미가 없어집니다.
원고는 같은 푸딩과, 다음에는 먼저 물어봐 달라는 약속이면 충분합니다.', '최종변론입니다.
이 사건에서 원고가 바로잡고 싶은 것은 "버려질 것 같으면 먹어도 된다"는 생각입니다.
원고는 같은 푸딩과, 다음에는 먼저 물어봐 달라는 약속이면 충분합니다.', '[{"type":"LAW","ref":"민법 제734조","title":"사무관리의 내용","plain":"부탁받지 않았어도 남의 일을 대신 처리했다면, 그 사람에게 가장 이익이 되는 방식으로, 그 사람의 뜻에 맞게 처리해야 합니다.","text":"제734조(사무관리의 내용) ①의무없이 타인을 위하여 사무를 관리하는 자는 그 사무의 성질에 좇아 가장 본인에게 이익되는 방법으로 이를 관리하여야 한다. ②관리자가 본인의 의사를 알거나 알 수 있는 때에는 그 의사에 적합하도록 관리하여야 한다. ③관리자가 전2항의 규정에 위반하여 사무를 관리한 경우에는 과실없는 때에도 이로 인한 손해를 배상할 책임이 있다. 그러나 그 관리행위가 공공의 이익에 적합한 때에는 중대한 과실이 없으면 배상할 책임이 없다.","url":"https://www.law.go.kr/법령/민법/제734조"}]', NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 2430 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 48 MINUTE)),
  (45, 'D', 3, '피고 측 최종변론입니다. 피고는 원고에게 푸딩을 사 주고, 다음부터 이름 붙은 음식은 먼저 묻겠습니다.
다만 배심원 여러분께 피고가 남의 음식을 몰래 먹는 사람이 아니라는 점은 말씀드리고 싶습니다. 피고는 음식이 버려지는 것을 보기 싫었고, 그 마음이 앞서 확인을 건너뛰었습니다.
이 일로 회사 냉장고에 "정리 전 알림" 같은 작은 규칙이 생긴다면 더 좋겠습니다.', '피고 측 최종변론입니다.
다만 배심원 여러분께 피고가 남의 음식을 몰래 먹는 사람이 아니라는 점은 말씀드리고 싶습니다.
이 일로 회사 냉장고에 "정리 전 알림" 같은 작은 규칙이 생긴다면 더 좋겠습니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 2430 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 54 MINUTE)),
  (46, 'P', 1, '원고 측 변호인입니다. 피고가 지금 운영하는 반찬 정기배송 서비스는 1년 전 술자리에서 원고가 처음 꺼낸 이야기입니다. 반찬가게와 구독 고객을 잇는 방식, 이름 후보까지 원고가 말했습니다.
원고의 휴대폰에는 그날의 대화 일부가 녹음되어 있습니다. 이 아이디어가 원고의 것이라는 사실은 분명합니다.
원고는 회사의 절반을 달라는 것이 아닙니다. 출발점이 된 아이디어의 값으로 10%를 바라는 것입니다.', '원고 측 변호인입니다.
원고의 휴대폰에는 그날의 대화 일부가 녹음되어 있습니다.
원고는 회사의 절반을 달라는 것이 아닙니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 2700 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 0 MINUTE)),
  (46, 'D', 1, '피고 측 변호인입니다. 피고는 퇴사 후 1년 동안 개발자와 함께 앱을 만들고, 반찬가게 40곳을 직접 찾아가 계약했습니다. 퇴직금 2천만 원도 이 일에 썼습니다.
술자리에서 함께 창업하자거나 지분을 나누자는 이야기는 없었습니다. 피고는 창업 전에 원고에게 "그때 얘기한 거 내가 해 보려고"라고 알렸고, 원고는 "잘 해 봐"라고 답했습니다.
민법 제703조는 둘 이상이 서로 출자해 공동사업을 하기로 약정해야 조합이 생긴다고 정합니다. 원고와 피고 사이에는 그런 약정이 없었습니다.', '피고 측 변호인입니다.
술자리에서 함께 창업하자거나 지분을 나누자는 이야기는 없었습니다.
민법 제703조는 둘 이상이 서로 출자해 공동사업을 하기로 약정해야 조합이 생긴다고 정합니다.', '[{"type":"LAW","ref":"민법 제703조","title":"조합의 의의","plain":"둘 이상이 함께 사업을 하기로 약속하고 돈이나 노력을 내야 동업 관계가 생깁니다.","text":"제703조(조합의 의의) ①조합은 2인 이상이 상호출자하여 공동사업을 경영할 것을 약정함으로써 그 효력이 생긴다. ②전항의 출자는 금전 기타 재산 또는 노무로 할 수 있다.","url":"https://www.law.go.kr/법령/민법/제703조"}]', NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 2700 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 6 MINUTE)),
  (46, 'P', 2, '피고 측은 원고가 "잘 해 봐"라고 했다고 합니다. 원고가 그 말을 한 것은 사실입니다. 그러나 그것은 친구의 도전을 응원한 것이지, 아이디어에 대한 모든 권리를 포기한다는 뜻이 아니었습니다.
같은 조항은 출자가 금전뿐 아니라 노무로도 할 수 있다고 정합니다. 사업의 방향을 정한 아이디어는 그 어떤 노무보다 앞선 기여입니다.
투자를 받는 지금, 그 아이디어의 가치는 술자리의 한마디보다 훨씬 커졌습니다. 원고는 그 가치를 조금 나눠 달라는 것입니다.', '피고 측은 원고가 "잘 해 봐"라고 했다고 합니다.
같은 조항은 출자가 금전뿐 아니라 노무로도 할 수 있다고 정합니다.
투자를 받는 지금, 그 아이디어의 가치는 술자리의 한마디보다 훨씬 커졌습니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 2700 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 24 MINUTE)),
  (46, 'D', 2, '원고 측은 아이디어가 노무 출자라고 합니다. 그러나 출자는 함께 사업을 하겠다는 약정 안에서 하는 것입니다. 원고는 창업 소식을 듣고 "잘 해 봐"라고 했을 뿐, 함께하겠다고 하지 않았습니다.
반찬 정기배송이라는 생각은 술자리에서 누구나 할 수 있습니다. 그 생각을 실제로 작동하는 서비스로 만든 것은 피고의 1년, 퇴직금 2천만 원, 반찬가게 40곳을 찾아간 발걸음입니다.
말로 한 아이디어에 지분이 생긴다면, 모든 술자리 대화가 지분 다툼이 될 것입니다.', '원고 측은 아이디어가 노무 출자라고 합니다.
반찬 정기배송이라는 생각은 술자리에서 누구나 할 수 있습니다.
말로 한 아이디어에 지분이 생긴다면, 모든 술자리 대화가 지분 다툼이 될 것입니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 2700 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 30 MINUTE)),
  (46, 'P', 3, '최종변론입니다. 원고는 피고의 1년을 가볍게 여기지 않습니다. 피고가 없었다면 이 아이디어는 술자리 이야기로 끝났을 것입니다.
다만 원고가 바라는 것은 회사가 이 아이디어에서 시작되었다는 것을 인정받는 것입니다. 투자 설명 자리에서 "아이디어는 제 머리에서 나왔다"는 말을 들을 때, 원고는 그 술자리를 떠올릴 수밖에 없습니다.
10%가 어렵다면, 적어도 원고의 기여를 인정하는 다른 방법을 찾아 주기를 바랍니다.', '최종변론입니다.
다만 원고가 바라는 것은 회사가 이 아이디어에서 시작되었다는 것을 인정받는 것입니다.
10%가 어렵다면, 적어도 원고의 기여를 인정하는 다른 방법을 찾아 주기를 바랍니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 2700 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 48 MINUTE)),
  (46, 'D', 3, '피고 측 최종변론입니다. 피고는 그 술자리의 대화가 창업의 계기 가운데 하나였다는 것을 부정하지 않습니다. 원고가 그 사실을 인정받고 싶어 하는 마음도 이해합니다.
피고는 회사 소개에 "처음 아이디어를 함께 이야기해 준 친구"로 원고에게 감사를 표하겠습니다. 원고가 원한다면 자문으로 함께할 자리도 열어 두겠습니다.
다만 지분은 위험을 함께 진 사람과 나누는 것입니다. 그 원칙은 지키고 싶습니다.', '피고 측 최종변론입니다.
피고는 회사 소개에 "처음 아이디어를 함께 이야기해 준 친구"로 원고에게 감사를 표하겠습니다.
다만 지분은 위험을 함께 진 사람과 나누는 것입니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 2700 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 54 MINUTE)),
  (47, 'P', 1, '원고 측 변호인입니다. 원고는 피고에게 여행을 취소하라고 한 적이 없습니다.
원고가 서운한 것은 여행 자체가 아니라, 출국 사흘 전에야 이야기를 들었다는 것입니다. 사귄 지 한 달 동안 원고는 피고가 5일 동안 나라 밖에 있을 거라는 사실을 몰랐습니다.
원고가 "같이 가면 안 돼?"라고 물었을 때 돌아온 답은 "이번엔 혼자 쉬고 싶어"였습니다. 원고는 그 말을 들은 뒤에야 이 계획에 자기 자리가 처음부터 없었다는 것을 알았습니다.', '원고 측 변호인입니다.
원고가 서운한 것은 여행 자체가 아니라, 출국 사흘 전에야 이야기를 들었다는 것입니다.
원고가 "같이 가면 안 돼?"라고 물었을 때 돌아온 답은 "이번엔 혼자 쉬고 싶어"였습니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 4110 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 0 MINUTE)),
  (47, 'D', 1, '피고 측 변호인입니다. 피고의 여행은 원고를 만나기 전부터 있던 계획입니다. 연애가 시작됐다고 그 전에 세운 계획까지 함께 다시 짜야 하는 것은 아닙니다.
피고는 회사 일로 지쳐 혼자 쉬려고 1인실 게스트하우스를 잡았습니다. 둘이 가려면 숙소를 바꾸고 항공권도 새로 사야 했습니다.
그리고 피고는 여행 중에 매일 영상통화를 하고 선물도 사 왔습니다. 피고는 원고를 두고 떠난 것이 아니라, 원고와 연결된 채로 쉬고 온 것입니다.', '피고 측 변호인입니다.
피고는 회사 일로 지쳐 혼자 쉬려고 1인실 게스트하우스를 잡았습니다.
그리고 피고는 여행 중에 매일 영상통화를 하고 선물도 사 왔습니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 4110 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 6 MINUTE)),
  (47, 'P', 2, '피고 측은 숙소와 항공권 때문에 같이 갈 수 없었다고 합니다. 그 사정은 원고도 이해합니다. 그런데 그 사정을 출국 사흘 전이 아니라 사귀자마자 말했다면 어땠을까요?
한 달이면 원고가 같은 날짜에 따로 항공권을 알아볼 수도, 마지막 이틀만 합류할 수도 있었습니다. 원고에게는 고를 기회 자체가 없었습니다.
원고가 문제 삼는 것은 "혼자 간 것"이 아니라 "알려주지 않은 것"입니다. 피고 측 변론은 이 차이를 계속 비껴가고 있습니다.', '피고 측은 숙소와 항공권 때문에 같이 갈 수 없었다고 합니다.
한 달이면 원고가 같은 날짜에 따로 항공권을 알아볼 수도, 마지막 이틀만 합류할 수도 있었습니다.
원고가 문제 삼는 것은 "혼자 간 것"이 아니라 "알려주지 않은 것"입니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 4110 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 24 MINUTE)),
  (47, 'D', 2, '원고 측은 "한 달이면 따로 합류할 수 있었다"고 합니다. 하지만 피고에게 이 여행은 혼자 쉬는 것 자체가 목적이었습니다. 합류를 제안받았다면 피고는 어차피 같은 답을 했을 것입니다.
다만 피고는 이야기를 늦게 꺼낸 것이 원고를 서운하게 했다는 점은 받아들입니다. 사귄 지 얼마 안 돼서 "혼자 여행 간다"는 말이 어떻게 들릴지 걱정하다가 미룬 것입니다.
피고가 미룬 이유가 원고를 신경 쓰지 않아서가 아니라 너무 신경 써서였다는 점을 봐 주시기 바랍니다.', '원고 측은 "한 달이면 따로 합류할 수 있었다"고 합니다.
다만 피고는 이야기를 늦게 꺼낸 것이 원고를 서운하게 했다는 점은 받아들입니다.
피고가 미룬 이유가 원고를 신경 쓰지 않아서가 아니라 너무 신경 써서였다는 점을 봐 주시기 바랍니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 4110 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 30 MINUTE)),
  (47, 'P', 3, '최종변론입니다. 피고 측은 마지막에 "어차피 같은 답을 했을 것"이라고 했습니다. 원고는 그 솔직함이 오히려 고맙습니다.
혼자 쉬고 싶은 마음은 원고도 존중합니다. 원고가 바라는 것은 앞으로 그런 계획이 있을 때 미리 말해 주는 것, 그리고 다음 여행은 둘이 함께 계획하는 것입니다.
원고는 피고의 혼자만의 시간을 빼앗자는 것이 아닙니다. 원고의 자리도 미리 알려 달라는 것입니다.', '최종변론입니다.
혼자 쉬고 싶은 마음은 원고도 존중합니다.
원고는 피고의 혼자만의 시간을 빼앗자는 것이 아닙니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 4110 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 48 MINUTE)),
  (47, 'D', 3, '피고 측 최종변론입니다. 피고는 원래 계획대로 혼자 다녀왔고, 그 선택 자체는 잘못이 아니라고 생각합니다. 연인이 되었다고 개인의 시간이 사라지지는 않습니다.
다만 피고도 다음 여행은 원고와 함께 계획하고 싶습니다. 이번 여행에서 매일 영상통화를 하며 가장 많이 한 말이 "다음엔 같이 오자"였습니다.
배심원 여러분께서 피고의 계획을 존중하면서도, 늦게 말한 서툶은 함께 고쳐 나갈 일로 봐 주시기 바랍니다.', '피고 측 최종변론입니다.
다만 피고도 다음 여행은 원고와 함께 계획하고 싶습니다.
배심원 여러분께서 피고의 계획을 존중하면서도, 늦게 말한 서툶은 함께 고쳐 나갈 일로 봐 주시기 바랍니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 4110 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 54 MINUTE)),
  (48, 'P', 1, '원고 측 변호인입니다. 원고는 피고가 쓰던 이어폰이 고장 났다는 말을 기억했다가, 두 주 동안 고민해서 20만 원짜리 이어폰을 골랐습니다.
그 이어폰은 일주일 만에 미개봉 15만 원으로 중고 거래 앱에 올라왔습니다. 원고가 사는 동네, 원고가 매일 보는 앱이었습니다.
원고가 상처받은 것은 선물이 팔렸다는 사실보다, 그 사실을 친구가 아닌 판매 글로 알게 되었다는 것입니다.', '원고 측 변호인입니다.
그 이어폰은 일주일 만에 미개봉 15만 원으로 중고 거래 앱에 올라왔습니다.
원고가 상처받은 것은 선물이 팔렸다는 사실보다, 그 사실을 친구가 아닌 판매 글로 알게 되었다는 것입니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 4200 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 0 MINUTE)),
  (48, 'D', 1, '피고 측 변호인입니다. 피고는 생일 사흘 전에 같은 회사의 이어폰을 이미 새로 샀습니다. 같은 이어폰이 두 개가 된 것입니다.
피고는 선물을 받은 자리에서 그 사실을 말하면 원고가 무안해할까 봐 말하지 못했습니다. 쓰지 않을 이어폰을 서랍에 넣어 두기보다, 필요한 사람에게 가는 것이 낫다고 생각했습니다.
민법 제554조는 증여가 무상으로 재산을 주고 상대가 승낙하면 성립한다고 정합니다. 선물은 받은 순간 피고의 물건이 되었습니다.', '피고 측 변호인입니다.
피고는 선물을 받은 자리에서 그 사실을 말하면 원고가 무안해할까 봐 말하지 못했습니다.
민법 제554조는 증여가 무상으로 재산을 주고 상대가 승낙하면 성립한다고 정합니다.', '[{"type":"LAW","ref":"민법 제554조","title":"증여의 의의","plain":"선물(증여)은 주겠다는 뜻과 받겠다는 뜻이 만나면 성립하고, 대가를 바라지 않는 것이 원칙입니다.","text":"제554조(증여의 의의) 증여는 당사자 일방이 무상으로 재산을 상대방에 수여하는 의사를 표시하고 상대방이 이를 승낙함으로써 그 효력이 생긴다.","url":"https://www.law.go.kr/법령/민법/제554조"}]', NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 4200 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 6 MINUTE)),
  (48, 'P', 2, '피고 측은 선물이 받은 순간 피고의 것이라고 합니다. 원고도 그 점을 다투지 않습니다. 원고는 이어폰을 돌려 달라는 것도, 돈을 달라는 것도 아닙니다.
피고에게는 두 번의 기회가 있었습니다. 선물을 받은 자리에서 "나 이미 샀어"라고 말하거나, 팔기 전에 "혹시 교환해도 될까?"라고 묻는 것입니다. 그랬다면 원고는 영수증을 찾아 교환해 주었을 것입니다.
원고가 바라는 공식 사과는, 그 두 번의 기회를 놓친 것에 대한 사과입니다.', '피고 측은 선물이 받은 순간 피고의 것이라고 합니다.
피고에게는 두 번의 기회가 있었습니다.
원고가 바라는 공식 사과는, 그 두 번의 기회를 놓친 것에 대한 사과입니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 4200 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 24 MINUTE)),
  (48, 'D', 2, '원고 측 말처럼 피고에게는 말할 기회가 있었습니다. 피고는 그 기회를 놓친 것을 인정합니다. 무안하게 하지 않으려던 배려가 오히려 더 큰 상처가 되었습니다.
그러나 피고가 일부러 원고가 볼 수 있는 곳에 올린 것은 아닙니다. 중고 거래 앱이 동네 기준으로 보여 준다는 것을 피고는 미처 생각하지 못했습니다.
피고는 개인적으로 사과할 준비가 되어 있습니다. 다만 받은 선물을 판 것 자체가 잘못이라는 공식 사과는 다른 문제라고 생각합니다.', '원고 측 말처럼 피고에게는 말할 기회가 있었습니다.
그러나 피고가 일부러 원고가 볼 수 있는 곳에 올린 것은 아닙니다.
피고는 개인적으로 사과할 준비가 되어 있습니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 4200 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 30 MINUTE)),
  (48, 'P', 3, '최종변론입니다. 원고가 말하는 공식 사과는 거창한 것이 아닙니다. 원고가 서운했던 이유를 피고가 정확히 이해하고 있다는 것을 말로 확인하고 싶을 뿐입니다.
선물을 파는 것은 피고의 자유입니다. 그러나 선물에는 물건 값만이 아니라 고른 사람의 시간이 들어 있습니다. 그 시간을 판매 글로 알게 하는 것은 아프습니다.
원고는 피고와 계속 친구로 지내고 싶어서 이 재판을 열었습니다.', '최종변론입니다.
선물을 파는 것은 피고의 자유입니다.
원고는 피고와 계속 친구로 지내고 싶어서 이 재판을 열었습니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 4200 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 48 MINUTE)),
  (48, 'D', 3, '피고 측 최종변론입니다. 피고는 원고의 두 주의 고민이 그 이어폰에 담겨 있었다는 것을 이제 압니다. 피고가 판 것은 이어폰만이 아니었습니다.
피고는 원고에게 정식으로 사과하겠습니다. 선물을 받은 날 말하지 못한 것, 그리고 팔기 전에 묻지 않은 것에 대해서입니다.
다음부터 피고는 선물이 겹치면 그 자리에서 솔직하게 말하겠습니다. 그게 선물한 사람을 더 존중하는 방법이라는 것을 배웠습니다.', '피고 측 최종변론입니다.
피고는 원고에게 정식으로 사과하겠습니다.
다음부터 피고는 선물이 겹치면 그 자리에서 솔직하게 말하겠습니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 4200 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 54 MINUTE)),
  (49, 'P', 1, '원고 측 변호인입니다. 원고는 친구의 부탁으로 축가를 맡았고, 결혼식에서 실수하지 않으려고 한 달 동안 주 2회 보컬 레슨을 받았습니다. 레슨비는 30만 원이었습니다.
원고는 결혼식 3주 전 피고에게 레슨을 받고 있다고 말했습니다. 피고는 원고가 얼마나 진지하게 준비하는지 알고 있었습니다.
그런데 결혼식 하루 전 저녁, "업체 부르자고 해서, 미안"이라는 메시지 한 줄로 그 한 달이 끝났습니다.', '원고 측 변호인입니다.
원고는 결혼식 3주 전 피고에게 레슨을 받고 있다고 말했습니다.
그런데 결혼식 하루 전 저녁, "업체 부르자고 해서, 미안"이라는 메시지 한 줄로 그 한 달이 끝났습니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 5400 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 0 MINUTE)),
  (49, 'D', 1, '피고 측 변호인입니다. 피고는 원고에게 축가를 부탁했지만, 레슨을 받으라고 한 적은 없습니다. 레슨은 원고가 스스로 정한 준비였습니다.
축가가 바뀐 것은 결혼식 사흘 전 신부 측 부모님이 전문 업체를 원했기 때문입니다. 결혼식은 두 집안의 행사이고, 피고는 그 뜻을 거스르기 어려웠습니다.
피고는 미안한 마음에 결혼식 날 원고에게 줄 감사 선물을 따로 준비했지만, 원고는 결혼식에 오지 않았습니다.', '피고 측 변호인입니다.
축가가 바뀐 것은 결혼식 사흘 전 신부 측 부모님이 전문 업체를 원했기 때문입니다.
피고는 미안한 마음에 결혼식 날 원고에게 줄 감사 선물을 따로 준비했지만, 원고는 결혼식에 오지 않았습니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 5400 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 6 MINUTE)),
  (49, 'P', 2, '피고 측은 레슨이 원고의 선택이었다고 합니다. 그러나 원고가 레슨을 받은 것은 피고의 결혼식을 위해서였고, 피고는 3주 전에 그 사실을 알았습니다.
신부 측의 뜻이 정해진 것은 결혼식 사흘 전이었습니다. 그런데 원고가 그 소식을 들은 것은 하루 전 저녁이었습니다. 이틀 동안 원고는 아무것도 모른 채 마지막 연습을 했습니다.
민법 제2조는 의무의 이행을 신의에 따라 성실히 하라고 정합니다. 부탁을 거둘 때도 그 부탁을 받은 사람의 사정을 생각해야 합니다.', '피고 측은 레슨이 원고의 선택이었다고 합니다.
신부 측의 뜻이 정해진 것은 결혼식 사흘 전이었습니다.
민법 제2조는 의무의 이행을 신의에 따라 성실히 하라고 정합니다.', '[{"type":"LAW","ref":"민법 제2조","title":"신의성실","plain":"권리를 행사하거나 의무를 다할 때는 상대를 배려하며 성실하게 해야 하고, 권리를 지나치게 휘둘러서는 안 됩니다.","text":"제2조(신의성실) ①권리의 행사와 의무의 이행은 신의에 좇아 성실히 하여야 한다. ②권리는 남용하지 못한다.","url":"https://www.law.go.kr/법령/민법/제2조"}]', NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 5400 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 24 MINUTE)),
  (49, 'D', 2, '원고 측은 사흘 전에 정해진 일을 하루 전에 알렸다고 합니다. 피고는 그 점을 변명하지 않겠습니다. 결혼식 준비에 정신이 없었지만, 이틀이나 늦게 알린 것은 피고의 잘못입니다.
다만 레슨비 30만 원 전부를 피고가 내야 하는지는 다른 문제입니다. 원고가 배운 노래 실력은 그대로 원고에게 남아 있습니다.
피고는 원고의 한 달을 헛되게 만든 것이 아니라, 원고가 그 한 달을 보여 줄 무대를 지키지 못한 것입니다.', '원고 측은 사흘 전에 정해진 일을 하루 전에 알렸다고 합니다.
다만 레슨비 30만 원 전부를 피고가 내야 하는지는 다른 문제입니다.
피고는 원고의 한 달을 헛되게 만든 것이 아니라, 원고가 그 한 달을 보여 줄 무대를 지키지 못한 것입니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 5400 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 30 MINUTE)),
  (49, 'P', 3, '최종변론입니다. 원고가 결혼식에 가지 않은 것은 서운함 때문이었습니다. 원고도 그 점은 후회하고 있습니다.
그러나 원고가 받은 상처는 무대가 사라진 것이 아니라, 그 사실을 가장 늦게 들은 사람이 축가를 부를 원고였다는 것입니다.
원고는 30만 원이 전부 돌아오지 않아도 좋습니다. 다만 피고가 원고의 한 달을 가볍게 여기지 않았다는 것을 보여 주기를 바랍니다.', '최종변론입니다.
그러나 원고가 받은 상처는 무대가 사라진 것이 아니라, 그 사실을 가장 늦게 들은 사람이 축가를 부를 원고였다는 것입니다.
원고는 30만 원이 전부 돌아오지 않아도 좋습니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 5400 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 48 MINUTE)),
  (49, 'D', 3, '피고 측 최종변론입니다. 피고는 원고가 결혼식에 오지 않은 이유를 이제 이해합니다. 그리고 그 이유를 만든 것이 피고였다는 것도 압니다.
피고는 레슨비의 절반인 15만 원을 원고에게 보내겠습니다. 그리고 결혼식 날 주려던 감사 선물도 함께 전하겠습니다.
언젠가 원고가 그 노래를 부를 자리가 생긴다면, 피고가 가장 앞자리에서 듣겠습니다.', '피고 측 최종변론입니다.
피고는 레슨비의 절반인 15만 원을 원고에게 보내겠습니다.
언젠가 원고가 그 노래를 부를 자리가 생긴다면, 피고가 가장 앞자리에서 듣겠습니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 5400 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 54 MINUTE)),
  (50, 'P', 1, '원고 측 변호인입니다. 원고는 2년 동안 거의 모든 토요일을 부모님 댁에서 보냈습니다. 장을 보고, 병원에 모시고 가고, 부모님 이야기를 들었습니다.
원고가 서운했던 것은 형이 많이 드린다는 사실이 아니라, 친척들 앞에서 효도를 금액으로 줄 세운 말이었습니다. 그 말 한마디에 원고의 2년이 "적게 드리는 동생"으로 정리되었습니다.
원고가 바라는 것은 누가 이기는 것이 아니라, 시간으로 하는 효도도 돈과 같은 무게라는 인정입니다.', '원고 측 변호인입니다.
원고가 서운했던 것은 형이 많이 드린다는 사실이 아니라, 친척들 앞에서 효도를 금액으로 줄 세운 말이었습니다.
원고가 바라는 것은 누가 이기는 것이 아니라, 시간으로 하는 효도도 돈과 같은 무게라는 인정입니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 5520 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 0 MINUTE)),
  (50, 'D', 1, '피고 측 변호인입니다. 피고는 지방에서 일하며 부모님 댁까지 편도 세 시간이 걸립니다. 매주 찾아가고 싶어도 찾아갈 수 없는 사정입니다.
그래서 피고는 5년 동안 매달 50만 원을 보냈고, 작년 보일러 교체비 200만 원도 혼자 냈습니다. 피고에게는 그것이 할 수 있는 최선의 효도였습니다.
추석날의 말은 친척이 "작은아들이 고생이 많다"고 하자 나온 것입니다. 피고도 자기 몫을 인정받고 싶었을 뿐, 동생을 깎아내리려던 것은 아닙니다.', '피고 측 변호인입니다.
그래서 피고는 5년 동안 매달 50만 원을 보냈고, 작년 보일러 교체비 200만 원도 혼자 냈습니다.
추석날의 말은 친척이 "작은아들이 고생이 많다"고 하자 나온 것입니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 5520 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 6 MINUTE)),
  (50, 'P', 2, '피고 측은 친척의 말에 대한 답이었다고 합니다. 그렇다면 피고가 할 수 있었던 답은 "그러게요, 동생이 고생 많죠"였습니다. 피고는 그 자리에서 동생의 수고를 인정하는 대신 자기 액수를 꺼냈습니다.
원고는 형의 돈이 부모님께 큰 도움이 된다는 것을 압니다. 보일러를 고칠 때 원고가 형에게 고맙다고 한 것도 사실입니다.
그런데 형은 원고가 매주 병원에 모시고 가는 것에 대해 한 번이라도 고맙다고 말한 적이 있습니까? 원고가 바라는 것은 그 한마디입니다.', '피고 측은 친척의 말에 대한 답이었다고 합니다.
원고는 형의 돈이 부모님께 큰 도움이 된다는 것을 압니다.
그런데 형은 원고가 매주 병원에 모시고 가는 것에 대해 한 번이라도 고맙다고 말한 적이 있습니까?', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 5520 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 24 MINUTE)),
  (50, 'D', 2, '원고 측 질문에 피고는 솔직하게 답하겠습니다. 피고는 동생에게 고맙다고 말한 적이 거의 없습니다. 그 부분은 피고가 부족했습니다.
다만 피고가 그 말을 못 한 이유는, 매주 찾아가지 못하는 자기 처지가 미안해서였습니다. 동생의 수고를 볼 때마다 피고는 돈을 더 보내는 것으로 그 미안함을 대신했습니다.
피고에게 "생활비는 내가 제일 많이"라는 말은 자랑이 아니라 변명에 가까웠습니다.', '원고 측 질문에 피고는 솔직하게 답하겠습니다.
다만 피고가 그 말을 못 한 이유는, 매주 찾아가지 못하는 자기 처지가 미안해서였습니다.
피고에게 "생활비는 내가 제일 많이"라는 말은 자랑이 아니라 변명에 가까웠습니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 5520 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 30 MINUTE)),
  (50, 'P', 3, '최종변론입니다. 피고 측의 마지막 말을 듣고 원고도 형의 마음을 처음 알았습니다. 원고는 형이 미안해한다는 것을 한 번도 생각해 보지 못했습니다.
이 재판의 질문은 "누가 더 효도하느냐"였지만, 원고는 이제 그 질문에 답이 없다고 생각합니다. 부모님께는 형의 돈도, 원고의 토요일도 모두 필요합니다.
원고가 바라는 것은 서로의 효도를 서로 알아주는 것입니다.', '최종변론입니다.
이 재판의 질문은 "누가 더 효도하느냐"였지만, 원고는 이제 그 질문에 답이 없다고 생각합니다.
원고가 바라는 것은 서로의 효도를 서로 알아주는 것입니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 5520 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 48 MINUTE)),
  (50, 'D', 3, '피고 측 최종변론입니다. 피고는 동생에게 고맙다는 말을 하겠습니다. 그리고 앞으로 한 달에 한 번은 주말에 부모님 댁에 내려가 동생 대신 병원에 모시고 가겠습니다.
피고가 보내는 돈과 동생이 쓰는 시간은 줄을 세울 수 있는 것이 아닙니다. 피고가 추석에 한 말은 그것을 줄 세운 것이었고, 피고는 그 점을 사과합니다.
배심원 여러분, 이 형제가 서로를 비교하지 않는 판결을 부탁드립니다.', '피고 측 최종변론입니다.
피고가 보내는 돈과 동생이 쓰는 시간은 줄을 세울 수 있는 것이 아닙니다.
배심원 여러분, 이 형제가 서로를 비교하지 않는 판결을 부탁드립니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 5520 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 54 MINUTE)),
  (51, 'P', 1, '원고 측 변호인입니다. 원고는 3년 동안 같은 디자이너와 함께 지금의 머리를 찾아왔습니다. 그 머리는 원고에게 단순한 유행이 아니라, 오랫동안 다듬어 온 자기 모습입니다.
원고가 친구에게 미용실을 소개한 것은 친구도 잘 맞는 디자이너를 만나길 바라서였지, 자기 머리를 그대로 가져가라는 뜻이 아니었습니다.
원고와 피고는 같은 층, 같은 팀에서 매일 마주칩니다. 원고는 팀원들의 "쌍둥이냐"는 농담을 매일 듣고 있습니다.', '원고 측 변호인입니다.
원고가 친구에게 미용실을 소개한 것은 친구도 잘 맞는 디자이너를 만나길 바라서였지, 자기 머리를 그대로 가져가라는 뜻이 아니었습니다.
원고와 피고는 같은 층, 같은 팀에서 매일 마주칩니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 6540 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 0 MINUTE)),
  (51, 'D', 1, '피고 측 변호인입니다. 피고가 원고의 머리를 따라 한 것은 원고의 머리가 정말 좋아 보였기 때문입니다. 따라 하고 싶다는 것은 최고의 칭찬입니다.
그리고 피고는 사진만 보고 무작정 따라 한 것이 아닙니다. 디자이너가 피고의 얼굴형에도 잘 맞는다고 추천했고, 기장도 원고보다 10cm 짧습니다.
머리 모양은 특허도 저작권도 없습니다. 같은 미용실, 같은 디자이너라면 비슷한 스타일이 나오는 것은 자연스러운 일입니다.', '피고 측 변호인입니다.
그리고 피고는 사진만 보고 무작정 따라 한 것이 아닙니다.
머리 모양은 특허도 저작권도 없습니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 6540 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 6 MINUTE)),
  (51, 'P', 2, '피고 측은 "따라 하는 것은 칭찬"이라고 합니다. 칭찬이라면 먼저 말할 수 있었습니다. "네 머리 너무 예뻐서 나도 비슷하게 해 볼까?"라는 한마디면 원고는 웃으며 좋다고 했을 것입니다.
피고는 원고의 인스타그램 사진을 직접 보여주었습니다. 디자이너의 추천이 있었다고 해도, 출발점은 원고의 사진이었습니다.
원고는 머리에 저작권이 있다고 주장하는 것이 아닙니다. 원고가 서운한 것은 "머리에 저작권 있어?"라는 피고의 반응이었습니다.', '피고 측은 "따라 하는 것은 칭찬"이라고 합니다.
피고는 원고의 인스타그램 사진을 직접 보여주었습니다.
원고는 머리에 저작권이 있다고 주장하는 것이 아닙니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 6540 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 24 MINUTE)),
  (51, 'D', 2, '원고 측 말대로 "머리에 저작권 있어?"는 서운할 수 있는 말이었습니다. 피고는 원고가 서운하다고 해서 당황한 나머지 농담처럼 넘기려다 그렇게 말했습니다.
그러나 피고에게 "따라 해도 돼?"라고 물어볼 의무가 있었는지는 의문입니다. 같은 브랜드 옷을 사거나 같은 운동화를 신을 때도 친구 허락을 받지는 않습니다.
피고는 원고와 비슷해 보이는 게 불편하다면, 다음 방문 때 색을 조금 바꿀 생각도 있습니다.', '원고 측 말대로 "머리에 저작권 있어?"는 서운할 수 있는 말이었습니다.
그러나 피고에게 "따라 해도 돼?"라고 물어볼 의무가 있었는지는 의문입니다.
피고는 원고와 비슷해 보이는 게 불편하다면, 다음 방문 때 색을 조금 바꿀 생각도 있습니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 6540 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 30 MINUTE)),
  (51, 'P', 3, '최종변론입니다. 피고 측이 색을 바꿀 생각도 있다고 했습니다. 원고는 그 말만으로도 많이 풀렸습니다.
원고도 이번 재판을 하며 머리 모양은 누구의 것도 아니라는 점을 받아들입니다. 원고가 처음부터 바랐던 것은 피고가 머리를 바꾸는 것이 아니라, 원고의 서운함을 농담으로 넘기지 않는 것이었습니다.
피고가 진지하게 들어 준 지금, 원고는 머리를 바꿀 필요까지는 없다고 생각합니다.', '최종변론입니다.
원고도 이번 재판을 하며 머리 모양은 누구의 것도 아니라는 점을 받아들입니다.
피고가 진지하게 들어 준 지금, 원고는 머리를 바꿀 필요까지는 없다고 생각합니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 6540 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 48 MINUTE)),
  (51, 'D', 3, '피고 측 최종변론입니다. 원고가 머리를 바꿀 필요는 없다고 해 주어 고맙습니다. 피고도 원고의 서운함을 농담으로 넘긴 것을 사과합니다.
피고는 다음 미용실 방문 때 원고와 함께 가서, 서로 어울리는 다른 스타일을 디자이너에게 같이 물어보고 싶습니다.
머리 모양에는 주인이 없지만, 친구의 마음에는 주인이 있다는 것을 이번에 배웠습니다.', '피고 측 최종변론입니다.
피고는 다음 미용실 방문 때 원고와 함께 가서, 서로 어울리는 다른 스타일을 디자이너에게 같이 물어보고 싶습니다.
머리 모양에는 주인이 없지만, 친구의 마음에는 주인이 있다는 것을 이번에 배웠습니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 6540 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 54 MINUTE)),
  (52, 'P', 1, '원고 측 변호인입니다. 원고는 피고가 고쳐준 일을 고마워했습니다. 이 사건의 문제는 고친 일이 아니라, 석 달이 지나 성과 회의에서 그 일을 꺼낸 방식입니다.
피고는 그때 원고에게도, 팀장에게도 말하지 않았습니다. 원고는 그 일이 조용히 지나간 일이라고 믿었습니다.
그런데 평가가 걸린 자리에서 피고가 그 일을 꺼냈고, 팀장은 원고에게 "그런 일이 있었어?"라고 물었습니다. 피고의 공은 올라갔고, 원고의 실수는 석 달 늦게 기록에 남았습니다.', '원고 측 변호인입니다.
피고는 그때 원고에게도, 팀장에게도 말하지 않았습니다.
그런데 평가가 걸린 자리에서 피고가 그 일을 꺼냈고, 팀장은 원고에게 "그런 일이 있었어?"라고 물었습니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 6900 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 0 MINUTE)),
  (52, 'D', 1, '피고 측 변호인입니다. 피고는 그 자리에서 먼저 손을 들고 이야기를 꺼낸 것이 아닙니다. 팀장이 "협업에서 기여한 사례를 구체적으로" 말해 달라고 요구했습니다.
피고는 원고의 이름을 말하지 않고 "그 보고서"라고만 했습니다. 성과 면담에서 자기가 한 일을 말하는 것은 직장인의 당연한 권리입니다.
그때 말하지 않은 이유는 마감이 급해서였습니다. 원고를 배려해 조용히 고친 사람이, 나중에 그 일을 한 번 말했다는 이유로 비난받는 것은 억울합니다.', '피고 측 변호인입니다.
피고는 원고의 이름을 말하지 않고 "그 보고서"라고만 했습니다.
그때 말하지 않은 이유는 마감이 급해서였습니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 6900 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 6 MINUTE)),
  (52, 'P', 2, '피고 측은 원고의 이름을 말하지 않았다고 합니다. 그러나 그 보고서를 누가 썼는지는 팀 전체가 압니다. 이름을 빼는 것으로는 아무것도 가려지지 않았습니다.
또 팀장이 사례를 요구했다면, 피고가 고를 수 있는 다른 사례도 있었을 것입니다. 피고는 굳이 동료의 실수가 드러나는 사례를 골랐습니다.
원고는 피고의 권리를 부정하지 않습니다. 다만 같은 사실이라도 "보고서 검토를 도왔다"라고 말할 수 있었고, "제가 수치를 고쳤다"라고 말할 수도 있었습니다. 피고는 뒤의 말을 골랐습니다.', '피고 측은 원고의 이름을 말하지 않았다고 합니다.
또 팀장이 사례를 요구했다면, 피고가 고를 수 있는 다른 사례도 있었을 것입니다.
원고는 피고의 권리를 부정하지 않습니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 6900 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 24 MINUTE)),
  (52, 'D', 2, '원고 측은 "검토를 도왔다"로 말할 수 있었다고 합니다. 그러나 팀장은 "구체적으로"를 요구했고, 피고가 한 일은 실제로 수치를 고친 것이었습니다.
피고에게 그 보고서는 올해 가장 분명하게 팀에 기여한 순간이었습니다. 그 일을 말하지 말라는 것은, 조용히 남을 도운 사람일수록 평가에서 손해를 보라는 뜻이 됩니다.
그래도 피고는 원고가 그 자리에서 당황했다는 것을 알고 있습니다. 회의가 끝나고 피고가 먼저 원고에게 사과 메시지를 보낸 것도 그 때문입니다.', '원고 측은 "검토를 도왔다"로 말할 수 있었다고 합니다.
피고에게 그 보고서는 올해 가장 분명하게 팀에 기여한 순간이었습니다.
그래도 피고는 원고가 그 자리에서 당황했다는 것을 알고 있습니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 6900 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 30 MINUTE)),
  (52, 'P', 3, '최종변론입니다. 이 사건은 누가 착하고 누가 나쁜지의 문제가 아닙니다. 조용히 도운 일을 언제, 어떻게 말해야 하느냐의 문제입니다.
원고가 바라는 것은 앞으로 이런 일이 생기면 그때그때 서로 알리자는 것입니다. 고친 사람은 바로 "이거 고쳐놨어"라고 말하고, 고침을 받은 사람은 바로 고맙다고 말하는 것입니다.
그렇게 했다면 이 일은 원고에게도 피고에게도 좋은 협업 사례로 남았을 것입니다.', '최종변론입니다.
원고가 바라는 것은 앞으로 이런 일이 생기면 그때그때 서로 알리자는 것입니다.
그렇게 했다면 이 일은 원고에게도 피고에게도 좋은 협업 사례로 남았을 것입니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 6900 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 48 MINUTE)),
  (52, 'D', 3, '피고 측 최종변론입니다. 원고 측의 제안에 피고도 동의합니다. 그때 바로 말하지 않은 것이 일을 키웠다는 것도 압니다.
다만 성과 회의에서 사실을 말한 것까지 잘못이라고 판단된다면, 앞으로 이 팀의 누구도 남의 실수를 조용히 고쳐주지 않을 것입니다. 그것이 피고가 가장 걱정하는 결과입니다.
피고가 말한 것은 사실이었고, 사과도 이미 했습니다. 배심원 여러분의 현명한 판단을 부탁드립니다.', '피고 측 최종변론입니다.
다만 성과 회의에서 사실을 말한 것까지 잘못이라고 판단된다면, 앞으로 이 팀의 누구도 남의 실수를 조용히 고쳐주지 않을 것입니다.
피고가 말한 것은 사실이었고, 사과도 이미 했습니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 6900 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 54 MINUTE)),
  (53, 'P', 1, '원고 측 변호인입니다. 원고는 1년 동안 매달 2만 3천 원씩 가족 요금제를 결제했습니다. 부모님과 피고, 네 식구가 함께 쓰는 요금제였습니다.
1년 전 원고가 "자리 남으니까 그냥 써"라고 한 것은 맞습니다. 그때 피고는 취업 준비생이었고, 원고는 동생을 돕고 싶었습니다.
그러나 피고는 지난달 취업해 월급을 받기 시작했습니다. 원고는 이제 그 "그냥"이 언제까지인지 이야기할 때가 되었다고 생각합니다.', '원고 측 변호인입니다.
1년 전 원고가 "자리 남으니까 그냥 써"라고 한 것은 맞습니다.
그러나 피고는 지난달 취업해 월급을 받기 시작했습니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 7050 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 0 MINUTE)),
  (53, 'D', 1, '피고 측 변호인입니다. 원고는 1년 전 먼저 "자리 남으니까 그냥 써"라고 말했습니다. 피고가 부탁한 것이 아니라 원고가 먼저 권한 것입니다.
민법 제609조는 사용대차를 한쪽이 상대방에게 무상으로 사용하게 하는 계약으로 정합니다. 원고는 대가 없이 쓰게 해 주었고, 피고는 그 말을 믿고 1년을 썼습니다.
피고는 앞으로 매달 나눠 내는 것에는 기꺼이 동의합니다. 다만 공짜라고 했던 지난 1년 치를 이제 와서 내라는 것은 처음 한 말과 다릅니다.', '피고 측 변호인입니다.
민법 제609조는 사용대차를 한쪽이 상대방에게 무상으로 사용하게 하는 계약으로 정합니다.
피고는 앞으로 매달 나눠 내는 것에는 기꺼이 동의합니다.', '[{"type":"LAW","ref":"민법 제609조","title":"사용대차의 의의","plain":"물건을 공짜로 빌려 쓰고 다 쓰면 돌려주기로 하는 약속입니다.","text":"제609조(사용대차의 의의) 사용대차는 당사자 일방이 상대방에게 무상으로 사용, 수익하게 하기 위하여 목적물을 인도할 것을 약정하고 상대방은 이를 사용, 수익한 후 그 물건을 반환할 것을 약정함으로써 그 효력이 생긴다.","url":"https://www.law.go.kr/법령/민법/제609조"}]', NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 7050 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 6 MINUTE)),
  (53, 'P', 2, '피고 측은 무상으로 쓰게 했다고 합니다. 맞습니다. 그러나 그 무상은 피고가 취업 준비생이라는 사정을 전제로 한 것이었습니다.
민법 제613조는 사용 기간의 약정이 없을 때 사용에 족한 기간이 지나면 빌려준 사람이 언제든 해지할 수 있다고 정합니다. 원고가 "그냥 써"라고 한 지 1년이 지났고, 피고의 사정도 달라졌습니다.
원고가 지난 1년 치를 말하는 것은 돈 때문이 아닙니다. 1년 동안 한 번도 고맙다는 말이나 나눠 내겠다는 말이 없었다는 서운함 때문입니다.', '피고 측은 무상으로 쓰게 했다고 합니다.
민법 제613조는 사용 기간의 약정이 없을 때 사용에 족한 기간이 지나면 빌려준 사람이 언제든 해지할 수 있다고 정합니다.
원고가 지난 1년 치를 말하는 것은 돈 때문이 아닙니다.', '[{"type":"LAW","ref":"민법 제613조","title":"차용물의 반환시기","plain":"공짜로 빌려 쓰는 것은 약속한 때까지, 약속이 없으면 쓸 만큼 쓴 뒤에는 빌려준 사람이 그만 쓰라고 할 수 있습니다.","text":"제613조(차용물의 반환시기) ①차주는 약정시기에 차용물을 반환하여야 한다. ②시기의 약정이 없는 경우에는 차주는 계약 또는 목적물의 성질에 의한 사용, 수익이 종료한 때에 반환하여야 한다. 그러나 사용, 수익에 족한 기간이 경과한 때에는 대주는 언제든지 계약을 해지할 수 있다.","url":"https://www.law.go.kr/법령/민법/제613조"}]', NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 7050 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 24 MINUTE)),
  (53, 'D', 2, '원고 측도 제613조를 말합니다. 그 조항은 빌려준 사람이 앞으로의 사용을 그만두게 할 수 있다는 것이지, 지난 사용의 값을 받을 수 있다는 것이 아닙니다.
피고가 1년 동안 이용료 이야기를 꺼내지 않은 것은, 원고가 그냥 쓰라고 했기 때문입니다. 공짜라고 한 것을 두고 매달 돈 이야기를 꺼내는 것이 오히려 어색했을 것입니다.
피고는 원고의 서운함을 이해합니다. 피고가 첫 월급으로 저녁을 산 것도 그동안의 고마움을 전하고 싶어서였습니다.', '원고 측도 제613조를 말합니다.
피고가 1년 동안 이용료 이야기를 꺼내지 않은 것은, 원고가 그냥 쓰라고 했기 때문입니다.
피고는 원고의 서운함을 이해합니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 7050 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 30 MINUTE)),
  (53, 'P', 3, '최종변론입니다. 원고는 첫 월급 저녁을 기억합니다. 고마웠습니다. 다만 그 자리에서 "이제 유튜브는 내가 낼게"라는 한마디가 있었다면 이 재판은 없었을 것입니다.
원고는 지난 1년 치를 꼭 받아야겠다는 것이 아닙니다. 피고가 이제 어른으로서 가족 요금제의 한 사람이 되기를 바랍니다.
"그냥 써"는 동생을 위한 말이었지, 영원히 유효한 약속은 아니었습니다.', '최종변론입니다.
원고는 지난 1년 치를 꼭 받아야겠다는 것이 아닙니다.
"그냥 써"는 동생을 위한 말이었지, 영원히 유효한 약속은 아니었습니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 7050 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 48 MINUTE)),
  (53, 'D', 3, '피고 측 최종변론입니다. 피고는 첫 월급 저녁 자리에서 그 한마디를 하지 못한 것이 아쉽습니다. 언니가 1년 동안 말없이 내 준 것을 당연하게 여겼던 것 같습니다.
피고는 이번 달부터 매달 자기 몫을 원고에게 보내겠습니다. 그리고 부모님 몫은 두 사람이 나눠 내자고 제안하고 싶습니다.
다만 지난 1년은 언니가 동생에게 준 선물로 남겨 두고 싶습니다. 그 선물에 고맙다는 말을 이제라도 하겠습니다.', '피고 측 최종변론입니다.
피고는 이번 달부터 매달 자기 몫을 원고에게 보내겠습니다.
다만 지난 1년은 언니가 동생에게 준 선물로 남겨 두고 싶습니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 7050 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 54 MINUTE)),
  (54, 'P', 1, '원고 측 변호인입니다. 원고는 피고가 단체 선물에서 빠진 것 자체를 문제 삼지 않습니다. 원고가 서운한 것은 그 뒤에 벌어진 일입니다.
생일 파티에서 피고의 20만 원짜리 향수가 먼저 열렸고, 다섯 명이 마음을 모은 15만 원짜리 스피커는 그 뒤에 열렸습니다. 생일자의 반응도, 사진 속 주인공도 향수였습니다.
원고와 친구들은 피고가 따로 할 거라는 말만 들었지, 더 비싼 선물을 준비하고 있다는 것은 몰랐습니다. 알았다면 단체 선물을 다시 생각했을 것입니다.', '원고 측 변호인입니다.
생일 파티에서 피고의 20만 원짜리 향수가 먼저 열렸고, 다섯 명이 마음을 모은 15만 원짜리 스피커는 그 뒤에 열렸습니다.
원고와 친구들은 피고가 따로 할 거라는 말만 들었지, 더 비싼 선물을 준비하고 있다는 것은 몰랐습니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 8100 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 0 MINUTE)),
  (54, 'D', 1, '피고 측 변호인입니다. 피고는 생일자와 중학교 때부터 알던 사이입니다. 다른 친구들과는 다른, 오래된 우정을 따로 표현하고 싶었습니다.
게다가 피고는 단체 선물 이야기가 나오기 전부터 향수를 사 두었습니다. 단체를 이기려고 비싼 선물을 고른 것이 아닙니다.
피고는 단톡방에 미리 빠진다고 말했습니다. 누구에게 얼마짜리 선물을 할지는 각자의 자유이고, 피고는 그 자유를 정직하게 썼습니다.', '피고 측 변호인입니다.
게다가 피고는 단체 선물 이야기가 나오기 전부터 향수를 사 두었습니다.
피고는 단톡방에 미리 빠진다고 말했습니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 8100 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 6 MINUTE)),
  (54, 'P', 2, '피고 측은 단체 선물 이야기 전부터 향수를 사 두었다고 합니다. 그렇다면 피고는 단톡방에서 "나는 이미 선물을 사 둬서 따로 할게"라고 말할 수 있었습니다.
피고가 한 말은 "너희끼리 해" 한마디였습니다. 그 말만으로는 원고와 친구들이 피고의 선물 크기를 알 수 없었고, 생일날 파티장에서 처음 비교당하게 되었습니다.
원고가 바라는 것은 돈을 맞추라는 것이 아니라, 같은 자리에서 선물을 줄 사람들끼리 최소한의 정보를 나눴어야 한다는 것입니다.', '피고 측은 단체 선물 이야기 전부터 향수를 사 두었다고 합니다.
피고가 한 말은 "너희끼리 해" 한마디였습니다.
원고가 바라는 것은 돈을 맞추라는 것이 아니라, 같은 자리에서 선물을 줄 사람들끼리 최소한의 정보를 나눴어야 한다는 것입니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 8100 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 24 MINUTE)),
  (54, 'D', 2, '원고 측은 "이미 사 뒀다고 말했어야 한다"고 합니다. 그런데 피고가 그렇게 말했다면, 원고와 친구들은 오히려 "그럼 우리가 초라해 보이잖아"라며 부담을 느꼈을 것입니다.
피고는 단체 선물이 초라해 보이게 할 생각이 없었습니다. 향수를 먼저 연 것도 생일자가 고른 순서였지, 피고가 정한 것이 아닙니다.
선물의 크기를 비교하는 것은 받는 사람이 아니라 주는 사람들입니다. 생일자는 두 선물을 모두 고마워했습니다.', '원고 측은 "이미 사 뒀다고 말했어야 한다"고 합니다.
피고는 단체 선물이 초라해 보이게 할 생각이 없었습니다.
선물의 크기를 비교하는 것은 받는 사람이 아니라 주는 사람들입니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 8100 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 30 MINUTE)),
  (54, 'P', 3, '최종변론입니다. 피고 측은 "비교하는 것은 주는 사람들"이라고 했습니다. 맞습니다. 그래서 원고는 주는 사람들끼리 그 비교를 피할 수 있도록 미리 말했어야 한다고 생각합니다.
원고는 피고의 오랜 우정을 존중합니다. 다만 다음에 같은 자리에서 선물을 할 때는, 따로 하더라도 "이 정도 생각하고 있어"라는 한마디를 나눠 주기를 바랍니다.
그 한마디가 단체를 들러리로 만들지 않는 배려입니다.', '최종변론입니다.
원고는 피고의 오랜 우정을 존중합니다.
그 한마디가 단체를 들러리로 만들지 않는 배려입니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 8100 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 48 MINUTE)),
  (54, 'D', 3, '피고 측 최종변론입니다. 피고는 원고와 친구들이 파티장에서 느꼈을 민망함을 이제 이해합니다. 그럴 줄 알았다면 다른 날 따로 줬을 것입니다.
그러나 피고가 선물을 정하고 따로 준 것 자체는 잘못이 아니라고 생각합니다. 친구마다 우정의 모양이 다르고, 그 모양에 맞는 선물이 있습니다.
다음부터 피고는 같은 자리라면 미리 말하고, 따로 주고 싶은 선물은 다른 날 건네겠습니다.', '피고 측 최종변론입니다.
그러나 피고가 선물을 정하고 따로 준 것 자체는 잘못이 아니라고 생각합니다.
다음부터 피고는 같은 자리라면 미리 말하고, 따로 주고 싶은 선물은 다른 날 건네겠습니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 8100 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 54 MINUTE)),
  (55, 'P', 1, '원고 측 변호인입니다. 원고는 3년 동안 키운 1미터 높이의 몬스테라를 2주 동안 피고에게 맡겼습니다. 물 주는 방법을 적은 메모도 함께 건넸습니다.
돌아와 보니 잎 대부분이 갈색으로 말라 있었고, 화원에서는 살리기 어렵다고 했습니다. 2주 만에 3년이 사라졌습니다.
원고는 피고를 비난하려는 것이 아닙니다. 다만 맡긴 물건이 망가져 돌아왔다면, 맡은 사람이 그 책임을 함께 져야 한다고 생각합니다.', '원고 측 변호인입니다.
돌아와 보니 잎 대부분이 갈색으로 말라 있었고, 화원에서는 살리기 어렵다고 했습니다.
원고는 피고를 비난하려는 것이 아닙니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 8400 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 0 MINUTE)),
  (55, 'D', 1, '피고 측 변호인입니다. 피고는 대가 없이 이웃의 부탁을 들어주었습니다. 2주 동안 네 번 물을 주었고, 줄 때마다 화분 사진을 찍어 두었습니다. 원고의 메모대로 일주일에 두 번입니다.
그리고 맡을 때 이미 아래쪽 잎 두세 장이 노랗게 변해 있었습니다. 그 사진도 남아 있습니다.
민법 제695조는 보수 없이 물건을 맡은 사람은 자기 재산과 동일한 주의로 보관하면 된다고 정합니다. 피고는 자기 화분을 돌보듯 원고의 화분을 돌봤습니다.', '피고 측 변호인입니다.
그리고 맡을 때 이미 아래쪽 잎 두세 장이 노랗게 변해 있었습니다.
민법 제695조는 보수 없이 물건을 맡은 사람은 자기 재산과 동일한 주의로 보관하면 된다고 정합니다.', '[{"type":"LAW","ref":"민법 제695조","title":"무상수치인의 주의의무","plain":"대가 없이 물건을 맡아 준 사람은 자기 물건을 챙기는 만큼만 주의하면 됩니다.","text":"제695조(무상수치인의 주의의무) 보수없이 임치를 받은 자는 임치물을 자기재산과 동일한 주의로 보관하여야 한다.","url":"https://www.law.go.kr/법령/민법/제695조"}]', NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 8400 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 6 MINUTE)),
  (55, 'P', 2, '피고 측은 메모대로 물을 주었다고 합니다. 그러나 원고의 메모에는 "흙이 마르면 듬뿍"이라는 말도 있었습니다. 피고의 거실은 남향이라 햇빛이 강했고, 그런 곳에서는 흙이 훨씬 빨리 마릅니다.
피고가 사진을 찍은 날짜를 보면, 마지막 물을 준 날과 원고가 돌아온 날 사이에 닷새가 비어 있습니다. 강한 햇빛 아래 닷새는 몬스테라에게 긴 시간입니다.
원고는 피고가 게을렀다고 말하는 것이 아닙니다. 맡은 환경에 맞게 조금 더 살폈다면 결과가 달랐을 것이라는 것입니다.', '피고 측은 메모대로 물을 주었다고 합니다.
피고가 사진을 찍은 날짜를 보면, 마지막 물을 준 날과 원고가 돌아온 날 사이에 닷새가 비어 있습니다.
원고는 피고가 게을렀다고 말하는 것이 아닙니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 8400 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 24 MINUTE)),
  (55, 'D', 2, '원고 측은 남향 거실과 닷새의 공백을 말합니다. 그러나 피고는 식물 전문가가 아니고, 원고도 맡길 때 햇빛에 대해서는 아무 말도 하지 않았습니다.
피고가 받은 안내는 일주일에 두 번이었고, 피고는 그대로 했습니다. 닷새의 공백도 원고가 돌아오는 날에 맞춰 물을 주려던 것이었습니다.
제695조가 무상으로 맡은 사람의 주의를 자기 재산과 같은 정도로 정한 것은, 호의로 맡은 사람에게 전문가의 책임을 지우지 않기 위해서입니다.', '원고 측은 남향 거실과 닷새의 공백을 말합니다.
피고가 받은 안내는 일주일에 두 번이었고, 피고는 그대로 했습니다.
제695조가 무상으로 맡은 사람의 주의를 자기 재산과 같은 정도로 정한 것은, 호의로 맡은 사람에게 전문가의 책임을 지우지 않기 위해서입니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 8400 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 30 MINUTE)),
  (55, 'P', 3, '최종변론입니다. 원고는 피고가 메모대로 하려고 애썼다는 것을 사진으로 확인했습니다. 그 점은 고맙게 생각합니다.
그럼에도 원고가 청구를 거두지 않은 것은, 3년 동안 키운 식물을 잃은 마음을 누구에게도 말할 수 없었기 때문입니다.
원고는 15만 원 전부가 아니더라도, 피고가 이 상실을 함께 아파해 주기를 바랐습니다.', '최종변론입니다.
그럼에도 원고가 청구를 거두지 않은 것은, 3년 동안 키운 식물을 잃은 마음을 누구에게도 말할 수 없었기 때문입니다.
원고는 15만 원 전부가 아니더라도, 피고가 이 상실을 함께 아파해 주기를 바랐습니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 8400 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 48 MINUTE)),
  (55, 'D', 3, '피고 측 최종변론입니다. 피고는 원고의 몬스테라가 3년을 함께한 식물이었다는 것을 알고 마음이 무거웠습니다. 사진을 찍은 것도, 혹시 무슨 일이 생기면 원고에게 잘 돌봤다는 것을 보여 주고 싶어서였습니다.
피고는 법적으로 물어 줄 책임은 없다고 생각합니다. 그러나 원고와 함께 화원에 가서 작은 몬스테라 하나를 고르고 싶습니다.
그 식물이 다시 3년을 자랄 때까지, 이번에는 피고가 옆집에서 응원하겠습니다.', '피고 측 최종변론입니다.
피고는 법적으로 물어 줄 책임은 없다고 생각합니다.
그 식물이 다시 3년을 자랄 때까지, 이번에는 피고가 옆집에서 응원하겠습니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 8400 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 54 MINUTE)),
  (56, 'P', 1, '원고 측 변호인입니다. 원고는 오전 내내 장을 보고 요리를 했습니다. 집들이 음식은 맛보다 "와 줘서 고맙다"는 마음을 담은 것입니다.
다른 친구들은 맛을 떠나 음식을 비웠는데, 피고만 두세 입 먹고 과일과 맥주로 옮겨 갔습니다. 원고는 그 모습을 집들이 내내 보고 있었습니다.
원고가 바라는 것은 억지로 다 먹으라는 것이 아니라, 초대한 사람의 수고를 생각해 조금 더 성의를 보여 달라는 것이었습니다.', '원고 측 변호인입니다.
다른 친구들은 맛을 떠나 음식을 비웠는데, 피고만 두세 입 먹고 과일과 맥주로 옮겨 갔습니다.
원고가 바라는 것은 억지로 다 먹으라는 것이 아니라, 초대한 사람의 수고를 생각해 조금 더 성의를 보여 달라는 것이었습니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 8580 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 0 MINUTE)),
  (56, 'D', 1, '피고 측 변호인입니다. 피고는 평소 싱겁게 먹고, 짠 음식을 먹으면 다음 날 얼굴이 붓습니다. 맛이 없어서가 아니라 몸에 맞지 않아서 덜 먹은 것입니다.
피고는 3만 원짜리 디퓨저를 들고 갔고, 집들이 내내 인테리어를 칭찬하고 설거지까지 도왔습니다. 성의는 음식을 먹는 것 하나로만 보이는 것이 아닙니다.
원고가 다음 날 "맛없었냐"고 물었을 때 피고는 거짓말 대신 "좀 짰다"고 솔직하게 말했습니다.', '피고 측 변호인입니다.
피고는 3만 원짜리 디퓨저를 들고 갔고, 집들이 내내 인테리어를 칭찬하고 설거지까지 도왔습니다.
원고가 다음 날 "맛없었냐"고 물었을 때 피고는 거짓말 대신 "좀 짰다"고 솔직하게 말했습니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 8580 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 6 MINUTE)),
  (56, 'P', 2, '피고 측은 성의를 다른 방식으로 보였다고 합니다. 원고도 디퓨저와 설거지에 고마워합니다. 그러나 집들이에서 주인이 가장 신경 쓴 것은 음식이었습니다.
피고는 짠 음식이 몸에 맞지 않았다면 그 자리에서 "나 요즘 싱겁게 먹어서 조금만 먹을게"라고 한마디만 하면 됐습니다. 아무 말 없이 숟가락을 내려놓으니 원고는 맛이 없어서라고 받아들일 수밖에 없었습니다.
그리고 다음 날 "솔직히 좀 짰어"라는 말은, 이미 서운한 사람에게 확인 도장을 찍은 셈이었습니다.', '피고 측은 성의를 다른 방식으로 보였다고 합니다.
피고는 짠 음식이 몸에 맞지 않았다면 그 자리에서 "나 요즘 싱겁게 먹어서 조금만 먹을게"라고 한마디만 하면 됐습니다.
그리고 다음 날 "솔직히 좀 짰어"라는 말은, 이미 서운한 사람에게 확인 도장을 찍은 셈이었습니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 8580 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 24 MINUTE)),
  (56, 'D', 2, '원고 측은 그 자리에서 말했어야 한다고 합니다. 그러나 친구 다섯 명 앞에서 "간이 세서 조금만 먹을게"라고 말하는 것이 오히려 원고를 더 민망하게 했을 것입니다.
피고는 원고를 배려해 조용히 덜 먹는 쪽을 골랐습니다. 다음 날의 솔직한 답도, 원고가 먼저 물었기 때문에 거짓말을 하지 않은 것입니다.
피고에게 억지로 먹거나 거짓말을 하라고 할 수는 없습니다. 두 가지 다 친구 사이의 성의라고 보기 어렵습니다.', '원고 측은 그 자리에서 말했어야 한다고 합니다.
피고는 원고를 배려해 조용히 덜 먹는 쪽을 골랐습니다.
피고에게 억지로 먹거나 거짓말을 하라고 할 수는 없습니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 8580 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 30 MINUTE)),
  (56, 'P', 3, '최종변론입니다. 원고는 이번 재판을 하며, 피고가 몸 때문에 덜 먹었다는 것을 처음 알았습니다. 그 사정을 알았다면 이렇게까지 서운하지는 않았을 것입니다.
결국 이 사건은 음식의 맛이 아니라 "왜 덜 먹는지 몰랐다"는 데서 시작됐습니다. 원고는 피고가 다음에 비슷한 자리에서 이유를 한마디 해 주기를 바랍니다.
원고는 다음 집들이 때 싱거운 메뉴 하나를 따로 준비하겠습니다.', '최종변론입니다.
결국 이 사건은 음식의 맛이 아니라 "왜 덜 먹는지 몰랐다"는 데서 시작됐습니다.
원고는 다음 집들이 때 싱거운 메뉴 하나를 따로 준비하겠습니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 8580 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 48 MINUTE)),
  (56, 'D', 3, '피고 측 최종변론입니다. 원고의 마지막 말에 피고도 마음이 풀립니다. 피고 역시 원고가 오전 내내 요리한 수고를 가볍게 본 것이 아닙니다.
피고는 다음부터 그런 자리에서 이유를 짧게라도 말하겠습니다. 그리고 원고 집에 다시 가게 되면, 이번에는 피고가 싱거운 반찬 하나를 들고 가겠습니다.
배심원 여러분, 억지로 먹지 않은 것이 성의가 없는 것은 아니었다고 판단해 주시길 바랍니다.', '피고 측 최종변론입니다.
피고는 다음부터 그런 자리에서 이유를 짧게라도 말하겠습니다.
배심원 여러분, 억지로 먹지 않은 것이 성의가 없는 것은 아니었다고 판단해 주시길 바랍니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 8580 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 54 MINUTE)),
  (57, 'P', 1, '원고 측 변호인입니다. 피고가 연 상자에는 원고의 이름과 호수가 분명히 적혀 있었습니다. 피고는 이름을 확인하지 않고 상자를 열었습니다.
민법 제734조는 부탁받지 않고 남의 일을 처리할 때 그 사람에게 가장 이익이 되는 방법으로, 그 사람의 뜻에 맞게 처리해야 한다고 정합니다. 남의 택배를 받은 사람에게 가장 이익이 되는 방법은 냉장고에 넣어 두고 알리는 것이지, 먹는 것이 아닙니다.
그 한우는 원고 부모님의 결혼기념일 선물이었습니다. 8만 원으로는 그 기념일을 다시 돌려받을 수 없습니다.', '원고 측 변호인입니다.
민법 제734조는 부탁받지 않고 남의 일을 처리할 때 그 사람에게 가장 이익이 되는 방법으로, 그 사람의 뜻에 맞게 처리해야 한다고 정합니다.
그 한우는 원고 부모님의 결혼기념일 선물이었습니다.', '[{"type":"LAW","ref":"민법 제734조","title":"사무관리의 내용","plain":"부탁받지 않았어도 남의 일을 대신 처리했다면, 그 사람에게 가장 이익이 되는 방식으로, 그 사람의 뜻에 맞게 처리해야 합니다.","text":"제734조(사무관리의 내용) ①의무없이 타인을 위하여 사무를 관리하는 자는 그 사무의 성질에 좇아 가장 본인에게 이익되는 방법으로 이를 관리하여야 한다. ②관리자가 본인의 의사를 알거나 알 수 있는 때에는 그 의사에 적합하도록 관리하여야 한다. ③관리자가 전2항의 규정에 위반하여 사무를 관리한 경우에는 과실없는 때에도 이로 인한 손해를 배상할 책임이 있다. 그러나 그 관리행위가 공공의 이익에 적합한 때에는 중대한 과실이 없으면 배상할 책임이 없다.","url":"https://www.law.go.kr/법령/민법/제734조"}]', NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 9660 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 0 MINUTE)),
  (57, 'D', 1, '피고 측 변호인입니다. 피고는 금요일 밤 늦게 문 앞에 놓인 아이스박스를 자기 택배로 착각해 열었습니다. 같은 층에서 비슷한 시기에 신선식품을 주문했기 때문입니다.
상자를 열었을 때 아이스팩은 이미 다 녹아 있었고, 옆집은 주말 내내 불이 꺼져 있었습니다. 피고는 월요일까지 두면 고기가 상할 거라고 판단했습니다.
피고는 숨기지 않고 먼저 연락했고, 8만 원을 보냈습니다. 버려질 뻔한 물건의 값을 치른 피고가 원고에게 손해를 끼쳤다고 보기는 어렵습니다.', '피고 측 변호인입니다.
상자를 열었을 때 아이스팩은 이미 다 녹아 있었고, 옆집은 주말 내내 불이 꺼져 있었습니다.
피고는 숨기지 않고 먼저 연락했고, 8만 원을 보냈습니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 9660 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 6 MINUTE)),
  (57, 'P', 2, '피고 측은 고기가 상할 것 같아서 먹었다고 합니다. 그렇다면 피고의 집 냉장고에 넣어 두기만 하면 됐습니다. 냉장고에 들어간 한우는 월요일까지 충분히 버텼을 것입니다.
또 피고는 원고가 주말 내내 집에 없다고 생각했다지만, 원고의 문 앞에 쪽지 한 장만 붙였어도 원고는 바로 연락했을 것입니다. 원고는 주말에 부모님 댁에 다녀왔을 뿐입니다.
그리고 피고가 보낸 8만 원은 원고가 낸 9만 원보다 적습니다. 원고는 그 돈이 얼마인지보다, 피고가 값을 스스로 정했다는 것이 더 불편합니다.', '피고 측은 고기가 상할 것 같아서 먹었다고 합니다.
또 피고는 원고가 주말 내내 집에 없다고 생각했다지만, 원고의 문 앞에 쪽지 한 장만 붙였어도 원고는 바로 연락했을 것입니다.
그리고 피고가 보낸 8만 원은 원고가 낸 9만 원보다 적습니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 9660 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 24 MINUTE)),
  (57, 'D', 2, '원고 측 말대로, 냉장고에 넣어 두고 쪽지를 붙이는 것이 더 나은 방법이었다는 것을 피고도 인정합니다. 당시 피고는 녹은 아이스팩을 보고 당황해 판단을 잘못했습니다.
8만 원은 피고가 같은 상품을 인터넷에서 찾아보고 보낸 금액입니다. 배송비와 포장비를 몰라서 차이가 생긴 것이지, 일부러 덜 보낸 것이 아닙니다. 피고는 차액 1만 원도 바로 보내겠습니다.
피고는 원고의 물건을 탐낸 것이 아니라, 버려질 것을 아까워했을 뿐입니다. 그 마음까지 나쁘게 보지 않아 주시길 바랍니다.', '원고 측 말대로, 냉장고에 넣어 두고 쪽지를 붙이는 것이 더 나은 방법이었다는 것을 피고도 인정합니다.
8만 원은 피고가 같은 상품을 인터넷에서 찾아보고 보낸 금액입니다.
피고는 원고의 물건을 탐낸 것이 아니라, 버려질 것을 아까워했을 뿐입니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 9660 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 30 MINUTE)),
  (57, 'P', 3, '최종변론입니다. 피고 측이 냉장고와 쪽지가 맞았다고 인정했고, 차액도 보내겠다고 했습니다. 원고는 돈 문제는 이제 정리됐다고 생각합니다.
원고가 마지막으로 바라는 것은 피고가 이 일을 "버려질 걸 먹은 것"이 아니라 "남의 선물을 먼저 묻지 않고 처리한 것"으로 받아들이는 것입니다. 형법 제366조까지 따질 생각은 없지만, 남의 물건은 아무리 상할 것 같아도 주인의 것입니다.
원고는 피고의 진심 어린 사과 한마디면 충분합니다.', '최종변론입니다.
원고가 마지막으로 바라는 것은 피고가 이 일을 "버려질 걸 먹은 것"이 아니라 "남의 선물을 먼저 묻지 않고 처리한 것"으로 받아들이는 것입니다.
원고는 피고의 진심 어린 사과 한마디면 충분합니다.', '[{"type":"LAW","ref":"형법 제366조","title":"재물손괴등","plain":"남의 물건을 부수거나 숨기는 등 쓸모를 없애면 처벌될 수 있습니다.","text":"제366조(재물손괴등) 타인의 재물, 문서 또는 전자기록등 특수매체기록을 손괴 또는 은닉 기타 방법으로 기 효용을 해한 자는 3년이하의 징역 또는 700만원 이하의 벌금에 처한다.","url":"https://www.law.go.kr/법령/형법/제366조"}]', NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 9660 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 48 MINUTE)),
  (57, 'D', 3, '피고 측 최종변론입니다. 피고는 원고의 말대로 남의 선물을 묻지 않고 처리한 것을 사과합니다. 상자의 이름을 확인하지 않은 것이 모든 일의 시작이었습니다.
피고는 차액을 보내고, 원고의 부모님께 죄송하다는 마음으로 작은 과일 바구니를 원고를 통해 전하고 싶습니다.
다음부터 피고는 문 앞의 택배를 열기 전에 이름부터 확인하겠습니다.', '피고 측 최종변론입니다.
피고는 차액을 보내고, 원고의 부모님께 죄송하다는 마음으로 작은 과일 바구니를 원고를 통해 전하고 싶습니다.
다음부터 피고는 문 앞의 택배를 열기 전에 이름부터 확인하겠습니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 9660 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 54 MINUTE)),
  (58, 'P', 1, '원고 측 변호인입니다. 원고는 퇴사하며 23쪽짜리 인수인계서를 남겼고, 퇴사 뒤 한 달 동안은 질문마다 답했습니다.
그런데 석 달 동안 받은 질문은 41건입니다. "한두 번"이 아니라 일주일에 서너 번입니다. 원고는 지금 다른 회사에서 일하는 사람입니다.
원고의 근로계약은 퇴사와 함께 끝났습니다. 원고가 바라는 것은 남은 질문을 회사가 공식적으로 정리해 한 번에 받는 것입니다.', '원고 측 변호인입니다.
그런데 석 달 동안 받은 질문은 41건입니다.
원고의 근로계약은 퇴사와 함께 끝났습니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 9900 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 0 MINUTE)),
  (58, 'D', 1, '피고 측 변호인입니다. 피고가 묻는 것은 원고가 남긴 인수인계서에 빠져 있는 내용입니다.
거래처별 예외 처리, 담당자 연락처, 과거에 구두로 합의한 내용은 원고만 알고 있습니다. 피고가 그것을 모르면 거래처 앞에서 실수할 수밖에 없습니다.
또 피고가 원고에게 묻는 것은 피고 마음대로가 아닙니다. 팀장이 "모르면 전임자에게 물어보라"고 했습니다. 피고도 회사 지시를 따른 것입니다.', '피고 측 변호인입니다.
거래처별 예외 처리, 담당자 연락처, 과거에 구두로 합의한 내용은 원고만 알고 있습니다.
또 피고가 원고에게 묻는 것은 피고 마음대로가 아닙니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 9900 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 6 MINUTE)),
  (58, 'P', 2, '피고 측은 팀장이 원고에게 물어보라고 했다고 합니다. 바로 그 점이 이 사건의 핵심입니다. 회사는 원고에게 아무런 요청도, 보상도 하지 않으면서 질문만 원고에게 떠넘기고 있습니다.
인수인계서에 빠진 내용이 있다면 회사가 원고에게 정식으로 연락해 한두 시간 시간을 잡으면 됩니다. 원고는 그런 요청이라면 거절할 생각이 없다고 했습니다.
피고의 사정은 이해합니다. 그러나 그 사정의 책임은 원고가 아니라 회사에 있습니다. 피고가 화를 내야 할 곳도 원고가 아니라 팀장입니다.', '피고 측은 팀장이 원고에게 물어보라고 했다고 합니다.
인수인계서에 빠진 내용이 있다면 회사가 원고에게 정식으로 연락해 한두 시간 시간을 잡으면 됩니다.
피고의 사정은 이해합니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 9900 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 24 MINUTE)),
  (58, 'D', 2, '원고 측은 회사가 정식으로 요청하면 응하겠다고 했습니다. 피고도 그 방식이 더 낫다는 데 동의합니다.
다만 피고가 말하고 싶은 것은, 41건 중 상당수가 원고가 빠뜨린 내용이었다는 점입니다. 인수인계가 처음부터 충분했다면 질문은 훨씬 적었을 것입니다.
원고도 그 책임을 일부 나눠야 합니다. "퇴사했으면 끝"이라는 말은 인수인계가 끝났을 때 할 수 있는 말입니다.', '원고 측은 회사가 정식으로 요청하면 응하겠다고 했습니다.
다만 피고가 말하고 싶은 것은, 41건 중 상당수가 원고가 빠뜨린 내용이었다는 점입니다.
원고도 그 책임을 일부 나눠야 합니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 9900 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 30 MINUTE)),
  (58, 'P', 3, '최종변론입니다. 피고 측은 인수인계가 충분하지 않았다고 합니다. 23쪽 인수인계서에 모든 예외를 다 담기는 어렵다는 것도 사실입니다.
그래서 원고는 마지막으로 한 번, 회사가 마련한 자리에서 남은 질문을 모두 받겠다고 제안합니다. 피고가 질문을 모아 오면 원고는 한 번에 답하고, 그 뒤의 연락은 받지 않겠습니다.
퇴사자에게도 퇴사 후의 생활이 있습니다. 끝을 정하는 것이 원고와 피고 모두를 위한 일입니다.', '최종변론입니다.
그래서 원고는 마지막으로 한 번, 회사가 마련한 자리에서 남은 질문을 모두 받겠다고 제안합니다.
퇴사자에게도 퇴사 후의 생활이 있습니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 9900 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 48 MINUTE)),
  (58, 'D', 3, '피고 측 최종변론입니다. 원고의 제안을 받아들이겠습니다. 피고는 남은 질문을 정리해 팀장을 통해 공식적으로 요청하겠습니다.
다만 피고는 원고가 처음 한 달 동안 성실히 답해 준 것에 고마움을 갖고 있습니다. 피고가 서운했던 것은 답이 줄어든 것보다 그 이유를 듣지 못한 것이었습니다.
이번 일을 계기로 피고도 회사에 인수인계 기간을 제대로 달라고 말하겠습니다.', '피고 측 최종변론입니다.
다만 피고는 원고가 처음 한 달 동안 성실히 답해 준 것에 고마움을 갖고 있습니다.
이번 일을 계기로 피고도 회사에 인수인계 기간을 제대로 달라고 말하겠습니다.', NULL, NULL, DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 9900 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 54 MINUTE)),
  (59, 'P', 1, '원고 측 변호인입니다. 원고가 문제 삼는 것은 AI가 아니라 "동의 없이 꺼냈다"는 사실입니다.
싸울 때 한 말은 둘만 본다는 믿음이 있어서 나오는 날것의 말입니다. 원고는 그 말이 캡처되어 다른 곳에 올라갔다는 것을 다음 날 우연히 알았습니다.
상대가 사람이든 프로그램이든, 원고의 이름과 얼굴과 화난 말이 원고가 모르는 곳으로 나갔다는 점은 같습니다.', '원고 측 변호인입니다.
싸울 때 한 말은 둘만 본다는 믿음이 있어서 나오는 날것의 말입니다.
상대가 사람이든 프로그램이든, 원고의 이름과 얼굴과 화난 말이 원고가 모르는 곳으로 나갔다는 점은 같습니다.', NULL, NULL, DATE_ADD(DATE_SUB(NOW(), INTERVAL 1740 MINUTE), INTERVAL 0 MINUTE)),
  (59, 'D', 1, '피고 측 변호인입니다. 피고는 싸움을 퍼뜨린 것이 아니라 자기 잘못을 확인하려고 했습니다.
피고는 친구들에게 캡처를 보여주지 않았습니다. 사람에게 털어놓으면 편을 들어줄 것 같아서, 오히려 편들지 않을 AI에게 물었습니다.
그리고 AI의 답을 보고 피고가 한 일은 먼저 사과하려고 한 것입니다. 이 질문은 관계를 해치려는 것이 아니라 고치려는 시도였습니다.', '피고 측 변호인입니다.
피고는 친구들에게 캡처를 보여주지 않았습니다.
그리고 AI의 답을 보고 피고가 한 일은 먼저 사과하려고 한 것입니다.', NULL, NULL, DATE_ADD(DATE_SUB(NOW(), INTERVAL 1740 MINUTE), INTERVAL 6 MINUTE)),
  (59, 'P', 2, '피고 측은 "편들지 않을 AI라서 물었다"고 합니다. 그런데 그 판단을 피고 혼자 내렸다는 것이 문제입니다.
원고에게 "우리 싸움을 AI한테 물어봐도 될까?"라고 한 번만 물었다면, 원고는 어쩌면 같이 보자고 했을지도 모릅니다. 피고는 그 기회를 원고에게 주지 않았습니다.
또 캡처에는 원고의 이름과 프로필 사진이 그대로 있었습니다. 피고는 최소한 그것만은 가릴 수 있었습니다.', '피고 측은 "편들지 않을 AI라서 물었다"고 합니다.
원고에게 "우리 싸움을 AI한테 물어봐도 될까?"라고 한 번만 물었다면, 원고는 어쩌면 같이 보자고 했을지도 모릅니다.
또 캡처에는 원고의 이름과 프로필 사진이 그대로 있었습니다.', NULL, NULL, DATE_ADD(DATE_SUB(NOW(), INTERVAL 1740 MINUTE), INTERVAL 24 MINUTE)),
  (59, 'D', 2, '원고 측은 "같이 보자고 했을지도 모른다"고 합니다. 싸운 다음 날 그런 대화를 차분하게 나눌 수 있었다면 애초에 고민할 필요도 없었을 것입니다.
피고는 원고의 말을 들어 보니 이름과 사진을 가리지 않은 것은 생각이 짧았다고 인정합니다. 그 부분은 사과할 수 있습니다.
그러나 혼자 고민하는 방법을 고른 것까지 잘못이라고 한다면, 싸운 뒤 일기를 쓰는 것도, 상담 책을 펴는 것도 다 원고 동의가 필요해집니다.', '원고 측은 "같이 보자고 했을지도 모른다"고 합니다.
피고는 원고의 말을 들어 보니 이름과 사진을 가리지 않은 것은 생각이 짧았다고 인정합니다.
그러나 혼자 고민하는 방법을 고른 것까지 잘못이라고 한다면, 싸운 뒤 일기를 쓰는 것도, 상담 책을 펴는 것도 다 원고 동의가 필요해집니다.', NULL, NULL, DATE_ADD(DATE_SUB(NOW(), INTERVAL 1740 MINUTE), INTERVAL 30 MINUTE)),
  (59, 'P', 3, '최종변론입니다. 피고 측의 일기 비유는 한 가지가 다릅니다. 일기에는 원고의 이름과 얼굴과 말이 캡처되어 들어가지 않습니다.
원고는 피고가 고민한 것을 탓하지 않습니다. 원고가 바라는 것은, 둘 사이의 대화를 어딘가에 올리기 전에 한 번은 묻는다는 약속입니다.
이 약속은 AI든 친구든 상담사든 똑같이 적용되는 둘만의 규칙입니다.', '최종변론입니다.
원고는 피고가 고민한 것을 탓하지 않습니다.
이 약속은 AI든 친구든 상담사든 똑같이 적용되는 둘만의 규칙입니다.', NULL, NULL, DATE_ADD(DATE_SUB(NOW(), INTERVAL 1740 MINUTE), INTERVAL 48 MINUTE)),
  (59, 'D', 3, '피고 측 최종변론입니다. 피고는 이름과 사진을 가리지 않은 것을 사과했고, 앞으로 둘의 대화를 어디에 올리기 전에 묻겠다는 약속도 받아들일 수 있습니다.
다만 피고가 AI에게 물은 이유가 "이기려고"가 아니라 "내가 틀렸나 확인하려고"였다는 것만은 기억해 주시기 바랍니다. 그 결과 피고가 한 일은 먼저 사과하는 것이었습니다.
배심원 여러분께서 이 질문의 목적을 함께 봐 주시기 바랍니다.', '피고 측 최종변론입니다.
다만 피고가 AI에게 물은 이유가 "이기려고"가 아니라 "내가 틀렸나 확인하려고"였다는 것만은 기억해 주시기 바랍니다.
배심원 여러분께서 이 질문의 목적을 함께 봐 주시기 바랍니다.', NULL, NULL, DATE_ADD(DATE_SUB(NOW(), INTERVAL 1740 MINUTE), INTERVAL 54 MINUTE)),
  (60, 'P', 1, '재판장님, 원고 측 변호인입니다. 원고는 운동을 멈춘 것이 아니라 세트 사이 휴식을 길게 가졌을 뿐입니다.
벤치프레스는 무게를 다룬 뒤 어깨를 풀고 물을 마시는 시간이 필요한 운동이고, 원고는 같은 층 정수기와 스트레칭 존에 있었습니다. 헬스장 밖으로 나간 것도, 다른 기구를 쓴 것도 아닙니다.
수건은 헬스장에서 통용되는 "사용 중" 표시입니다. 표시를 치우려면 적어도 그 주인이 어디 있는지는 확인했어야 합니다.', '재판장님, 원고 측 변호인입니다.
벤치프레스는 무게를 다룬 뒤 어깨를 풀고 물을 마시는 시간이 필요한 운동이고, 원고는 같은 층 정수기와 스트레칭 존에 있었습니다.
수건은 헬스장에서 통용되는 "사용 중" 표시입니다.', NULL, NULL, DATE_ADD(DATE_SUB(NOW(), INTERVAL 1380 MINUTE), INTERVAL 0 MINUTE)),
  (60, 'D', 1, '피고 측 변호인입니다. 피고는 원고의 수건을 함부로 치운 것이 아니라 15분을 기다린 뒤 주변에 물어보고 옮겼습니다.
진술서에 적힌 대로 피고는 "이거 쓰시는 분 있어요?"라고 두세 명에게 물었고, 수건은 개어서 선반에 올려두었습니다. 물건을 버리거나 바닥에 던진 사실은 없습니다.
저녁 8시는 헬스장이 가장 붐비는 시간입니다. 사람이 없는 기구를 수건 한 장으로 붙잡아두는 것은 다른 회원 모두의 시간을 빼앗는 일입니다.', '피고 측 변호인입니다.
진술서에 적힌 대로 피고는 "이거 쓰시는 분 있어요?"라고 두세 명에게 물었고, 수건은 개어서 선반에 올려두었습니다.
저녁 8시는 헬스장이 가장 붐비는 시간입니다.', NULL, NULL, DATE_ADD(DATE_SUB(NOW(), INTERVAL 1380 MINUTE), INTERVAL 6 MINUTE)),
  (60, 'P', 2, '피고 측은 "주변에 물어봤다"고 합니다. 그런데 피고가 물어본 사람들은 원고를 알 리 없는 다른 회원들이었습니다.
원고가 있던 스트레칭 존은 벤치에서 열 걸음 거리이고, 피고가 한 번만 둘러보며 "이 수건 주인 계세요?"라고 크게 물었다면 원고는 바로 대답했을 것입니다. 옆 사람에게 묻는 것과 주인을 찾는 것은 다릅니다.
또 피고 측이 근거로 든 안내문의 뒷부분은 "사용 중이 아니면 양보해 주세요"입니다. 양보를 부탁하는 규칙이지, 남이 물건을 먼저 치워도 된다는 규칙이 아닙니다.', '피고 측은 "주변에 물어봤다"고 합니다.
원고가 있던 스트레칭 존은 벤치에서 열 걸음 거리이고, 피고가 한 번만 둘러보며 "이 수건 주인 계세요?"라고 크게 물었다면 원고는 바로 대답했을 것입니다.
또 피고 측이 근거로 든 안내문의 뒷부분은 "사용 중이 아니면 양보해 주세요"입니다.', NULL, NULL, DATE_ADD(DATE_SUB(NOW(), INTERVAL 1380 MINUTE), INTERVAL 24 MINUTE)),
  (60, 'D', 2, '원고 측은 안내문의 뒷부분만 읽었습니다. 앞부분은 분명히 "기구 위 개인 물품으로 자리 맡기 금지"입니다.
원고는 15분 동안 벤치를 쓰지 않았습니다. 세트 사이 휴식이 보통 1~3분이라는 것은 헬스장을 다니는 사람이라면 누구나 아는 상식이고, 15분은 휴식이 아니라 자리를 비운 것입니다.
원고는 "열 걸음 거리"라고 하지만, 그 열 걸음 동안 원고도 벤치를 한 번 돌아볼 수 있었습니다. 피고만 주인을 찾을 의무를 지는 것은 공평하지 않습니다.', '원고 측은 안내문의 뒷부분만 읽었습니다.
원고는 15분 동안 벤치를 쓰지 않았습니다.
원고는 "열 걸음 거리"라고 하지만, 그 열 걸음 동안 원고도 벤치를 한 번 돌아볼 수 있었습니다.', NULL, NULL, DATE_ADD(DATE_SUB(NOW(), INTERVAL 1380 MINUTE), INTERVAL 30 MINUTE)),
  (60, 'P', 3, '마지막으로 한 가지만 말씀드리겠습니다. 이 사건은 15분이라는 숫자보다, 물건을 치우기 전에 무엇을 했어야 하는지의 문제입니다.
원고도 15분이 짧지 않았다는 것은 인정합니다. 그래서 원고가 바라는 것은 사과나 배상이 아니라 "수건 주인을 직접 찾는 한 번의 확인"이 기본 매너라는 판단입니다.
그 확인이 있었다면 원고는 자리를 바로 내줬을 것이고, 두 사람이 얼굴을 붉힐 일도 없었습니다.', '마지막으로 한 가지만 말씀드리겠습니다.
원고도 15분이 짧지 않았다는 것은 인정합니다.
그 확인이 있었다면 원고는 자리를 바로 내줬을 것이고, 두 사람이 얼굴을 붉힐 일도 없었습니다.', NULL, NULL, DATE_ADD(DATE_SUB(NOW(), INTERVAL 1380 MINUTE), INTERVAL 48 MINUTE)),
  (60, 'D', 3, '피고 측 최종변론입니다. 원고 측은 마지막에 "15분이 짧지 않았다"고 인정했습니다.
그렇다면 남은 쟁점은 피고가 확인을 충분히 했느냐 하나입니다. 피고는 기다렸고, 물었고, 수건을 개어 두었습니다. 혼잡한 헬스장에서 이보다 더 정중하게 하기는 어렵습니다.
이 판결이 "수건만 있으면 몇 분이든 내 자리"라는 선례가 되지 않기를 바랍니다. 피고의 손을 들어주시기 바랍니다.', '피고 측 최종변론입니다.
그렇다면 남은 쟁점은 피고가 확인을 충분히 했느냐 하나입니다.
이 판결이 "수건만 있으면 몇 분이든 내 자리"라는 선례가 되지 않기를 바랍니다.', NULL, NULL, DATE_ADD(DATE_SUB(NOW(), INTERVAL 1380 MINUTE), INTERVAL 54 MINUTE)),
  (61, 'P', 1, '원고 측 변호인입니다. 원고가 쓴 쿠폰은 원고가 수년간 같은 앱을 쓰며 등급을 올려 받은 혜택입니다. 다른 동기들의 지갑에서 나온 것이 아닙니다.
원고가 쿠폰을 쓰지 않았다면 네 사람은 12만 원을 3만 원씩 냈을 것입니다. 원고가 요청한 금액은 원래 냈어야 할 금액 그대로입니다.
동기들은 손해 본 것이 하나도 없습니다. 원고는 자기 혜택을 자기 몫으로 가져간 것뿐입니다.', '원고 측 변호인입니다.
원고가 쿠폰을 쓰지 않았다면 네 사람은 12만 원을 3만 원씩 냈을 것입니다.
동기들은 손해 본 것이 하나도 없습니다.', NULL, NULL, DATE_ADD(DATE_SUB(NOW(), INTERVAL 1080 MINUTE), INTERVAL 0 MINUTE)),
  (61, 'D', 1, '피고 측 변호인입니다. 네 사람이 실제로 낸 돈은 10만 원입니다. 10만 원을 넷이 나누면 2만 5천 원입니다. 원고는 실제 결제액보다 2만 원을 더 받으려 하고 있습니다.
그리고 쿠폰을 쓴다는 것을 다른 동기들은 결제하는 순간에야 알았습니다. 원고가 쿠폰을 자기 몫으로 할 생각이었다면 식사 전에 말했어야 합니다.
같이 먹은 자리의 할인은 같이 먹은 사람들의 할인입니다.', '피고 측 변호인입니다.
그리고 쿠폰을 쓴다는 것을 다른 동기들은 결제하는 순간에야 알았습니다.
같이 먹은 자리의 할인은 같이 먹은 사람들의 할인입니다.', NULL, NULL, DATE_ADD(DATE_SUB(NOW(), INTERVAL 1080 MINUTE), INTERVAL 6 MINUTE)),
  (61, 'P', 2, '피고 측은 "실제 낸 돈은 10만 원"이라고 합니다. 그런데 그 10만 원이 된 이유가 원고의 쿠폰입니다. 쿠폰은 원고가 가진 일종의 상품권과 같습니다.
만약 원고가 1만 원짜리 상품권을 꺼내 결제에 보탰다면, 동기들은 그 1만 원을 원고에게 갚아야 한다고 생각할 것입니다. 쿠폰도 다르지 않습니다.
미리 말하지 않았다는 점은 원고도 아쉽게 생각합니다. 하지만 미리 말하지 않았다고 원고의 쿠폰이 모두의 것이 되지는 않습니다.', '피고 측은 "실제 낸 돈은 10만 원"이라고 합니다.
만약 원고가 1만 원짜리 상품권을 꺼내 결제에 보탰다면, 동기들은 그 1만 원을 원고에게 갚아야 한다고 생각할 것입니다.
미리 말하지 않았다는 점은 원고도 아쉽게 생각합니다.', NULL, NULL, DATE_ADD(DATE_SUB(NOW(), INTERVAL 1080 MINUTE), INTERVAL 24 MINUTE)),
  (61, 'D', 2, '원고 측의 상품권 비유는 한 가지가 다릅니다. 상품권은 원고가 돈을 주고 샀지만, 쿠폰은 원고가 돈을 내지 않고 받은 혜택입니다.
그리고 이 쿠폰은 "이 식사"에만 쓸 수 있었습니다. 원고 혼자 먹었다면 12만 원이 나오지도 않았고 2만 원 할인 조건도 채우지 못했을 수 있습니다. 할인은 넷이 함께 만든 결제 금액 위에서 생긴 것입니다.
피고 측은 반반을 제안할 수 있습니다. 할인 2만 원 중 1만 원은 쿠폰 주인인 원고 몫, 1만 원은 넷이 나누는 것입니다.', '원고 측의 상품권 비유는 한 가지가 다릅니다.
그리고 이 쿠폰은 "이 식사"에만 쓸 수 있었습니다.
피고 측은 반반을 제안할 수 있습니다.', NULL, NULL, DATE_ADD(DATE_SUB(NOW(), INTERVAL 1080 MINUTE), INTERVAL 30 MINUTE)),
  (61, 'P', 3, '최종변론입니다. 피고 측이 마지막에 할인을 반반 나누자고 제안했습니다. 원고는 이 재판의 결론이 어디로 가든 그 제안을 진지하게 생각해 보겠습니다.
다만 원고가 지키고 싶은 원칙은, 내 혜택을 같이 쓰는 자리에 꺼냈다고 해서 자동으로 모두의 것이 되지는 않는다는 것입니다. 그 원칙이 무너지면 앞으로 누구도 자기 쿠폰을 꺼내지 않을 것입니다.
배심원 여러분, 쿠폰을 꺼낸 사람이 손해 보지 않는 판단을 부탁드립니다.', '최종변론입니다.
다만 원고가 지키고 싶은 원칙은, 내 혜택을 같이 쓰는 자리에 꺼냈다고 해서 자동으로 모두의 것이 되지는 않는다는 것입니다.
배심원 여러분, 쿠폰을 꺼낸 사람이 손해 보지 않는 판단을 부탁드립니다.', NULL, NULL, DATE_ADD(DATE_SUB(NOW(), INTERVAL 1080 MINUTE), INTERVAL 48 MINUTE)),
  (61, 'D', 3, '피고 측 최종변론입니다. 원고 측의 말대로 쿠폰을 꺼낸 사람이 손해 봐서는 안 됩니다. 하지만 같이 먹은 사람들이 쿠폰의 존재조차 모른 채 정가를 내는 것도 공정하지 않습니다.
피고가 제안한 반반은 원고의 혜택도, 함께 먹은 자리도 존중하는 방법입니다. 1인당 2만 7,500원이면 원고는 1만 원을, 동기들은 각자 2,500원을 아낍니다.
다음부터는 식사 전에 "내 쿠폰 쓸게, 할인은 이렇게 나누자"라고 먼저 정하면 이런 재판도 필요 없을 것입니다.', '피고 측 최종변론입니다.
피고가 제안한 반반은 원고의 혜택도, 함께 먹은 자리도 존중하는 방법입니다.
다음부터는 식사 전에 "내 쿠폰 쓸게, 할인은 이렇게 나누자"라고 먼저 정하면 이런 재판도 필요 없을 것입니다.', NULL, NULL, DATE_ADD(DATE_SUB(NOW(), INTERVAL 1080 MINUTE), INTERVAL 54 MINUTE)),
  (62, 'P', 1, '원고 측 변호인입니다. 원고는 한 달 사이 택배를 두 번 잃어버렸습니다. 도어캠은 원고 집 앞에서 일어나는 일을 확인하려고 단 최소한의 장치입니다.
복도가 좁아서 옆집 문이 화면 끝에 함께 잡히는 것은 원고가 의도한 것이 아닙니다. 원고는 그 영상을 옆집을 지켜보는 데 쓴 적이 없습니다.
원고가 각도를 바꾸면 택배를 놓는 자리가 화면 밖으로 나갈 수 있습니다. 원고는 자기 집의 안전을 포기하고 싶지 않습니다.', '원고 측 변호인입니다.
복도가 좁아서 옆집 문이 화면 끝에 함께 잡히는 것은 원고가 의도한 것이 아닙니다.
원고가 각도를 바꾸면 택배를 놓는 자리가 화면 밖으로 나갈 수 있습니다.', NULL, NULL, DATE_ADD(DATE_SUB(NOW(), INTERVAL 840 MINUTE), INTERVAL 0 MINUTE)),
  (62, 'D', 1, '피고 측 변호인입니다. 피고는 혼자 사는 사람입니다. 피고가 언제 나가고, 언제 들어오고, 누구와 함께 오는지가 옆집 휴대폰에 20초씩 매번 기록되고 있습니다.
원고가 그 영상을 나쁘게 쓰지 않는다는 것을 피고도 믿고 싶습니다. 그러나 기록이 남는다는 사실만으로도 혼자 사는 피고에게는 큰 불안입니다.
피고는 도어캠을 떼어 달라는 것이 아닙니다. 각도를 조금만 왼쪽으로 돌려 피고의 문이 찍히지 않게 해 달라는 것입니다.', '피고 측 변호인입니다.
원고가 그 영상을 나쁘게 쓰지 않는다는 것을 피고도 믿고 싶습니다.
피고는 도어캠을 떼어 달라는 것이 아닙니다.', NULL, NULL, DATE_ADD(DATE_SUB(NOW(), INTERVAL 840 MINUTE), INTERVAL 6 MINUTE)),
  (62, 'P', 2, '피고 측은 각도를 "조금만" 돌리면 된다고 합니다. 원고가 직접 돌려 보니, 피고의 문이 화면에서 빠지는 순간 원고 집 문 앞 택배 자리의 절반도 함께 빠졌습니다. 복도가 좁아 두 집 문 사이가 1m도 되지 않기 때문입니다.
원고는 피고의 불안을 가볍게 보지 않습니다. 그래서 원고는 다른 방법을 제안합니다. 도어캠 앱에는 화면 일부를 가리는 "사생활 영역" 기능이 있습니다. 피고 집 문 부분을 검게 가리면 각도는 그대로 두고도 피고 문은 녹화되지 않습니다.
원고는 오늘 그 설정을 하고, 설정 화면을 피고에게 보여줄 수 있습니다.', '피고 측은 각도를 "조금만" 돌리면 된다고 합니다.
원고는 피고의 불안을 가볍게 보지 않습니다.
원고는 오늘 그 설정을 하고, 설정 화면을 피고에게 보여줄 수 있습니다.', NULL, NULL, DATE_ADD(DATE_SUB(NOW(), INTERVAL 840 MINUTE), INTERVAL 24 MINUTE)),
  (62, 'D', 2, '원고 측의 사생활 영역 제안은 피고도 좋은 방법이라고 생각합니다. 피고가 바랐던 것은 원고의 보안을 해치는 것이 아니라, 피고의 출입이 기록되지 않는 것이었습니다.
다만 피고는 한 가지를 더 부탁하고 싶습니다. 원고의 도어캠이 복도 소리까지 녹음하는지 확인해 주시기 바랍니다. 화면을 가려도 피고의 목소리와 대화가 녹음된다면 불안은 그대로입니다.
또 그동안 이미 녹화된 영상 중 피고 집 출입이 담긴 것이 있다면 지워 주시기를 바랍니다.', '원고 측의 사생활 영역 제안은 피고도 좋은 방법이라고 생각합니다.
다만 피고는 한 가지를 더 부탁하고 싶습니다.
또 그동안 이미 녹화된 영상 중 피고 집 출입이 담긴 것이 있다면 지워 주시기를 바랍니다.', NULL, NULL, DATE_ADD(DATE_SUB(NOW(), INTERVAL 840 MINUTE), INTERVAL 30 MINUTE)),
  (62, 'P', 3, '최종변론입니다. 원고는 피고의 두 가지 부탁을 모두 받아들입니다. 오늘 사생활 영역을 설정하고, 녹음 기능은 끄겠습니다. 저장된 영상 중 피고가 찍힌 것도 지우겠습니다.
원고가 처음 각도 변경을 거절한 것은 피고를 무시해서가 아니라, 택배 자리가 사라질까 걱정해서였습니다. 이제 그 걱정과 피고의 불안을 함께 풀 방법을 찾았습니다.
원고는 쪽지 대신 직접 이야기해 준 피고에게 고맙습니다.', '최종변론입니다.
원고가 처음 각도 변경을 거절한 것은 피고를 무시해서가 아니라, 택배 자리가 사라질까 걱정해서였습니다.
원고는 쪽지 대신 직접 이야기해 준 피고에게 고맙습니다.', NULL, NULL, DATE_ADD(DATE_SUB(NOW(), INTERVAL 840 MINUTE), INTERVAL 48 MINUTE)),
  (62, 'D', 3, '피고 측 최종변론입니다. 원고가 사생활 영역, 녹음 끄기, 영상 삭제까지 받아들여 주셔서 피고는 크게 안심했습니다.
피고도 원고의 택배 도난 걱정을 이해합니다. 앞으로 원고 집 앞에서 수상한 사람을 보면 피고도 바로 알리겠습니다.
이웃의 보안과 이웃의 사생활은 함께 지킬 수 있다는 것을 이번 재판이 보여 주었으면 합니다.', '피고 측 최종변론입니다.
피고도 원고의 택배 도난 걱정을 이해합니다.
이웃의 보안과 이웃의 사생활은 함께 지킬 수 있다는 것을 이번 재판이 보여 주었으면 합니다.', NULL, NULL, DATE_ADD(DATE_SUB(NOW(), INTERVAL 840 MINUTE), INTERVAL 54 MINUTE));

INSERT INTO verdict (case_id, instance, ruling, order_text, reason, penalty, cited_precedents, public_stats, cited_laws, planner_trace, jury_result, jury_p, jury_d, jury_settle, is_matched, created_at) VALUES
  (23, 1, 'D', '원고의 청구를 기각한다. 다만 피고는 원고의 수고에 대해 고마움을 전하는 자리를 따로 마련할 것을 권고한다.', '[{"issue":"줄을 서 준 대가로 리셀 수익을 나눠야 하는가","judgment":"피고는 줄 서기를 부탁하며 운동화 값을 미리 보냈고, 약속한 저녁을 샀다. 부탁할 당시 되팔 계획이나 수익 배분에 대한 이야기는 없었다. 민법 제686조에 따르면 일을 맡아 처리해 준 사람은 특별한 약정이 없으면 보수를 청구하지 못하므로, 나중에 생긴 수익의 30%를 청구할 근거는 없다."},{"issue":"피고가 수익을 알리지 않은 점을 어떻게 볼 것인가","judgment":"피고가 큰 수익을 얻고도 원고에게 먼저 알리지 않은 것은 원고의 서운함을 키운 사정이다. 법적인 의무는 아니지만, 원고의 새벽 4시간이 이 거래의 출발점이었다는 점은 피고도 인정하고 있다."}]', '🥩 피고는 이번 주 안에 원고에게 고기 한 번 쏘기 (리셀 수익에 맞는 급으로)', '[]', '[]', '[{"ref":"민법 제686조","title":"수임인의 보수청구권","excerpt":"제686조(수임인의 보수청구권) ①수임인은 특별한 약정이 없으면 위임인에 대하여 보수를 청구하지 못한다. ②수임인이 보수를 받을 경우에는 위임사무를 완료한 후가 아니면 이를 청구하지 못한다. 그러나 기간으로 보수를 정한 때에는 그 기간이 경과한 후에 이를 청구할 수 있다. ③수임인이 위임사무를 처리하는 중에 수임인의 책임없는 사유로 인하여 위임이 종료된 때…","url":"https://www.law.go.kr/법령/민법/제686조"}]', '{"trace":["1. getCaseSummary, getStatement(A/B 익명), getArguments","2. extractIssues → 2개 [MONEY, PROMISE]","3. searchPrecedents x2 → 판례 0건","3-1. searchLaws x1 → 조문 1건 [민법 제686조]","4. [MONEY] \\"줄을 서 준 대가로 리셀 수익을 나눠야 하는가\\" - webSearch, getPublicStats 건너뜀","4. [PROMISE] \\"피고가 수익을 알리지 않은 점을 어떻게 볼 것인가\\" - webSearch, getPublicStats 건너뜀","5. getCategoryStats(돈)","6. judge → 판결문 작성"],"aiUsed":true}', 'D', 8, 11, 5, 1, DATE_ADD(@lw, INTERVAL -26160 MINUTE)),
  (24, 1, 'D', '원고의 청구를 기각한다.', '[{"issue":"버린 의자에 원고의 권리가 남아 있는가","judgment":"원고는 피고의 물음에 버린다고 답했고, 대형폐기물 스티커를 붙여 내놓았다. 원고가 소유권을 포기한 의자는 주인 없는 물건이 되었고, 민법 제252조에 따라 이를 소유의 의사로 가져간 피고가 소유권을 취득했다. 나중에 의자의 가치가 밝혀졌다는 사정만으로 원고의 권리가 되살아나지는 않는다."},{"issue":"피고가 가치를 알고도 알리지 않은 점을 어떻게 볼 것인가","judgment":"피고가 가치를 알게 된 뒤 원고에게 알렸다면 서운함을 줄일 수 있었을 것이다. 그러나 피고가 처음부터 가치를 알고 원고를 속였다고 볼 사정은 없고, 판매 가격에는 피고가 들인 수리비와 수고도 들어 있다."}]', '🪑 원고는 다음 이사 때 버리기 전 검색 한 번, 피고는 그 검색을 도와주기', '[]', '[]', '[{"ref":"민법 제252조","title":"무주물의 귀속","excerpt":"제252조(무주물의 귀속) ①무주의 동산을 소유의 의사로 점유한 자는 그 소유권을 취득한다. ②무주의 부동산은 국유로 한다. ③야생하는 동물은 무주물로 하고 사양하는 야생동물도 다시 야생상태로 돌아가면 무주물로 한다.","url":"https://www.law.go.kr/법령/민법/제252조"}]', '{"trace":["1. getCaseSummary, getStatement(A/B 익명), getArguments","2. extractIssues → 2개 [PROPERTY, RELATION]","3. searchPrecedents x2 → 판례 0건","3-1. searchLaws x1 → 조문 1건 [민법 제252조]","4. [PROPERTY] \\"버린 의자에 원고의 권리가 남아 있는가\\" - webSearch, getPublicStats 건너뜀","4. [RELATION] \\"피고가 가치를 알고도 알리지 않은 점을 어떻게 볼 것인…\\" - webSearch, getPublicStats 건너뜀","5. getCategoryStats(친구)","6. judge → 판결문 작성"],"aiUsed":true}', 'D', 6, 14, 4, 1, DATE_ADD(@lw, INTERVAL -23220 MINUTE)),
  (25, 1, 'P', '피고는 친구 단톡방에서 원고에게 사과하고, 결혼식 영상 원본에서 해당 사진을 뺀 수정본을 기존에 공유한 사람들에게 다시 보낸다.', '[{"issue":"친구끼리 공유한 사진을 결혼식에서 써도 되는가","judgment":"공유 앨범은 친구 다섯 명이 서로 보기 위해 만든 공간이다. 그 사진을 하객 200명 앞에 공개하는 것은 앨범을 만든 목적을 벗어나는 이용이므로, 사진 속 원고에게 미리 동의를 구했어야 한다. 피고도 이 점을 인정했다."},{"issue":"원고의 웃음을 동의로 볼 수 있는가","judgment":"하객이 모인 결혼식에서 사진 속 당사자가 불쾌감을 드러내기는 어렵다. 원고가 웃는 것처럼 보였다는 사정만으로 사진 공개에 동의했다고 볼 수 없다. 다만 피고에게 원고를 망신 주려는 의도가 있었다고 볼 사정도 없다."},{"issue":"사과와 삭제의 범위","judgment":"사진은 친구 단톡방의 공유 앨범에서 나왔으므로 같은 단톡방에서 사과하는 것이 적절하다. 영상 원본은 이미 일부에게 공유되었으므로, 사진을 뺀 수정본을 같은 사람들에게 다시 보내는 것으로 족하다."}]', '📸 피고는 공유 앨범에 "결혼식용 사진 쓸 때는 본인한테 먼저 묻기" 공지 올리기', '[]', '[]', NULL, '{"trace":["1. getCaseSummary, getStatement(A/B 익명), getArguments","2. extractIssues → 3개 [PRIVACY, RELATION]","3. searchPrecedents x3 → 판례 0건","4. [PRIVACY] \\"친구끼리 공유한 사진을 결혼식에서 써도 되는가\\" - webSearch, getPublicStats 건너뜀","4. [RELATION] \\"원고의 웃음을 동의로 볼 수 있는가\\" - webSearch, getPublicStats 건너뜀","4. [PROMISE] \\"사과와 삭제의 범위\\" - webSearch, getPublicStats 건너뜀","5. getCategoryStats(친구)","6. judge → 판결문 작성"],"aiUsed":true}', 'P', 16, 3, 5, 1, DATE_ADD(@lw, INTERVAL -21900 MINUTE)),
  (26, 1, 'P', '피고는 원고에게 남긴 비매너 후기를 거래에서 실제로 있었던 일(답변이 짧았다는 점)만 적는 내용으로 고친다. 원고는 다음 거래부터 거절 문장에 "죄송하지만"을 붙인다.', '[{"issue":"미리 밝힌 조건대로 거절한 것이 비매너인가","judgment":"원고는 게시글 첫 줄에 가격 조건과 이유를 밝혔고, 그 조건대로 가격, 시간, 물건을 모두 지켰다. 미리 고지한 조건을 지킨 거절은 판매자의 정당한 선택이며 그 자체로 비매너라 보기 어렵다. 거절은 권리이고, 말투는 선택이다."},{"issue":"\\"본문 안 읽으셨어요?\\"라는 답이 불친절 평가의 근거가 되는가","judgment":"해당 문장이 상대를 무안하게 할 수 있었다는 피고의 진술은 이해할 수 있다. 그러나 욕설이나 비하가 없고 거래 전체가 약속대로 이루어졌다는 점을 함께 보면, 한 문장을 이유로 \\"불친절\\" 평가를 공개적으로 남기는 것은 거래 전체에 비해 무겁다. 형법 제307조를 따질 정도의 사안은 아니지만, 공개 평판은 사실에 맞게 남기는 것이 서로를 위한 일이다."}]', '✏️ 피고는 후기를 고치고, 원고는 거절 템플릿에 "죄송하지만"을 추가하기', '[]', '[]', '[{"ref":"형법 제307조","title":"명예훼손","excerpt":"제307조(명예훼손) ①공연히 사실을 적시하여 사람의 명예를 훼손한 자는 2년 이하의 징역이나 금고 또는 500만원 이하의 벌금에 처한다. ②공연히 허위의 사실을 적시하여 사람의 명예를 훼손한 자는 5년 이하의 징역, 10년 이하의 자격정지 또는 1천만원 이하의 벌금에 처한다.","url":"https://www.law.go.kr/법령/형법/제307조"}]', '{"trace":["1. getCaseSummary, getStatement(A/B 익명), getArguments","2. extractIssues → 2개 [NORM, FACT]","3. searchPrecedents x2 → 판례 0건","3-1. searchLaws x1 → 조문 1건 [형법 제307조]","4. [NORM] \\"미리 밝힌 조건대로 거절한 것이 비매너인가\\" - webSearch, getPublicStats 건너뜀","4. [FACT] \\"\\"본문 안 읽으셨어요?\\"라는 답이 불친절 평가의 근거가…\\" - webSearch, getPublicStats 건너뜀","5. getCategoryStats(생활)","6. judge → 판결문 작성"],"aiUsed":true}', 'P', 14, 5, 4, 1, DATE_ADD(@lw, INTERVAL -18870 MINUTE)),
  (27, 1, 'P', '피고는 원고에게 실수로 더 받은 45만 원을 판결 선고일로부터 2주 안에 돌려준다.', '[{"issue":"실수로 더 보낸 축의금을 돌려받을 수 있는가","judgment":"원고가 보내려던 금액이 5만 원이었다는 점은 다른 동기들의 축의금 액수와 원고의 즉각적인 연락으로 뒷받침된다. 나머지 45만 원은 축하의 의사 없이 실수로 넘어간 돈으로, 민법 제741조에 따라 피고가 돌려줘야 할 이익이다."},{"issue":"\\"다음 결혼식 때 갚겠다\\"는 제안이 반환을 대신할 수 있는가","judgment":"원고의 결혼 여부와 시기가 정해져 있지 않으므로, 기약 없는 상호 축의로 반환을 대신할 수는 없다. 피고가 이미 비용으로 썼다는 사정은 반환 의무를 없애지 않는다. 피고도 변론 중 반환에 동의했다."}]', '🍰 피고는 돌려줄 때 신혼여행 기념품 하나를 같이 건네기', '[]', '[]', '[{"ref":"민법 제741조","title":"부당이득의 내용","excerpt":"제741조(부당이득의 내용) 법률상 원인없이 타인의 재산 또는 노무로 인하여 이익을 얻고 이로 인하여 타인에게 손해를 가한 자는 그 이익을 반환하여야 한다.","url":"https://www.law.go.kr/법령/민법/제741조"}]', '{"trace":["1. getCaseSummary, getStatement(A/B 익명), getArguments","2. extractIssues → 2개 [MONEY, RELATION]","3. searchPrecedents x2 → 판례 0건","3-1. searchLaws x1 → 조문 1건 [민법 제741조]","4. [MONEY] \\"실수로 더 보낸 축의금을 돌려받을 수 있는가\\" - webSearch, getPublicStats 건너뜀","4. [RELATION] \\"\\"다음 결혼식 때 갚겠다\\"는 제안이 반환을 대신할 수 …\\" - webSearch, getPublicStats 건너뜀","5. getCategoryStats(돈)","6. judge → 판결문 작성"],"aiUsed":true}', 'P', 19, 2, 4, 1, DATE_ADD(@lw, INTERVAL -17580 MINUTE)),
  (27, 2, 'P', '피고는 원고에게 45만 원을 돌려주되, 판결 선고일로부터 매달 말일까지 15만 원씩 세 번에 나누어 돌려준다. 한 번이라도 늦으면 남은 금액을 한꺼번에 돌려준다.', '[{"issue":"1심의 반환 의무를 유지하는가","judgment":"1심 판단대로 45만 원은 민법 제741조에 따라 돌려줘야 할 돈이며, 피고도 항소 이유에서 이를 다투지 않았다."},{"issue":"나누어 돌려주는 것을 허용할 수 있는가","judgment":"피고가 결혼 비용 정산 직후라는 사정을 밝혔고, 원고도 1심 최종변론에서 날짜가 분명하다면 나누어 받아도 괜찮다고 진술했다. 따라서 기한을 정한 세 번의 분할 반환을 허용하되, 약속이 지켜지지 않으면 남은 금액을 한꺼번에 돌려주도록 정한다."}]', '📅 피고는 매달 송금할 때 "이번 달 몫" 메모와 이모티콘 하나 붙이기', '[]', '[]', '[{"ref":"민법 제741조","title":"부당이득의 내용","excerpt":"제741조(부당이득의 내용) 법률상 원인없이 타인의 재산 또는 노무로 인하여 이익을 얻고 이로 인하여 타인에게 손해를 가한 자는 그 이익을 반환하여야 한다.","url":"https://www.law.go.kr/법령/민법/제741조"}]', '{"trace":["1. getCaseSummary, getStatement(A/B 익명), getArguments","2. extractIssues → 2개 [MONEY, RELATION]","3. searchPrecedents x2 → 판례 0건","3-1. searchLaws x1 → 조문 1건 [민법 제741조]","4. [MONEY] \\"1심의 반환 의무를 유지하는가\\" - webSearch, getPublicStats 건너뜀","4. [RELATION] \\"나누어 돌려주는 것을 허용할 수 있는가\\" - webSearch, getPublicStats 건너뜀","5. getCategoryStats(돈)","6. judge (1심 판결문 참고) → 판결문 작성"],"aiUsed":true}', 'P', 25, 3, 9, 1, DATE_ADD(DATE_ADD(@lw, INTERVAL -17580 MINUTE), INTERVAL 1560 MINUTE)),
  (28, 1, 'D', '원고의 청구를 기각한다. 피고의 결혼식에서는 원고가 피고에게 축하의 뜻을 자유로운 방식으로 전한다.', '[{"issue":"스냅 촬영이 축의금을 대신할 수 있는가","judgment":"피고는 부탁을 받았을 때 촬영이 자신의 선물이라고 분명히 말했고, 원고는 그 말을 듣고 촬영을 맡겼다. 피고는 장비 대여비까지 부담하며 9시간 촬영과 보정을 마쳐 전달했다. 민법 제554조의 증여처럼 피고의 선물은 이미 주어졌고 원고가 이를 받았으므로, 별도의 축의금을 청구할 근거는 없다."},{"issue":"두 사람 사이의 경조사 기준","judgment":"원고가 걱정하는 것은 앞으로의 기준이다. 피고는 자신의 결혼식에서 원고가 어떤 방식으로 축하하든 서운해하지 않겠다고 밝혔으므로, 두 사람의 기준은 금액이 아니라 마음으로 정하는 것이 적절하다."}]', '📷 원고는 스냅 사진 중 베스트 컷을 액자로 만들어 피고에게 선물하기', '[]', '[]', NULL, '{"trace":["1. getCaseSummary, getStatement(A/B 익명), getArguments","2. extractIssues → 2개 [MONEY, NORM]","3. searchPrecedents x2 → 판례 0건","4. [MONEY] \\"스냅 촬영이 축의금을 대신할 수 있는가\\" - webSearch, getPublicStats 건너뜀","4. [NORM] \\"두 사람 사이의 경조사 기준\\" - webSearch, getPublicStats 건너뜀","5. getCategoryStats(돈)","6. judge → 판결문 작성"],"aiUsed":true}', 'SETTLE', 5, 8, 11, 0, DATE_ADD(@lw, INTERVAL -15960 MINUTE)),
  (29, 1, 'D', '원고의 청구를 기각한다. 피고는 원고가 대형견 주인에게 병원비를 청구할 때 사고 경위를 확인해 주는 등 협조한다.', '[{"issue":"호의로 맡은 산책 중 사고에 피고가 책임지는가","judgment":"피고는 대가 없이 산책을 맡았고, 사고 당시 원고의 부탁대로 목줄을 짧게 잡고 있었다. 강아지를 다치게 한 것은 주인 손에서 목줄이 풀려 달려온 대형견이다. 민법 제759조는 동물이 타인에게 가한 손해를 그 동물의 점유자가 배상하도록 하므로, 이 사고의 배상 책임은 대형견의 주인에게 있다."},{"issue":"피고에게 주의 의무 위반이 있었는가","judgment":"피고는 원고의 당부를 지켰고, 사고 직후 강아지를 동물병원에 데려가 응급처치를 받게 했으며 상대 견주의 연락처도 확보했다. 피고가 보관에 필요한 주의를 게을리했다고 볼 사정은 없다."}]', '🐶 원고 강아지가 다 나으면 셋이(원고 · 피고 · 강아지) 같이 산책 한 바퀴', '[]', '[]', '[{"ref":"민법 제759조","title":"동물의 점유자의 책임","excerpt":"제759조(동물의 점유자의 책임) ①동물의 점유자는 그 동물이 타인에게 가한 손해를 배상할 책임이 있다. 그러나 동물의 종류와 성질에 따라 그 보관에 상당한 주의를 해태하지 아니한 때에는 그러하지 아니하다. ②점유자에 갈음하여 동물을 보관한 자도 전항의 책임이 있다.","url":"https://www.law.go.kr/법령/민법/제759조"}]', '{"trace":["1. getCaseSummary, getStatement(A/B 익명), getArguments","2. extractIssues → 2개 [PROPERTY, NORM]","3. searchPrecedents x2 → 판례 0건","3-1. searchLaws x1 → 조문 1건 [민법 제759조]","4. [PROPERTY] \\"호의로 맡은 산책 중 사고에 피고가 책임지는가\\" - webSearch, getPublicStats 건너뜀","4. [NORM] \\"피고에게 주의 의무 위반이 있었는가\\" - webSearch, getPublicStats 건너뜀","5. getCategoryStats(이웃)","6. judge → 판결문 작성"],"aiUsed":true}', 'D', 5, 14, 5, 1, DATE_ADD(@lw, INTERVAL -14640 MINUTE)),
  (30, 1, 'P', '남은 피자는 두 사람이 함께 산 음식으로 각자 몫이 같다. 피고는 다음 피자 모임에서 남은 조각의 선택권을 원고에게 먼저 준다.', '[{"issue":"반반 낸 음식이 남았을 때 누구의 것인가","judgment":"두 사람이 같은 금액을 내고 산 피자는 민법 제262조의 취지대로 각자 몫이 같다고 보는 것이 자연스럽다. 식사 중 \\"배부르다\\"고 한 말은 그 자리에서 더 먹지 않겠다는 뜻일 뿐, 남은 몫을 포기한다는 의사로 보기는 어렵다."},{"issue":"가져가기 전에 물어볼 필요가 있었는가","judgment":"남은 음식을 들고 나가는 사람이 한 번 묻는 것은 어렵지 않은 배려이며, 남는 사람이 이를 붙잡기는 상대적으로 어렵다. 피고에게 욕심이 있었다고 보지는 않으나, 확인 없이 가져간 점에서 원고의 서운함은 이해된다. 원고가 배상 대신 선택권을 요청했으므로 이를 주문으로 정한다."}]', '🍕 다음 피자는 원고가 토핑을 고르고, 남은 조각도 원고가 먼저', '[]', '[]', NULL, '{"trace":["1. getCaseSummary, getStatement(A/B 익명), getArguments","2. extractIssues → 2개 [PROPERTY, NORM]","3. searchPrecedents x2 → 판례 0건","4. [PROPERTY] \\"반반 낸 음식이 남았을 때 누구의 것인가\\" - webSearch, getPublicStats 건너뜀","4. [NORM] \\"가져가기 전에 물어볼 필요가 있었는가\\" - webSearch, getPublicStats 건너뜀","5. getCategoryStats(음식)","6. judge → 판결문 작성"],"aiUsed":true}', 'P', 12, 5, 4, 1, DATE_ADD(@lw, INTERVAL -13050 MINUTE)),
  (31, 1, 'SETTLE', '피고는 양도 차익 10만 원 가운데 5만 원을 원고에게 지급하고, 앞으로 원고가 잡아 준 표를 양도할 때는 원고에게 먼저 알린다.', '[{"issue":"원고가 잡아 준 표는 누구의 것인가","judgment":"피고는 표값을 바로 지급했으므로 표의 주인은 피고다. 민법 제211조에 따라 피고는 자기 표를 처분할 수 있고, 회사의 갑작스러운 지시로 공연에 갈 수 없게 된 사정도 인정된다. 원고가 차익 전부를 청구할 권리는 없다."},{"issue":"차익을 어떻게 볼 것인가","judgment":"다만 그 표는 원고의 수고로 구한 것이고, 피고가 양도 전에 원고와 상의하지 않아 원고가 정가로 넘길 기회를 잃은 것도 사실이다. 피고 스스로 차익의 절반을 나누겠다고 밝혔으므로, 그 뜻을 존중해 5만 원을 지급하는 것으로 정리하는 것이 두 사람 모두에게 공평하다."}]', '🎫 다음 콘서트 취켓팅은 피고가 새벽 알람 맞추기', '[]', '[]', '[{"ref":"민법 제211조","title":"소유권의 내용","excerpt":"제211조(소유권의 내용) 소유자는 법률의 범위내에서 그 소유물을 사용, 수익, 처분할 권리가 있다.","url":"https://www.law.go.kr/법령/민법/제211조"}]', '{"trace":["1. getCaseSummary, getStatement(A/B 익명), getArguments","2. extractIssues → 2개 [MONEY, PROPERTY]","3. searchPrecedents x2 → 판례 0건","3-1. searchLaws x1 → 조문 1건 [민법 제211조]","4. [MONEY] \\"원고가 잡아 준 표는 누구의 것인가\\" - webSearch, getPublicStats 건너뜀","4. [PROPERTY] \\"차익을 어떻게 볼 것인가\\" - webSearch, getPublicStats 건너뜀","5. getCategoryStats(돈)","6. judge → 판결문 작성"],"aiUsed":true}', 'SETTLE', 9, 6, 9, 1, DATE_ADD(@lw, INTERVAL -11700 MINUTE)),
  (32, 1, 'SETTLE', '양측은 카드사 확정 결제 내역을 함께 확인하여, 결제가 한 번이었다면 피고가 원고에게 2,500원을 보내고, 두 번이었다면 정산이 끝난 것으로 한다. 원고는 가게 입구에 바로 연락할 수 있는 연락처를 붙인다.', '[{"issue":"결제가 두 번 이루어졌는가","judgment":"원고의 단말기에는 결제가 한 번만 기록되어 있고, 피고의 휴대폰에는 결제 알림이 두 건 남아 있다. 카드 결제 알림은 승인과 취소가 따로 오는 경우가 있어 알림만으로는 실제 출금 횟수를 단정할 수 없다. 확정 내역으로 확인할 사실이다."},{"issue":"돌려받을 돈이 있다고 생각한 손님이 물건을 대신 가져가도 되는가","judgment":"결제가 두 번 이루어졌다면 원고는 민법 제741조에 따라 그 금액을 돌려줘야 한다. 그러나 돌려받을 권리가 있더라도 이를 스스로 물건으로 가져가는 방식은 오해를 부르기 쉽다. 다만 가게에 즉시 연락할 수단이 없었다는 점에서 피고에게 남의 것을 가져가려는 뜻이 있었다고 보기는 어렵다. 양측 모두 서툴렀을 뿐, 악의는 보이지 않는다."}]', '📌 원고는 가게 입구에 연락처 QR을, 피고는 다음 무인 가게 방문 때 메모 한 장 남기는 습관을', '[]', '[]', '[{"ref":"민법 제741조","title":"부당이득의 내용","excerpt":"제741조(부당이득의 내용) 법률상 원인없이 타인의 재산 또는 노무로 인하여 이익을 얻고 이로 인하여 타인에게 손해를 가한 자는 그 이익을 반환하여야 한다.","url":"https://www.law.go.kr/법령/민법/제741조"}]', '{"trace":["1. getCaseSummary, getStatement(A/B 익명), getArguments","2. extractIssues → 2개 [FACT, NORM]","3. searchPrecedents x2 → 판례 0건","3-1. searchLaws x1 → 조문 1건 [민법 제741조]","4. [FACT] \\"결제가 두 번 이루어졌는가\\" - webSearch, getPublicStats 건너뜀","4. [NORM] \\"돌려받을 돈이 있다고 생각한 손님이 물건을 대신 가져가…\\" - webSearch, getPublicStats 건너뜀","5. getCategoryStats(생활)","6. judge → 판결문 작성"],"aiUsed":true}', 'SETTLE', 6, 5, 11, 1, DATE_ADD(@lw, INTERVAL -10620 MINUTE)),
  (33, 1, 'D', '원고의 즉시 상환 청구를 기각한다. 피고는 스스로 밝힌 대로 이번 달부터 매달 20만 원씩 원고에게 갚아, 약정한 날까지 상환을 마친다.', '[{"issue":"약정한 날짜 전에 갚으라고 할 수 있는가","judgment":"두 사람은 6개월 뒤에 갚기로 했고, 그날은 아직 두 달 남았다. 민법 제153조에 따라 기한은 빌린 사람의 이익을 위한 것으로 추정되며, 민법 제603조에 따라 빌린 사람은 약정한 시기에 반환하면 된다. 해외여행을 다녀왔다는 사정만으로 기한 전에 갚을 의무가 생기지는 않는다."},{"issue":"여행 사실을 알리지 않은 점을 어떻게 볼 것인가","judgment":"여행은 돈을 빌리기 전에 결제한 것이고 빌린 돈은 말한 대로 월세에 쓰였으므로, 피고가 원고를 속였다고 보기는 어렵다. 다만 원고가 불안을 느낀 것은 이해되는 일이고, 피고도 매달 나눠 갚겠다고 밝혔으므로 그 약속을 판결에 담는다."}]', '🇯🇵 피고는 일본 여행 기념품을 원고에게 전달하며 상환 계획표 공유하기', '[]', '[]', '[{"ref":"민법 제153조","title":"기한의 이익과 그 포기","excerpt":"제153조(기한의 이익과 그 포기) ①기한은 채무자의 이익을 위한 것으로 추정한다. ②기한의 이익은 이를 포기할 수 있다. 그러나 상대방의 이익을 해하지 못한다.","url":"https://www.law.go.kr/법령/민법/제153조"},{"ref":"민법 제603조","title":"반환시기","excerpt":"제603조(반환시기) ①차주는 약정시기에 차용물과 같은 종류, 품질 및 수량의 물건을 반환하여야 한다. ②반환시기의 약정이 없는 때에는 대주는 상당한 기간을 정하여 반환을 최고하여야 한다. 그러나 차주는 언제든지 반환할 수 있다.","url":"https://www.law.go.kr/법령/민법/제603조"}]', '{"trace":["1. getCaseSummary, getStatement(A/B 익명), getArguments","2. extractIssues → 2개 [MONEY, PROMISE]","3. searchPrecedents x2 → 판례 0건","3-1. searchLaws x2 → 조문 2건 [민법 제153조, 민법 제603조]","4. [MONEY] \\"약정한 날짜 전에 갚으라고 할 수 있는가\\" - webSearch, getPublicStats 건너뜀","4. [PROMISE] \\"여행 사실을 알리지 않은 점을 어떻게 볼 것인가\\" - webSearch, getPublicStats 건너뜀","5. getCategoryStats(돈)","6. judge → 판결문 작성"],"aiUsed":true}', 'D', 9, 11, 6, 1, DATE_ADD(@lw, INTERVAL -8880 MINUTE)),
  (34, 1, 'P', '피고는 자기 몫으로 받은 뜯지 않은 선물세트를 원고에게 건네고, 이미 사용한 세트는 피고가 갖는다. 새 세트를 따로 살 의무는 없다.', '[{"issue":"회사가 나눠준 선물은 누구의 물건인가","judgment":"회사가 이름을 붙여 자리마다 나눠준 선물은 받은 사람에게 증여된 물건이다. 원고의 이름 스티커가 붙은 세트를 피고가 확인 없이 뜯어 사용한 것은 과실로 원고의 물건에 손해를 준 것으로, 민법 제750조에 따른 배상 책임이 생긴다."},{"issue":"배상은 어떻게 하는 것이 적절한가","judgment":"같은 구성의 뜯지 않은 세트가 피고에게 있으므로 이를 원고에게 건네면 원고의 손해는 충분히 회복된다. 원고도 최종변론에서 이를 받아들였다. 피고가 처음에 회사에 한 세트를 더 요청하자고 한 점은 부적절했으나, 변론 중 스스로 바로잡았다."}]', '🧴 피고는 세트를 건네며 "확인 안 하고 뜯어서 미안해" 직접 말하기', '[]', '[]', '[{"ref":"민법 제750조","title":"불법행위의 내용","excerpt":"제750조(불법행위의 내용) 고의 또는 과실로 인한 위법행위로 타인에게 손해를 가한 자는 그 손해를 배상할 책임이 있다.","url":"https://www.law.go.kr/법령/민법/제750조"}]', '{"trace":["1. getCaseSummary, getStatement(A/B 익명), getArguments","2. extractIssues → 2개 [PROPERTY, NORM]","3. searchPrecedents x2 → 판례 0건","3-1. searchLaws x1 → 조문 1건 [민법 제750조]","4. [PROPERTY] \\"회사가 나눠준 선물은 누구의 물건인가\\" - webSearch, getPublicStats 건너뜀","4. [NORM] \\"배상은 어떻게 하는 것이 적절한가\\" - webSearch, getPublicStats 건너뜀","5. getCategoryStats(직장)","6. judge → 판결문 작성"],"aiUsed":true}', 'P', 15, 2, 6, 1, DATE_ADD(@lw, INTERVAL -7590 MINUTE)),
  (35, 1, 'SETTLE', '피고는 자소서를 직접 보낸 사람들에게 원고가 고쳐 준 글이라는 것을 알리고 더 이상 공유하지 말아 달라고 요청하며, 앞으로 그 자소서를 다른 사람에게 보여 줄 때는 원고에게 먼저 동의를 구한다.', '[{"issue":"고쳐 준 자소서는 누구의 글인가","judgment":"자소서의 경험과 초안은 피고의 것이지만, 원고가 구조와 문장을 새로 쓴 부분에는 원고의 창작이 담겨 있다. 저작권법 제5조가 원저작물을 변형한 창작물을 독자적으로 보호하면서도 원저작자의 권리에 영향을 미치지 않는다고 정한 것처럼, 이 자소서에는 두 사람의 몫이 함께 들어 있다."},{"issue":"공유 중단과 첨삭 표시를 어떻게 정할 것인가","judgment":"지원서인 자소서에 첨삭자를 표시하게 하는 것은 피고에게 지나친 부담이다. 대신 피고가 직접 공유한 사람들에게 원고의 기여를 알리고 추가 공유를 막도록 하며, 앞으로의 공유는 원고의 동의를 받게 하는 것이 두 사람의 몫을 함께 존중하는 방법이다."}]', '✍️ 피고는 원고 자소서 쓸 때 밤샘 야식 담당', '[]', '[]', '[{"ref":"저작권법 제5조","title":"2차적저작물","excerpt":"제5조(2차적저작물) ①원저작물을 번역ㆍ편곡ㆍ변형ㆍ각색ㆍ영상제작 그 밖의 방법으로 작성한 창작물(이하 \\"2차적저작물\\"이라 한다)은 독자적인 저작물로서 보호된다. ②2차적저작물의 보호는 그 원저작물의 저작자의 권리에 영향을 미치지 아니한다.","url":"https://www.law.go.kr/법령/저작권법/제5조"}]', '{"trace":["1. getCaseSummary, getStatement(A/B 익명), getArguments","2. extractIssues → 2개 [PROPERTY, RELATION]","3. searchPrecedents x2 → 판례 0건","3-1. searchLaws x1 → 조문 1건 [저작권법 제5조]","4. [PROPERTY] \\"고쳐 준 자소서는 누구의 글인가\\" - webSearch, getPublicStats 건너뜀","4. [RELATION] \\"공유 중단과 첨삭 표시를 어떻게 정할 것인가\\" - webSearch, getPublicStats 건너뜀","5. getCategoryStats(친구)","6. judge → 판결문 작성"],"aiUsed":true}', 'P', 11, 5, 8, 0, DATE_ADD(@lw, INTERVAL -6030 MINUTE)),
  (36, 1, 'P', '피고는 이번 주 안에 아이가 주로 노는 안방과 거실 동선에 두께 4cm 이상의 충격 완화 매트를 깔고, 밤 10시 이후에는 뛰는 소리가 나지 않도록 한다. 한 달 뒤 양측은 관리사무소를 통해 소음 상황을 다시 확인한다.', '[{"issue":"사과와 선물로 층간소음 문제를 해결했다고 볼 수 있는가","judgment":"공동주택관리법 제20조 제1항은 입주자에게 뛰거나 걷는 소음으로 이웃에게 피해를 주지 않도록 노력할 의무를 정한다. 피고의 사과 편지와 선물은 성의 있는 대응이었으나, 원고의 기록상 그 뒤에도 밤 10시 이후 직접충격 소음이 이어졌으므로 실질적인 조치가 필요하다. 원고가 관리사무소를 통해 요청한 것도 같은 법 제20조 제2항의 절차에 맞는 대응이었다."},{"issue":"원고가 참아야 하는 범위","judgment":"민법 제217조 제2항에 따라 이웃은 통상의 생활 소음은 참아야 하며, 원고도 낮 시간의 소음이나 걷는 소리까지 문제 삼지 않았다. 다툼의 대상은 야간의 직접충격 소음으로 한정되며, 피고도 안방의 소음원을 인정하고 매트 추가를 약속했다."}]', '🍎 한 달 뒤 소음이 줄었다면, 이번엔 원고가 윗집에 과일 한 상자 답례', '[]', '[]', '[{"ref":"민법 제217조","title":"매연 등에 의한 인지에 대한 방해금지","excerpt":"제217조(매연 등에 의한 인지에 대한 방해금지) ①토지소유자는 매연, 열기체, 액체, 음향, 진동 기타 이에 유사한 것으로 이웃 토지의 사용을 방해하거나 이웃 거주자의 생활에 고통을 주지 아니하도록 적당한 조처를 할 의무가 있다. ②이웃 거주자는 전항의 사태가 이웃 토지의 통상의 용도에 적당한 것인 때에는 이를 인용할 의무가 있다.","url":"https://www.law.go.kr/법령/민법/제217조"},{"ref":"공동주택관리법 제20조 제1항","title":"층간소음의 방지 등","excerpt":"제20조(층간소음의 방지 등) ① 공동주택의 입주자등(임대주택의 임차인을 포함한다. 이하 이 조에서 같다)은 공동주택에서 뛰거나 걷는 동작에서 발생하는 소음이나 음향기기를 사용하는 등의 활동에서 발생하는 소음 등 층간소음[벽간소음 등 인접한 세대 간의 소음(대각선에 위치한 세대 간의 소음을 포함한다)을 포함하며, 이하 \\"층간소음\\"이라 한다]으로 인하여 다른…","url":"https://www.law.go.kr/법령/공동주택관리법/제20조"}]', '{"trace":["1. getCaseSummary, getStatement(A/B 익명), getArguments","2. extractIssues → 2개 [NOISE, NOISE]","3. searchPrecedents x2 → 판례 0건","3-1. searchLaws x2 → 조문 2건 [민법 제217조, 공동주택관리법 제20조 제1항]","4. [NOISE] \\"사과와 선물로 층간소음 문제를 해결했다고 볼 수 있는가\\" - webSearch, getPublicStats 건너뜀","4. [NOISE] \\"원고가 참아야 하는 범위\\" - webSearch, getPublicStats 건너뜀","5. getCategoryStats(이웃)","6. judge → 판결문 작성"],"aiUsed":true}', 'P', 15, 3, 6, 1, DATE_ADD(@lw, INTERVAL -5940 MINUTE)),
  (37, 1, 'D', '부모님이 소유한 집의 방을 어떻게 쓸지는 부모님이 정할 수 있다. 다만 양측은 다가오는 주말 하루를 정해 베란다에 옮긴 원고의 물건을 함께 정리하고, 앞으로 원고의 물건을 옮길 때는 미리 연락한다.', '[{"issue":"독립한 자녀의 방을 부모가 다른 용도로 바꿀 수 있는가","judgment":"집은 부모의 소유로, 민법 제211조에 따라 소유자는 그 사용 방법을 정할 수 있다. 원고가 독립하며 필요한 물건을 가져가겠다고 말한 점, 부모가 원고의 앨범과 편지 등 중요한 물건을 버리지 않고 보관한 점을 보면 방의 용도를 바꾼 결정이 부당하다고 보기 어렵다."},{"issue":"미리 알리지 않은 것에 대한 판단","judgment":"20년 동안 쓴 방의 물건을 한 달 만에 연락 없이 옮긴 것은 원고에게 서운함을 줄 만하다. 피고 측도 이를 아쉬워했고, 원고가 방을 돌려달라는 것이 아니라 정리할 기회를 요청했으므로 그 요청을 주문에 반영한다."}]', '📦 정리하는 날 점심은 부모님이, 정리 끝나고 커피는 원고가', (SELECT JSON_ARRAYAGG(case_no) FROM trial_case WHERE case_id IN (34)), '[]', '[{"ref":"민법 제211조","title":"소유권의 내용","excerpt":"제211조(소유권의 내용) 소유자는 법률의 범위내에서 그 소유물을 사용, 수익, 처분할 권리가 있다.","url":"https://www.law.go.kr/법령/민법/제211조"}]', '{"trace":["1. getCaseSummary, getStatement(A/B 익명), getArguments","2. extractIssues → 2개 [PROPERTY, RELATION]","3. searchPrecedents x2 → 판례 1건","3-1. searchLaws x1 → 조문 1건 [민법 제211조]","4. [PROPERTY] \\"독립한 자녀의 방을 부모가 다른 용도로 바꿀 수 있는가\\" - webSearch, getPublicStats 건너뜀","4. [RELATION] \\"미리 알리지 않은 것에 대한 판단\\" - webSearch, getPublicStats 건너뜀","5. getCategoryStats(가족)","6. judge → 판결문 작성"],"aiUsed":true}', 'P', 13, 7, 5, 0, DATE_ADD(@lw, INTERVAL -4650 MINUTE)),
  (38, 1, 'SETTLE', '피고는 자기 몫 15만 원의 절반인 7만 5천 원을 원고 측에 지급하고, 원고 측은 나머지 금액을 청구하지 않는다.', '[{"issue":"어쩔 수 없는 사정으로 빠져도 숙소비를 내야 하는가","judgment":"네 사람은 환불 조건을 알고 함께 숙소를 예약했으므로, 피고가 빠져도 숙소비는 줄지 않았다. 민법 제2조의 신의성실에 비추어 피고는 자기 몫에 대한 책임을 전부 벗어날 수는 없다. 다만 피고가 빠진 것은 회사의 갑작스러운 출장 지시 때문이었고, 지시를 받은 날 바로 알렸다."},{"issue":"손해를 어떻게 나눌 것인가","judgment":"여행이 어그러질 위험은 함께 계획한 네 사람이 일정 부분 나누어 진다고 보는 것이 친구 사이의 약속에 맞다. 피고 스스로 자기 몫의 절반을 내겠다고 밝혔으므로, 7만 5천 원을 지급하는 것으로 정리한다."}]', '🍊 피고는 부산 출장 기념품을 셋에게 하나씩, 다음 여행 숙소 예약 담당', '[]', '[]', NULL, '{"trace":["1. getCaseSummary, getStatement(A/B 익명), getArguments","2. extractIssues → 2개 [MONEY, PROMISE]","3. searchPrecedents x2 → 판례 0건","4. [MONEY] \\"어쩔 수 없는 사정으로 빠져도 숙소비를 내야 하는가\\" - webSearch, getPublicStats 건너뜀","4. [PROMISE] \\"손해를 어떻게 나눌 것인가\\" - webSearch, getPublicStats 건너뜀","5. getCategoryStats(친구)","6. judge → 판결문 작성"],"aiUsed":true}', 'SETTLE', 7, 5, 12, 1, DATE_ADD(@lw, INTERVAL -3120 MINUTE)),
  (39, 1, 'P', '피고는 이번 주 안에 전 연인 명의 계정에서 로그아웃하고, 원고와 함께 쓸 계정을 새로 만든다. 구독료는 원고의 제안대로 양측이 반씩 낸다.', '[{"issue":"헤어진 연인의 계정을 계속 쓰는 것이 현재 연인에게 문제가 되는가","judgment":"피고에게 감정적 의미가 없다는 진술은 믿을 수 있다. 그러나 계정 주인은 시청 기록을 언제든 볼 수 있어, 피고의 생활 일부가 전 연인에게 계속 남는다. 현재 연인이 이를 불편하게 여기는 것은 지나친 요구라 보기 어렵다."},{"issue":"정리를 미룬 이유와 해결 방법","judgment":"피고가 정리를 미룬 실제 이유는 구독료로 보이며, 원고가 비용을 반씩 내자고 제안해 그 이유는 해소되었다. 피고도 변론 중에 정리에 동의했으므로 남은 것은 실행이다. 다만 원고가 처음 불편함을 말했을 때 피고가 \\"그게 뭐가 문제냐\\"고 반응한 점은, 다음에 서로의 불편함을 들을 때 고쳐야 할 부분이다."}]', '🍿 새 계정 첫 영화는 원고가 고르고, 피고는 팝콘 담당', '[]', '[]', NULL, '{"trace":["1. getCaseSummary, getStatement(A/B 익명), getArguments","2. extractIssues → 2개 [RELATION, MONEY]","3. searchPrecedents x2 → 판례 0건","4. [RELATION] \\"헤어진 연인의 계정을 계속 쓰는 것이 현재 연인에게 문…\\" - webSearch, getPublicStats 건너뜀","4. [MONEY] \\"정리를 미룬 이유와 해결 방법\\" - webSearch, getPublicStats 건너뜀","5. getCategoryStats(연애)","6. judge → 판결문 작성"],"aiUsed":true}', 'P', 16, 3, 5, 1, DATE_ADD(@lw, INTERVAL -3000 MINUTE)),
  (40, 1, 'P', '피고는 원고에게 소식을 먼저 알린 데 대해 사과하고, 앞으로 원고의 개인적인 소식은 원고의 동의를 받은 뒤 다른 사람에게 알린다.', '[{"issue":"좋은 소식이라도 본인 동의 없이 알려도 되는가","judgment":"이직은 현재 직장과의 관계 등 여러 사정이 얽혀 있어 알리는 시기와 순서가 중요한 소식이다. 원고가 단 한 사람에게만 먼저 알렸다는 사정은 아직 널리 알릴 단계가 아니었음을 보여 준다. 비밀 유지를 명시적으로 요청하지 않았더라도, 23명이 있는 단톡방에 알리기 전에는 소식의 주인에게 확인하는 것이 마땅했다."},{"issue":"피고의 의도를 어떻게 볼 것인가","judgment":"피고에게 축하하려는 마음 외에 다른 의도는 보이지 않으며, 실제로 원고가 회사에서 곤란해진 일도 없었다. 그러나 원고가 하루 동안 느낀 불안은 충분히 이해되는 것으로, 피고도 이를 인정하고 사과의 뜻을 밝혔다."}]', '🎉 원고의 다음 좋은 소식은 피고에게 제일 먼저, 대신 피고는 입에 지퍼', '[]', '[]', NULL, '{"trace":["1. getCaseSummary, getStatement(A/B 익명), getArguments","2. extractIssues → 2개 [PRIVACY, RELATION]","3. searchPrecedents x2 → 판례 0건","4. [PRIVACY] \\"좋은 소식이라도 본인 동의 없이 알려도 되는가\\" - webSearch, getPublicStats 건너뜀","4. [RELATION] \\"피고의 의도를 어떻게 볼 것인가\\" - webSearch, getPublicStats 건너뜀","5. getCategoryStats(친구)","6. judge → 판결문 작성"],"aiUsed":true}', 'P', 16, 4, 4, 1, DATE_ADD(@lw, INTERVAL -1500 MINUTE)),
  (41, 1, 'P', '생일 선물의 형태는 주는 사람이 정하는 것이 원칙이다. 친구들은 원고의 절충안대로 모은 돈을 피고의 노트북 수리에 보태되, 생일 카드와 함께 선물로 건넨다.', '[{"issue":"받는 사람이 선물 대신 현금을 요구해도 되는가","judgment":"민법 제554조의 증여는 주는 사람의 의사에서 출발하므로, 무엇을 줄지는 주는 사람이 정하는 것이 원칙이다. 받는 사람이 원하는 것을 말할 수는 있으나, 사정을 밝히지 않은 채 현금 송금을 요구한 것은 친구들이 준비하던 선물의 의미를 가볍게 만든 측면이 있다."},{"issue":"피고의 사정을 어떻게 볼 것인가","judgment":"노트북 수리비가 필요했던 사정과 받은 선물을 잘 쓰지 못했던 경험은 이해할 만하다. 피고가 사정을 미리 말했다면 친구들도 기꺼이 수리비로 모았을 것이라는 원고의 진술을 고려하면, 갈등은 요구 자체보다 그 방식에서 생겼다. 양측이 합의한 절충안을 주문으로 정한다."}]', '💌 피고는 생일 카드를 받으면 단톡방에 인증샷 올리기', '[]', '[]', NULL, '{"trace":["1. getCaseSummary, getStatement(A/B 익명), getArguments","2. extractIssues → 2개 [MONEY, RELATION]","3. searchPrecedents x2 → 판례 0건","4. [MONEY] \\"받는 사람이 선물 대신 현금을 요구해도 되는가\\" - webSearch, getPublicStats 건너뜀","4. [RELATION] \\"피고의 사정을 어떻게 볼 것인가\\" - webSearch, getPublicStats 건너뜀","5. getCategoryStats(돈)","6. judge → 판결문 작성"],"aiUsed":true}', 'P', 11, 6, 7, 1, DATE_ADD(@lw, INTERVAL -180 MINUTE)),
  (42, 1, 'D', '고양이는 피고가 데려간다. 피고는 원고가 한 달에 두 번 이상 고양이를 만날 수 있게 하고, 장기간 집을 비울 때는 원고에게 먼저 돌봄을 부탁한다.', '[{"issue":"고양이는 누구의 것인가","judgment":"피고는 보호소에서 직접 입양 절차를 밟았고 입양 서류와 동물 등록에 이름이 올라 있으며, 사료와 병원비 등 비용을 모두 부담했다. 현행법상 동물은 소유권의 대상이므로 민법 제211조에 따라 고양이의 소유자는 피고다."},{"issue":"원고가 2년 동안 돌본 사정을 어떻게 볼 것인가","judgment":"원고가 2년 동안 거의 매일 고양이를 돌본 것은 고양이의 건강한 성장에 큰 몫을 했고, 고양이와의 유대도 분명하다. 소유권을 바꿀 사유는 아니지만, 피고가 원고의 만남을 보장하고 돌봄을 먼저 부탁하겠다고 밝혔으므로 이를 판결에 담는다."}]', '🐈 이사 첫 주말, 피고는 고양이 사진 10장을 원고에게 보내기', '[]', '[]', '[{"ref":"민법 제211조","title":"소유권의 내용","excerpt":"제211조(소유권의 내용) 소유자는 법률의 범위내에서 그 소유물을 사용, 수익, 처분할 권리가 있다.","url":"https://www.law.go.kr/법령/민법/제211조"}]', '{"trace":["1. getCaseSummary, getStatement(A/B 익명), getArguments","2. extractIssues → 2개 [PROPERTY, RELATION]","3. searchPrecedents x2 → 판례 0건","3-1. searchLaws x1 → 조문 1건 [민법 제211조]","4. [PROPERTY] \\"고양이는 누구의 것인가\\" - webSearch, getPublicStats 건너뜀","4. [RELATION] \\"원고가 2년 동안 돌본 사정을 어떻게 볼 것인가\\" - webSearch, getPublicStats 건너뜀","5. getCategoryStats(생활)","6. judge → 판결문 작성"],"aiUsed":true}', 'P', 11, 9, 6, 0, DATE_ADD(@lw, INTERVAL -90 MINUTE)),
  (43, 1, 'D', '원고의 청구를 기각한다. 피고는 스스로 밝힌 대로 원고와 팀 동기들에게 당첨 기념 저녁을 산다.', '[{"issue":"불러 준 번호에 당첨금 지분이 있는가","judgment":"원고는 피고의 물음에 장난스럽게 번호를 불러 주었을 뿐, 함께 복권을 사거나 당첨금을 나누자는 약속은 없었다. 민법 제703조의 조합처럼 공동으로 사업을 하기로 한 약정이 없었고, 복권값과 위험도 피고 혼자 부담했으므로 원고에게 당첨금을 청구할 권리는 없다."},{"issue":"피고의 감사 표시는 충분했는가","judgment":"원고의 번호가 당첨에 기여한 것은 사실이고, 원고가 커피 한 잔으로는 서운함을 느낀 것도 이해된다. 피고가 저녁을 사겠다고 밝혔으므로, 법적 의무가 아닌 고마움의 표시로 이를 판결에 담는다."}]', '🍀 다음 복권은 원고가 직접 사서, 피고에게 번호 불러 달라고 하기', '[]', '[]', NULL, '{"trace":["1. getCaseSummary, getStatement(A/B 익명), getArguments","2. extractIssues → 2개 [MONEY, PROMISE]","3. searchPrecedents x2 → 판례 0건","4. [MONEY] \\"불러 준 번호에 당첨금 지분이 있는가\\" - webSearch, getPublicStats 건너뜀","4. [PROMISE] \\"피고의 감사 표시는 충분했는가\\" - webSearch, getPublicStats 건너뜀","5. getCategoryStats(돈)","6. judge → 판결문 작성"],"aiUsed":true}', 'D', 4, 15, 5, 1, DATE_ADD(@lw, INTERVAL 1200 MINUTE)),
  (44, 1, 'P', '다음 달부터 부모님 휴대폰 요금과 OTT 구독료는 원고와 피고가 반씩 낸다. 지난 4년치를 돌려줄 의무는 없으며, 피고는 제안한 대로 이번 부모님 생신 선물을 혼자 준비한다.', '[{"issue":"앞으로의 비용을 나눠 내야 하는가","judgment":"부모님의 통신비는 자녀들이 함께 부담할 수 있는 생활비이고, 피고도 사정을 알았다면 나눠 냈을 것이라고 진술했다. 원고의 반반 제안은 합리적이며 피고도 동의했다."},{"issue":"지난 4년치를 나눠 내야 하는가","judgment":"원고는 피고에게 비용을 알리거나 분담을 요청한 적이 없고, 피고는 그 사이 용돈과 선물로 따로 부모님을 챙겨 왔다. 알리지 않은 지난 비용을 사후에 나누라고 할 근거는 부족하다. 다만 원고의 4년간의 부담을 고려한 피고의 자발적 제안은 그대로 주문에 담는다."}]', '📊 남매 단톡방에 "부모님 지출표" 공유 시트 만들기, 첫 칸은 언니가 채우기', '[]', '[]', NULL, '{"trace":["1. getCaseSummary, getStatement(A/B 익명), getArguments","2. extractIssues → 2개 [MONEY, RELATION]","3. searchPrecedents x2 → 판례 0건","4. [MONEY] \\"앞으로의 비용을 나눠 내야 하는가\\" - webSearch, getPublicStats 건너뜀","4. [RELATION] \\"지난 4년치를 나눠 내야 하는가\\" - webSearch, getPublicStats 건너뜀","5. getCategoryStats(가족)","6. judge → 판결문 작성"],"aiUsed":true}', 'P', 14, 3, 7, 1, DATE_ADD(@lw, INTERVAL 1320 MINUTE)),
  (45, 1, 'P', '피고는 원고에게 같은 종류의 푸딩 하나를 사 준다. 앞으로 이름이 붙은 음식이 버려질 것 같으면 먹기 전에 주인에게 먼저 알린다.', '[{"issue":"버려질 것 같다는 이유로 남의 음식을 먹어도 되는가","judgment":"원고의 이름이 붙은 푸딩은 원고의 물건이며, 유통기한이 당일이라는 사정은 그날 안에 먹을 수 있다는 뜻이다. 총무팀은 유통기한이 지난 음식만 정리하므로 버려질 것이라는 판단은 확인되지 않은 추측이었다. 과실로 원고의 물건을 소비한 것은 민법 제750조에 따른 배상 대상이다."},{"issue":"음식 낭비를 막으려는 사정을 고려할 수 있는가","judgment":"피고에게 음식이 버려지는 것을 막으려는 뜻이 있었던 점은 인정된다. 그러나 민법 제734조의 취지처럼, 남의 일을 대신할 때는 그 사람에게 가장 이익이 되는 방법을 골라야 하며 이 사건에서는 주인에게 알리는 것이 그 방법이었다. 피고 스스로 이를 인정하고 배상을 약속했으므로 이를 주문으로 정한다."}]', '🍮 피고는 푸딩을 사 주면서 숟가락도 같이 챙겨 주기', '[]', '[]', '[{"ref":"민법 제750조","title":"불법행위의 내용","excerpt":"제750조(불법행위의 내용) 고의 또는 과실로 인한 위법행위로 타인에게 손해를 가한 자는 그 손해를 배상할 책임이 있다.","url":"https://www.law.go.kr/법령/민법/제750조"}]', '{"trace":["1. getCaseSummary, getStatement(A/B 익명), getArguments","2. extractIssues → 2개 [PROPERTY, NORM]","3. searchPrecedents x2 → 판례 0건","3-1. searchLaws x1 → 조문 1건 [민법 제750조]","4. [PROPERTY] \\"버려질 것 같다는 이유로 남의 음식을 먹어도 되는가\\" - webSearch, getPublicStats 건너뜀","4. [NORM] \\"음식 낭비를 막으려는 사정을 고려할 수 있는가\\" - webSearch, getPublicStats 건너뜀","5. getCategoryStats(음식)","6. judge → 판결문 작성"],"aiUsed":true}', 'D', 8, 11, 4, 0, DATE_ADD(@lw, INTERVAL 2430 MINUTE)),
  (46, 1, 'D', '원고의 지분 청구를 기각한다. 피고는 스스로 밝힌 대로 회사 소개 등에 원고를 최초 아이디어를 함께 이야기한 사람으로 언급하여 감사를 표한다.', '[{"issue":"말로 낸 아이디어로 지분을 청구할 수 있는가","judgment":"원고가 술자리에서 반찬 정기배송 아이디어를 처음 말했다는 사실은 녹음으로 확인된다. 그러나 두 사람 사이에 함께 사업을 하거나 지분을 나누기로 한 약정은 없었다. 민법 제703조의 조합은 서로 출자하여 공동사업을 하기로 약정해야 성립하므로, 아이디어를 말한 것만으로 지분이 생기지는 않는다."},{"issue":"원고가 창업을 응원한 사정","judgment":"피고는 창업 전에 원고에게 알렸고, 원고는 응원의 뜻을 밝혔다. 이후 1년 동안 자금과 노력을 들여 사업을 만든 것은 피고다. 다만 원고의 대화가 창업의 계기가 된 점은 피고도 인정했으므로, 피고가 제안한 감사 표시를 판결에 담는다."}]', '🍱 피고는 원고 집 앞으로 반찬 정기배송 3개월 무료 이용권 보내기', '[]', '[]', NULL, '{"trace":["1. getCaseSummary, getStatement(A/B 익명), getArguments","2. extractIssues → 2개 [PROPERTY, PROMISE]","3. searchPrecedents x2 → 판례 0건","4. [PROPERTY] \\"말로 낸 아이디어로 지분을 청구할 수 있는가\\" - webSearch, getPublicStats 건너뜀","4. [PROMISE] \\"원고가 창업을 응원한 사정\\" - webSearch, getPublicStats 건너뜀","5. getCategoryStats(직장)","6. judge → 판결문 작성"],"aiUsed":true}', 'D', 7, 12, 5, 1, DATE_ADD(@lw, INTERVAL 2700 MINUTE)),
  (47, 1, 'D', '피고가 연애 전에 세운 계획대로 혼자 여행한 것은 정당하다. 다만 피고는 앞으로 2일 이상 떠나는 개인 일정은 최소 2주 전에 원고에게 알린다.', '[{"issue":"연애 전에 세운 개인 계획을 연인과 함께 다시 정해야 하는가","judgment":"피고의 여행은 교제 전 혼자 쉬기 위해 1인 숙소로 예약된 계획이다. 교제가 시작되었다는 이유만으로 이미 세운 개인 계획을 연인과 함께 다시 짜야 할 의무는 없다. 피고가 여행 중 매일 연락하며 관계를 이어간 점도 고려했다."},{"issue":"출국 사흘 전에 알린 것이 적절했는가","judgment":"사귄 지 한 달 동안 5일 해외 일정을 알리지 않은 것은 원고에게 서운함을 줄 만하다. 피고도 이를 인정했다. 함께 가자고 물어볼 의무는 없지만, 연인에게 긴 부재를 미리 알리는 것은 기본적인 배려이므로 앞으로의 약속으로 정한다."}]', '🗺️ 피고는 다음 여행 계획표 초안을 먼저 만들어 원고에게 내밀기', (SELECT JSON_ARRAYAGG(case_no) FROM trial_case WHERE case_id IN (39)), '[]', NULL, '{"trace":["1. getCaseSummary, getStatement(A/B 익명), getArguments","2. extractIssues → 2개 [RELATION, PROMISE]","3. searchPrecedents x2 → 판례 1건","4. [RELATION] \\"연애 전에 세운 개인 계획을 연인과 함께 다시 정해야 …\\" - webSearch, getPublicStats 건너뜀","4. [PROMISE] \\"출국 사흘 전에 알린 것이 적절했는가\\" - webSearch, getPublicStats 건너뜀","5. getCategoryStats(연애)","6. judge → 판결문 작성"],"aiUsed":true}', 'D', 5, 13, 6, 1, DATE_ADD(@lw, INTERVAL 4110 MINUTE)),
  (48, 1, 'P', '피고는 선물이 겹친 사실을 알리지 않고 원고와 상의 없이 판매한 데 대해 원고에게 사과한다.', '[{"issue":"받은 선물을 파는 것은 잘못인가","judgment":"선물은 받는 순간 받은 사람의 물건이 되므로, 민법 제554조의 증여에 비추어 피고가 이어폰을 판 것 자체를 잘못이라고 할 수는 없다. 피고가 같은 제품을 이미 가지고 있었다는 사정도 인정된다."},{"issue":"사과가 필요한가","judgment":"다만 피고는 선물을 받은 자리나 판매하기 전에 원고에게 사정을 말할 기회가 있었고, 원고는 그 사실을 판매 글을 통해 알게 되었다. 피고도 이 점을 인정하고 사과의 뜻을 밝혔으므로, 원고가 바라는 사과는 받아들여져야 한다."}]', '🎧 피고는 판매 금액 15만 원으로 원고 생일 선물을 미리 고민하기 (두 주 동안)', '[]', '[]', NULL, '{"trace":["1. getCaseSummary, getStatement(A/B 익명), getArguments","2. extractIssues → 2개 [NORM, RELATION]","3. searchPrecedents x2 → 판례 0건","4. [NORM] \\"받은 선물을 파는 것은 잘못인가\\" - webSearch, getPublicStats 건너뜀","4. [RELATION] \\"사과가 필요한가\\" - webSearch, getPublicStats 건너뜀","5. getCategoryStats(친구)","6. judge → 판결문 작성"],"aiUsed":true}', 'P', 13, 6, 5, 1, DATE_ADD(@lw, INTERVAL 4200 MINUTE)),
  (49, 1, 'SETTLE', '피고는 원고에게 레슨비의 절반인 15만 원을 지급하고, 결혼식 날 전하려던 감사 선물을 함께 전달한다.', '[{"issue":"스스로 한 준비도 보상해야 하는가","judgment":"피고가 레슨을 요구한 것은 아니므로 원고가 레슨비 전부를 청구할 권리는 없다. 그러나 피고는 결혼식 3주 전 원고가 레슨을 받고 있다는 사실을 알고 있었다."},{"issue":"축가 취소를 늦게 알린 책임","judgment":"축가를 업체로 바꾸기로 한 것은 결혼식 사흘 전이었는데, 피고는 하루 전 저녁에야 원고에게 알렸다. 민법 제2조의 신의성실에 비추어 부탁을 거둘 때는 상대방의 준비를 고려해 지체 없이 알렸어야 한다. 피고 스스로 레슨비의 절반을 부담하겠다고 밝혔으므로 이를 판결로 정한다."}]', '🎤 피고 부부는 집들이 때 원고에게 그 축가를 정식으로 부탁하기', '[]', '[]', NULL, '{"trace":["1. getCaseSummary, getStatement(A/B 익명), getArguments","2. extractIssues → 2개 [MONEY, PROMISE]","3. searchPrecedents x2 → 판례 0건","4. [MONEY] \\"스스로 한 준비도 보상해야 하는가\\" - webSearch, getPublicStats 건너뜀","4. [PROMISE] \\"축가 취소를 늦게 알린 책임\\" - webSearch, getPublicStats 건너뜀","5. getCategoryStats(친구)","6. judge → 판결문 작성"],"aiUsed":true}', 'SETTLE', 9, 4, 11, 1, DATE_ADD(@lw, INTERVAL 5400 MINUTE)),
  (50, 1, 'SETTLE', '돈으로 하는 효도와 시간으로 하는 효도는 줄을 세울 수 없다. 피고는 원고에게 그동안의 수고에 고맙다는 말을 직접 하고, 한 달에 한 번 주말에 부모님 병원 동행을 맡는다.', '[{"issue":"효도의 크기를 비교할 수 있는가","judgment":"부모님께 보내는 생활비와 매주 찾아가는 돌봄은 서로 다른 필요를 채운다. 피고의 경제적 지원과 원고의 시간과 노동은 모두 부모님의 생활에 필요한 기여로, 어느 한쪽이 더 크다고 판단할 기준이 없다."},{"issue":"추석의 발언과 그 뒤의 해결","judgment":"친척들 앞에서 생활비 액수를 꺼낸 발언은 원고의 수고를 가볍게 만들었다. 다만 피고가 변론에서 그 말이 미안함에서 나온 것임을 밝히고 사과했으며, 양측이 서로의 기여를 인정하는 데 뜻을 모았으므로 화해를 권고한다."}]', '🍲 형제가 같이 부모님 모시고 외식, 계산은 형이 하되 메뉴는 동생이 고르기', '[]', '[]', NULL, '{"trace":["1. getCaseSummary, getStatement(A/B 익명), getArguments","2. extractIssues → 2개 [RELATION, RELATION]","3. searchPrecedents x2 → 판례 0건","4. [RELATION] \\"효도의 크기를 비교할 수 있는가\\" - webSearch, getPublicStats 건너뜀","4. [RELATION] \\"추석의 발언과 그 뒤의 해결\\" - webSearch, getPublicStats 건너뜀","5. getCategoryStats(가족)","6. judge → 판결문 작성"],"aiUsed":true}', 'SETTLE', 6, 2, 16, 1, DATE_ADD(@lw, INTERVAL 5520 MINUTE)),
  (51, 1, 'D', '머리 모양은 누구의 것도 아니므로 피고가 같은 스타일을 한 것은 잘못이 아니다. 피고는 원고의 서운함을 농담으로 넘긴 데 대해 사과하고, 다음 미용실 방문은 두 사람이 함께 간다.', '[{"issue":"친구의 머리 모양을 따라 하는 것이 잘못인가","judgment":"머리 모양은 특정인이 독점할 수 있는 것이 아니며, 피고는 디자이너의 추천을 받아 자신의 얼굴형에 맞게 기장을 달리했다. 같은 공간에서 비슷해 보이는 불편은 이해되나, 이를 이유로 피고에게 미리 허락을 받을 의무를 지우기는 어렵다."},{"issue":"서운함을 대하는 방식","judgment":"원고가 서운함을 말했을 때 \\"머리에 저작권 있어?\\"라고 답한 것은 원고의 감정을 가볍게 넘긴 반응이었다. 피고도 이를 사과했고 원고는 머리를 바꿀 필요가 없다고 밝혔으므로, 양측이 제안한 방식대로 정리한다."}]', '💇 다음 미용실은 함께 가서 서로의 새 스타일을 골라 주기', '[]', '[]', NULL, '{"trace":["1. getCaseSummary, getStatement(A/B 익명), getArguments","2. extractIssues → 2개 [TASTE, RELATION]","3. searchPrecedents x2 → 판례 0건","4. [TASTE] \\"친구의 머리 모양을 따라 하는 것이 잘못인가\\" - webSearch, getPublicStats 건너뜀","4. [RELATION] \\"서운함을 대하는 방식\\" - webSearch, getPublicStats 건너뜀","5. getCategoryStats(친구)","6. judge → 판결문 작성"],"aiUsed":true}', 'D', 5, 14, 5, 1, DATE_ADD(@lw, INTERVAL 6540 MINUTE)),
  (52, 1, 'SETTLE', '양측은 앞으로 서로의 업무를 고치거나 보완했을 때 그날 안에 메신저로 알린다. 피고가 성과 회의에서 사실을 말한 것은 잘못이 아니며, 원고는 피고의 사과를 받아들인다.', '[{"issue":"성과 회의에서 지난 일을 말한 것이 동료를 깎아내린 행동인가","judgment":"팀장이 구체적인 협업 사례를 요구한 자리에서 피고가 실제로 한 일을 말한 것은 정당한 자기 평가의 범위에 있다. 다만 보고서 작성자가 누구인지 팀원들이 알 수 있는 상황에서 \\"수치를 고쳤다\\"는 표현은 원고에게 당혹스러울 수 있었다. 피고가 회의 뒤 사과한 점을 고려하면 고의로 깎아내리려 했다고 보기는 어렵다."},{"issue":"도운 일을 그때 말하지 않은 것","judgment":"피고가 마감에 쫓겨 그때 말하지 못한 사정은 이해된다. 그러나 이 사건의 오해는 대부분 그 시점의 침묵에서 시작되었다. 양측이 변론 중 같은 해결책에 동의했으므로, 그 약속을 판결 주문으로 정한다."}]', '☕ 원고는 석 달 늦은 감사 인사로 피고에게 커피 한 잔', '[]', '[]', NULL, '{"trace":["1. getCaseSummary, getStatement(A/B 익명), getArguments","2. extractIssues → 2개 [NORM, NORM]","3. searchPrecedents x2 → 판례 0건","4. [NORM] \\"성과 회의에서 지난 일을 말한 것이 동료를 깎아내린 행…\\" - webSearch, getPublicStats 건너뜀","4. [NORM] \\"도운 일을 그때 말하지 않은 것\\" - webSearch, getPublicStats 건너뜀","5. getCategoryStats(직장)","6. judge → 판결문 작성"],"aiUsed":true}', 'SETTLE', 8, 6, 9, 1, DATE_ADD(@lw, INTERVAL 6900 MINUTE)),
  (53, 1, 'SETTLE', '피고는 이번 달부터 가족 요금제 이용료 가운데 자기 몫과 부모님 몫의 절반을 매달 원고에게 보낸다. 지난 1년 치 이용료는 청구하지 않는다.', '[{"issue":"\\"그냥 써\\"는 언제까지 유효한가","judgment":"원고는 피고가 취업 준비생이던 때 대가 없이 쓰게 했으므로, 민법 제609조의 사용대차처럼 지난 1년 동안의 사용은 무상으로 허락된 것이다. 이미 무상으로 허락한 기간의 이용료를 뒤늦게 청구할 수는 없다."},{"issue":"앞으로의 이용료","judgment":"다만 민법 제613조의 취지처럼 사정이 바뀌었다면 빌려준 사람은 무상 사용을 그만두게 할 수 있다. 피고는 취업해 수입이 생겼고, 스스로 앞으로 자기 몫과 부모님 몫의 절반을 내겠다고 밝혔으므로 이를 판결로 정한다."}]', '💌 피고는 언니에게 "1년 동안 고마웠어" 손편지 쓰기', '[]', '[]', NULL, '{"trace":["1. getCaseSummary, getStatement(A/B 익명), getArguments","2. extractIssues → 2개 [MONEY, PROMISE]","3. searchPrecedents x2 → 판례 0건","4. [MONEY] \\"\\"그냥 써\\"는 언제까지 유효한가\\" - webSearch, getPublicStats 건너뜀","4. [PROMISE] \\"앞으로의 이용료\\" - webSearch, getPublicStats 건너뜀","5. getCategoryStats(가족)","6. judge → 판결문 작성"],"aiUsed":true}', 'SETTLE', 6, 8, 10, 1, DATE_ADD(@lw, INTERVAL 7050 MINUTE)),
  (54, 1, 'D', '피고가 단체 선물에서 빠지고 따로 선물한 것은 개인의 자유로 정당하다. 다만 피고는 앞으로 단체 선물이 있는 자리에서 따로 선물할 때는 미리 알리거나 다른 날 건넨다.', '[{"issue":"단체 선물에서 빠지고 따로 더 비싼 선물을 하는 것이 잘못인가","judgment":"선물의 대상과 금액은 주는 사람이 정할 수 있으며, 피고는 단톡방에 미리 빠진다고 알렸고 향수도 단체 선물 논의 전에 준비해 두었다. 피고가 단체 선물을 초라하게 만들려는 의도를 가졌다고 볼 사정은 없다."},{"issue":"같은 자리에서 선물을 준 방식에 대한 판단","judgment":"같은 자리에서 금액 차이가 큰 선물이 연달아 열리며 원고 등이 민망함을 느낀 것은 이해된다. 피고도 이를 받아들이고 앞으로의 방식을 바꾸겠다고 밝혔으므로, 그 약속을 주문으로 정한다."}]', '🎁 피고는 다음 모임 때 단체 선물 모금에 1만 원 더 보태기', (SELECT JSON_ARRAYAGG(case_no) FROM trial_case WHERE case_id IN (41)), '[]', NULL, '{"trace":["1. getCaseSummary, getStatement(A/B 익명), getArguments","2. extractIssues → 2개 [RELATION, NORM]","3. searchPrecedents x2 → 판례 1건","4. [RELATION] \\"단체 선물에서 빠지고 따로 더 비싼 선물을 하는 것이 …\\" - webSearch, getPublicStats 건너뜀","4. [NORM] \\"같은 자리에서 선물을 준 방식에 대한 판단\\" - webSearch, getPublicStats 건너뜀","5. getCategoryStats(친구)","6. judge → 판결문 작성"],"aiUsed":true}', 'P', 12, 6, 6, 0, DATE_ADD(@lw, INTERVAL 8100 MINUTE)),
  (55, 1, 'D', '원고의 청구를 기각한다. 피고는 스스로 밝힌 대로 원고와 함께 화원에 가서 새 몬스테라를 고르는 것을 돕는다.', '[{"issue":"맡은 화분이 죽으면 맡은 사람이 책임지는가","judgment":"피고는 대가 없이 화분을 맡았으므로, 민법 제695조에 따라 자기 재산과 동일한 주의로 보관하면 된다. 피고는 원고의 메모대로 일주일에 두 번 물을 주었고 그때마다 사진을 남겼으며, 맡을 당시에도 일부 잎이 노랗게 변해 있었다."},{"issue":"피고에게 주의 의무 위반이 있었는가","judgment":"남향 거실의 강한 햇빛이 화분에 영향을 주었을 수 있으나, 원고는 햇빛에 관한 안내를 하지 않았고 피고는 받은 안내를 지켰다. 마지막 물을 준 뒤 닷새가 비었다는 사정만으로 피고가 자기 화분보다 소홀히 돌봤다고 보기는 어렵다."}]', '🪴 새 몬스테라 이름은 피고가 짓고, 원고는 첫 새잎 사진을 피고에게 보내기', '[]', '[]', '[{"ref":"민법 제695조","title":"무상수치인의 주의의무","excerpt":"제695조(무상수치인의 주의의무) 보수없이 임치를 받은 자는 임치물을 자기재산과 동일한 주의로 보관하여야 한다.","url":"https://www.law.go.kr/법령/민법/제695조"}]', '{"trace":["1. getCaseSummary, getStatement(A/B 익명), getArguments","2. extractIssues → 2개 [PROPERTY, NORM]","3. searchPrecedents x2 → 판례 0건","3-1. searchLaws x1 → 조문 1건 [민법 제695조]","4. [PROPERTY] \\"맡은 화분이 죽으면 맡은 사람이 책임지는가\\" - webSearch, getPublicStats 건너뜀","4. [NORM] \\"피고에게 주의 의무 위반이 있었는가\\" - webSearch, getPublicStats 건너뜀","5. getCategoryStats(이웃)","6. judge → 판결문 작성"],"aiUsed":true}', 'D', 7, 12, 5, 1, DATE_ADD(@lw, INTERVAL 8400 MINUTE)),
  (56, 1, 'D', '피고가 입에 맞지 않는 음식을 덜 먹은 것은 성의가 없는 행동이 아니다. 다만 피고는 다음에 비슷한 자리에서 덜 먹는 이유를 짧게 말하고, 원고는 피고의 몫으로 싱거운 메뉴 하나를 준비한다.', '[{"issue":"초대받은 사람은 음식을 일정량 이상 먹어야 하는가","judgment":"음식의 맛과 간은 사람마다 다르게 느끼는 취향의 영역이며, 건강상 이유로 짠 음식을 피하는 사정도 존중되어야 한다. 피고는 선물을 준비하고 집들이 내내 칭찬과 설거지로 성의를 보였으므로, 음식을 덜 먹었다는 이유만으로 성의가 없었다고 보기 어렵다."},{"issue":"서운함은 어디서 생겼는가","judgment":"원고의 서운함은 피고가 덜 먹는 이유를 알지 못한 데서 비롯되었고, 다음 날 \\"좀 짰다\\"는 답이 이를 키웠다. 피고가 거짓말을 하지 않은 것은 이해되나, 그 자리에서 이유를 짧게 말했다면 오해를 줄일 수 있었다. 양측이 최종변론에서 같은 방향의 해결에 동의했다."}]', '🥗 다음 집들이에는 피고가 싱거운 반찬 하나를 직접 들고 가기', (SELECT JSON_ARRAYAGG(case_no) FROM trial_case WHERE case_id IN (30)), '[]', NULL, '{"trace":["1. getCaseSummary, getStatement(A/B 익명), getArguments","2. extractIssues → 2개 [TASTE, NORM]","3. searchPrecedents x2 → 판례 1건","4. [TASTE] \\"초대받은 사람은 음식을 일정량 이상 먹어야 하는가\\" - webSearch, getPublicStats 건너뜀","4. [NORM] \\"서운함은 어디서 생겼는가\\" - webSearch, getPublicStats 건너뜀","5. getCategoryStats(음식)","6. judge → 판결문 작성"],"aiUsed":true}', 'SETTLE', 4, 7, 12, 0, DATE_ADD(@lw, INTERVAL 8580 MINUTE)),
  (57, 1, 'P', '피고는 원고에게 차액 1만 원을 보내고, 원고의 물건을 묻지 않고 처리한 데 대해 사과한다. 앞으로 잘못 배송된 물건은 주인에게 먼저 알리고 보관한다.', '[{"issue":"잘못 배송된 신선식품을 상할까 봐 먹은 것이 정당한가","judgment":"피고는 원고의 이름과 호수가 적힌 상자를 확인 없이 열었다. 민법 제734조의 취지에 따르면, 남의 물건을 대신 맡게 된 사람은 그 주인에게 가장 이익이 되고 주인의 뜻에 맞는 방법으로 처리해야 한다. 냉장 보관 후 주인에게 알리는 방법이 가능했으므로, 이를 먹은 것은 정당한 처리로 보기 어렵다."},{"issue":"손해는 회복되었는가","judgment":"피고가 스스로 먼저 연락하고 금전으로 배상한 점, 차액 1만 원도 보내겠다고 한 점에서 재산상 손해는 회복된다고 본다. 원고도 금전 문제는 정리되었다고 밝혔다. 다만 원고가 바란 것은 물건이 주인의 것임을 인정하는 사과였으므로 이를 주문에 담는다."}]', '🧺 피고는 원고 부모님께 드릴 과일 바구니를 원고 편에 전하기', (SELECT JSON_ARRAYAGG(case_no) FROM trial_case WHERE case_id IN (45)), '[]', NULL, '{"trace":["1. getCaseSummary, getStatement(A/B 익명), getArguments","2. extractIssues → 2개 [PROPERTY, MONEY]","3. searchPrecedents x2 → 판례 1건","4. [PROPERTY] \\"잘못 배송된 신선식품을 상할까 봐 먹은 것이 정당한가\\" - webSearch, getPublicStats 건너뜀","4. [MONEY] \\"손해는 회복되었는가\\" - webSearch, getPublicStats 건너뜀","5. getCategoryStats(이웃)","6. judge → 판결문 작성"],"aiUsed":true}', 'P', 10, 5, 9, 1, DATE_ADD(@lw, INTERVAL 9660 MINUTE)),
  (58, 1, 'P', '피고는 남은 질문을 한 번에 정리해 회사(팀장)를 통해 원고에게 공식 요청하고, 원고는 그 자리에서 한 차례 성실히 답한다. 그 뒤로 원고는 업무 연락에 답할 의무가 없다.', '[{"issue":"퇴사자에게 업무 질문에 계속 답할 의무가 있는가","judgment":"원고의 근로관계는 퇴사로 끝났고, 원고는 인수인계서를 남기고 한 달간 질문에 답했다. 석 달 동안 41건의 개별 연락은 \\"한두 번\\"의 도리를 넘는 수준이다. 인수인계에 빠진 내용을 보완하는 일은 회사가 퇴사자에게 정식으로 요청하고 조율할 일이지, 남은 동료가 개인적으로 계속 연락할 일이 아니다."},{"issue":"인수인계가 충분하지 않았던 책임","judgment":"모든 예외를 문서에 담기 어렵다는 점에서 원고의 인수인계가 완벽했다고 보기는 어렵다. 그러나 이를 메우는 방식은 원고가 제안한 한 번의 공식 자리로 충분하다. 피고가 회사 지시에 따라 연락한 사정은 인정되며, 이 사건의 근본 원인은 인수인계 기간과 절차를 마련하지 않은 회사에 있다."}]', '📋 피고는 질문 목록을 한 장으로 정리하고, 원고는 답변 시간에 커피는 회사 법카로', (SELECT JSON_ARRAYAGG(case_no) FROM trial_case WHERE case_id IN (52)), '[]', NULL, '{"trace":["1. getCaseSummary, getStatement(A/B 익명), getArguments","2. extractIssues → 2개 [NORM, NORM]","3. searchPrecedents x2 → 판례 1건","4. [NORM] \\"퇴사자에게 업무 질문에 계속 답할 의무가 있는가\\" - webSearch, getPublicStats 건너뜀","4. [NORM] \\"인수인계가 충분하지 않았던 책임\\" - webSearch, getPublicStats 건너뜀","5. getCategoryStats(직장)","6. judge → 판결문 작성"],"aiUsed":true}', 'P', 17, 3, 4, 1, DATE_ADD(@lw, INTERVAL 9900 MINUTE));

-- 배심원 논리력 (Elo) - 선고된 사건 순서대로 정산한 결과
INSERT INTO elo_history (member_id, case_id, before_elo, after_elo, created_at) VALUES
  (11, 23, 1500, 1528, DATE_ADD(@lw, INTERVAL -26160 MINUTE)),
  (28, 23, 1500, 1496, DATE_ADD(@lw, INTERVAL -26160 MINUTE)),
  (41, 23, 1500, 1496, DATE_ADD(@lw, INTERVAL -26160 MINUTE)),
  (21, 23, 1500, 1496, DATE_ADD(@lw, INTERVAL -26160 MINUTE)),
  (7, 23, 1500, 1496, DATE_ADD(@lw, INTERVAL -26160 MINUTE)),
  (13, 23, 1500, 1528, DATE_ADD(@lw, INTERVAL -26160 MINUTE)),
  (15, 23, 1500, 1528, DATE_ADD(@lw, INTERVAL -26160 MINUTE)),
  (3, 23, 1500, 1528, DATE_ADD(@lw, INTERVAL -26160 MINUTE)),
  (34, 23, 1500, 1496, DATE_ADD(@lw, INTERVAL -26160 MINUTE)),
  (5, 23, 1500, 1496, DATE_ADD(@lw, INTERVAL -26160 MINUTE)),
  (23, 23, 1500, 1496, DATE_ADD(@lw, INTERVAL -26160 MINUTE)),
  (36, 23, 1500, 1528, DATE_ADD(@lw, INTERVAL -26160 MINUTE)),
  (8, 23, 1500, 1496, DATE_ADD(@lw, INTERVAL -26160 MINUTE)),
  (14, 23, 1500, 1496, DATE_ADD(@lw, INTERVAL -26160 MINUTE)),
  (26, 23, 1500, 1528, DATE_ADD(@lw, INTERVAL -26160 MINUTE)),
  (24, 23, 1500, 1496, DATE_ADD(@lw, INTERVAL -26160 MINUTE)),
  (12, 23, 1500, 1528, DATE_ADD(@lw, INTERVAL -26160 MINUTE)),
  (22, 23, 1500, 1528, DATE_ADD(@lw, INTERVAL -26160 MINUTE)),
  (40, 23, 1500, 1528, DATE_ADD(@lw, INTERVAL -26160 MINUTE)),
  (17, 23, 1500, 1496, DATE_ADD(@lw, INTERVAL -26160 MINUTE)),
  (2, 23, 1500, 1528, DATE_ADD(@lw, INTERVAL -26160 MINUTE)),
  (35, 23, 1500, 1496, DATE_ADD(@lw, INTERVAL -26160 MINUTE)),
  (32, 23, 1500, 1528, DATE_ADD(@lw, INTERVAL -26160 MINUTE)),
  (9, 23, 1500, 1496, DATE_ADD(@lw, INTERVAL -26160 MINUTE)),
  (34, 24, 1496, 1522, DATE_ADD(@lw, INTERVAL -23220 MINUTE)),
  (33, 24, 1500, 1526, DATE_ADD(@lw, INTERVAL -23220 MINUTE)),
  (5, 24, 1496, 1522, DATE_ADD(@lw, INTERVAL -23220 MINUTE)),
  (23, 24, 1496, 1490, DATE_ADD(@lw, INTERVAL -23220 MINUTE)),
  (32, 24, 1528, 1553, DATE_ADD(@lw, INTERVAL -23220 MINUTE)),
  (21, 24, 1496, 1522, DATE_ADD(@lw, INTERVAL -23220 MINUTE)),
  (18, 24, 1500, 1494, DATE_ADD(@lw, INTERVAL -23220 MINUTE)),
  (39, 24, 1500, 1526, DATE_ADD(@lw, INTERVAL -23220 MINUTE)),
  (11, 24, 1528, 1553, DATE_ADD(@lw, INTERVAL -23220 MINUTE)),
  (14, 24, 1496, 1522, DATE_ADD(@lw, INTERVAL -23220 MINUTE)),
  (15, 24, 1528, 1553, DATE_ADD(@lw, INTERVAL -23220 MINUTE)),
  (30, 24, 1500, 1494, DATE_ADD(@lw, INTERVAL -23220 MINUTE)),
  (28, 24, 1496, 1522, DATE_ADD(@lw, INTERVAL -23220 MINUTE)),
  (2, 24, 1528, 1553, DATE_ADD(@lw, INTERVAL -23220 MINUTE)),
  (36, 24, 1528, 1521, DATE_ADD(@lw, INTERVAL -23220 MINUTE)),
  (17, 24, 1496, 1490, DATE_ADD(@lw, INTERVAL -23220 MINUTE)),
  (35, 24, 1496, 1490, DATE_ADD(@lw, INTERVAL -23220 MINUTE)),
  (38, 24, 1500, 1494, DATE_ADD(@lw, INTERVAL -23220 MINUTE)),
  (10, 24, 1500, 1494, DATE_ADD(@lw, INTERVAL -23220 MINUTE)),
  (7, 24, 1496, 1490, DATE_ADD(@lw, INTERVAL -23220 MINUTE)),
  (3, 24, 1528, 1553, DATE_ADD(@lw, INTERVAL -23220 MINUTE)),
  (6, 24, 1500, 1526, DATE_ADD(@lw, INTERVAL -23220 MINUTE)),
  (9, 24, 1496, 1522, DATE_ADD(@lw, INTERVAL -23220 MINUTE)),
  (31, 24, 1500, 1494, DATE_ADD(@lw, INTERVAL -23220 MINUTE)),
  (36, 25, 1521, 1510, DATE_ADD(@lw, INTERVAL -21900 MINUTE)),
  (2, 25, 1553, 1572, DATE_ADD(@lw, INTERVAL -21900 MINUTE)),
  (24, 25, 1496, 1518, DATE_ADD(@lw, INTERVAL -21900 MINUTE)),
  (5, 25, 1522, 1543, DATE_ADD(@lw, INTERVAL -21900 MINUTE)),
  (17, 25, 1490, 1512, DATE_ADD(@lw, INTERVAL -21900 MINUTE)),
  (39, 25, 1526, 1546, DATE_ADD(@lw, INTERVAL -21900 MINUTE)),
  (40, 25, 1528, 1548, DATE_ADD(@lw, INTERVAL -21900 MINUTE)),
  (32, 25, 1553, 1572, DATE_ADD(@lw, INTERVAL -21900 MINUTE)),
  (27, 25, 1500, 1522, DATE_ADD(@lw, INTERVAL -21900 MINUTE)),
  (38, 25, 1494, 1516, DATE_ADD(@lw, INTERVAL -21900 MINUTE)),
  (18, 25, 1494, 1516, DATE_ADD(@lw, INTERVAL -21900 MINUTE)),
  (15, 25, 1553, 1540, DATE_ADD(@lw, INTERVAL -21900 MINUTE)),
  (41, 25, 1496, 1486, DATE_ADD(@lw, INTERVAL -21900 MINUTE)),
  (20, 25, 1500, 1490, DATE_ADD(@lw, INTERVAL -21900 MINUTE)),
  (6, 25, 1526, 1546, DATE_ADD(@lw, INTERVAL -21900 MINUTE)),
  (21, 25, 1522, 1543, DATE_ADD(@lw, INTERVAL -21900 MINUTE)),
  (35, 25, 1490, 1512, DATE_ADD(@lw, INTERVAL -21900 MINUTE)),
  (29, 25, 1500, 1490, DATE_ADD(@lw, INTERVAL -21900 MINUTE)),
  (10, 25, 1494, 1516, DATE_ADD(@lw, INTERVAL -21900 MINUTE)),
  (4, 25, 1500, 1522, DATE_ADD(@lw, INTERVAL -21900 MINUTE)),
  (23, 25, 1490, 1512, DATE_ADD(@lw, INTERVAL -21900 MINUTE)),
  (14, 25, 1522, 1511, DATE_ADD(@lw, INTERVAL -21900 MINUTE)),
  (8, 25, 1496, 1486, DATE_ADD(@lw, INTERVAL -21900 MINUTE)),
  (37, 25, 1500, 1490, DATE_ADD(@lw, INTERVAL -21900 MINUTE)),
  (14, 26, 1511, 1503, DATE_ADD(@lw, INTERVAL -18870 MINUTE)),
  (20, 26, 1490, 1515, DATE_ADD(@lw, INTERVAL -18870 MINUTE)),
  (31, 26, 1494, 1487, DATE_ADD(@lw, INTERVAL -18870 MINUTE)),
  (17, 26, 1512, 1536, DATE_ADD(@lw, INTERVAL -18870 MINUTE)),
  (32, 26, 1572, 1562, DATE_ADD(@lw, INTERVAL -18870 MINUTE)),
  (27, 26, 1522, 1546, DATE_ADD(@lw, INTERVAL -18870 MINUTE)),
  (21, 26, 1543, 1566, DATE_ADD(@lw, INTERVAL -18870 MINUTE)),
  (5, 26, 1543, 1566, DATE_ADD(@lw, INTERVAL -18870 MINUTE)),
  (41, 26, 1486, 1479, DATE_ADD(@lw, INTERVAL -18870 MINUTE)),
  (37, 26, 1490, 1515, DATE_ADD(@lw, INTERVAL -18870 MINUTE)),
  (6, 26, 1546, 1569, DATE_ADD(@lw, INTERVAL -18870 MINUTE)),
  (15, 26, 1540, 1563, DATE_ADD(@lw, INTERVAL -18870 MINUTE)),
  (16, 26, 1500, 1493, DATE_ADD(@lw, INTERVAL -18870 MINUTE)),
  (26, 26, 1528, 1552, DATE_ADD(@lw, INTERVAL -18870 MINUTE)),
  (2, 26, 1572, 1594, DATE_ADD(@lw, INTERVAL -18870 MINUTE)),
  (3, 26, 1553, 1544, DATE_ADD(@lw, INTERVAL -18870 MINUTE)),
  (36, 26, 1510, 1502, DATE_ADD(@lw, INTERVAL -18870 MINUTE)),
  (22, 26, 1528, 1552, DATE_ADD(@lw, INTERVAL -18870 MINUTE)),
  (13, 26, 1528, 1552, DATE_ADD(@lw, INTERVAL -18870 MINUTE)),
  (33, 26, 1526, 1550, DATE_ADD(@lw, INTERVAL -18870 MINUTE)),
  (9, 26, 1522, 1514, DATE_ADD(@lw, INTERVAL -18870 MINUTE)),
  (40, 26, 1548, 1539, DATE_ADD(@lw, INTERVAL -18870 MINUTE)),
  (39, 26, 1546, 1569, DATE_ADD(@lw, INTERVAL -18870 MINUTE)),
  (19, 27, 1500, 1519, DATE_ADD(@lw, INTERVAL -17580 MINUTE)),
  (21, 27, 1566, 1550, DATE_ADD(@lw, INTERVAL -17580 MINUTE)),
  (7, 27, 1490, 1510, DATE_ADD(@lw, INTERVAL -17580 MINUTE)),
  (10, 27, 1516, 1535, DATE_ADD(@lw, INTERVAL -17580 MINUTE)),
  (12, 27, 1528, 1546, DATE_ADD(@lw, INTERVAL -17580 MINUTE)),
  (28, 27, 1522, 1508, DATE_ADD(@lw, INTERVAL -17580 MINUTE)),
  (17, 27, 1536, 1554, DATE_ADD(@lw, INTERVAL -17580 MINUTE)),
  (26, 27, 1552, 1569, DATE_ADD(@lw, INTERVAL -17580 MINUTE)),
  (27, 27, 1546, 1563, DATE_ADD(@lw, INTERVAL -17580 MINUTE)),
  (23, 27, 1512, 1531, DATE_ADD(@lw, INTERVAL -17580 MINUTE)),
  (2, 27, 1594, 1609, DATE_ADD(@lw, INTERVAL -17580 MINUTE)),
  (30, 27, 1494, 1514, DATE_ADD(@lw, INTERVAL -17580 MINUTE)),
  (40, 27, 1539, 1557, DATE_ADD(@lw, INTERVAL -17580 MINUTE)),
  (4, 27, 1522, 1540, DATE_ADD(@lw, INTERVAL -17580 MINUTE)),
  (8, 27, 1486, 1506, DATE_ADD(@lw, INTERVAL -17580 MINUTE)),
  (41, 27, 1479, 1467, DATE_ADD(@lw, INTERVAL -17580 MINUTE)),
  (18, 27, 1516, 1535, DATE_ADD(@lw, INTERVAL -17580 MINUTE)),
  (31, 27, 1487, 1507, DATE_ADD(@lw, INTERVAL -17580 MINUTE)),
  (22, 27, 1552, 1569, DATE_ADD(@lw, INTERVAL -17580 MINUTE)),
  (34, 27, 1522, 1508, DATE_ADD(@lw, INTERVAL -17580 MINUTE)),
  (9, 27, 1514, 1533, DATE_ADD(@lw, INTERVAL -17580 MINUTE)),
  (5, 27, 1566, 1582, DATE_ADD(@lw, INTERVAL -17580 MINUTE)),
  (15, 27, 1563, 1548, DATE_ADD(@lw, INTERVAL -17580 MINUTE)),
  (32, 27, 1562, 1547, DATE_ADD(@lw, INTERVAL -17580 MINUTE)),
  (33, 27, 1550, 1567, DATE_ADD(@lw, INTERVAL -17580 MINUTE)),
  (28, 16, 1508, 1533, DATE_ADD(@lw, INTERVAL -270 HOUR)),
  (3, 16, 1544, 1568, DATE_ADD(@lw, INTERVAL -270 HOUR)),
  (8, 16, 1506, 1531, DATE_ADD(@lw, INTERVAL -270 HOUR)),
  (32, 16, 1547, 1571, DATE_ADD(@lw, INTERVAL -270 HOUR)),
  (34, 16, 1508, 1533, DATE_ADD(@lw, INTERVAL -270 HOUR)),
  (33, 16, 1567, 1590, DATE_ADD(@lw, INTERVAL -270 HOUR)),
  (26, 16, 1569, 1592, DATE_ADD(@lw, INTERVAL -270 HOUR)),
  (14, 16, 1503, 1528, DATE_ADD(@lw, INTERVAL -270 HOUR)),
  (20, 16, 1515, 1540, DATE_ADD(@lw, INTERVAL -270 HOUR)),
  (6, 16, 1569, 1592, DATE_ADD(@lw, INTERVAL -270 HOUR)),
  (40, 16, 1557, 1581, DATE_ADD(@lw, INTERVAL -270 HOUR)),
  (21, 16, 1550, 1574, DATE_ADD(@lw, INTERVAL -270 HOUR)),
  (10, 16, 1535, 1527, DATE_ADD(@lw, INTERVAL -270 HOUR)),
  (24, 16, 1518, 1511, DATE_ADD(@lw, INTERVAL -270 HOUR)),
  (5, 16, 1582, 1573, DATE_ADD(@lw, INTERVAL -270 HOUR)),
  (25, 16, 1500, 1493, DATE_ADD(@lw, INTERVAL -270 HOUR)),
  (17, 16, 1554, 1546, DATE_ADD(@lw, INTERVAL -270 HOUR)),
  (18, 16, 1535, 1527, DATE_ADD(@lw, INTERVAL -270 HOUR)),
  (18, 28, 1527, 1522, DATE_ADD(@lw, INTERVAL -15960 MINUTE)),
  (14, 28, 1528, 1523, DATE_ADD(@lw, INTERVAL -15960 MINUTE)),
  (3, 28, 1568, 1562, DATE_ADD(@lw, INTERVAL -15960 MINUTE)),
  (31, 28, 1507, 1502, DATE_ADD(@lw, INTERVAL -15960 MINUTE)),
  (37, 28, 1515, 1542, DATE_ADD(@lw, INTERVAL -15960 MINUTE)),
  (41, 28, 1467, 1495, DATE_ADD(@lw, INTERVAL -15960 MINUTE)),
  (19, 28, 1519, 1514, DATE_ADD(@lw, INTERVAL -15960 MINUTE)),
  (38, 28, 1516, 1511, DATE_ADD(@lw, INTERVAL -15960 MINUTE)),
  (17, 28, 1546, 1540, DATE_ADD(@lw, INTERVAL -15960 MINUTE)),
  (21, 28, 1574, 1599, DATE_ADD(@lw, INTERVAL -15960 MINUTE)),
  (5, 28, 1573, 1598, DATE_ADD(@lw, INTERVAL -15960 MINUTE)),
  (20, 28, 1540, 1566, DATE_ADD(@lw, INTERVAL -15960 MINUTE)),
  (12, 28, 1546, 1540, DATE_ADD(@lw, INTERVAL -15960 MINUTE)),
  (39, 28, 1569, 1563, DATE_ADD(@lw, INTERVAL -15960 MINUTE)),
  (33, 28, 1590, 1615, DATE_ADD(@lw, INTERVAL -15960 MINUTE)),
  (7, 28, 1510, 1505, DATE_ADD(@lw, INTERVAL -15960 MINUTE)),
  (16, 28, 1493, 1521, DATE_ADD(@lw, INTERVAL -15960 MINUTE)),
  (25, 28, 1493, 1489, DATE_ADD(@lw, INTERVAL -15960 MINUTE)),
  (4, 28, 1540, 1534, DATE_ADD(@lw, INTERVAL -15960 MINUTE)),
  (28, 28, 1533, 1560, DATE_ADD(@lw, INTERVAL -15960 MINUTE)),
  (10, 28, 1527, 1522, DATE_ADD(@lw, INTERVAL -15960 MINUTE)),
  (11, 28, 1553, 1579, DATE_ADD(@lw, INTERVAL -15960 MINUTE)),
  (29, 28, 1490, 1518, DATE_ADD(@lw, INTERVAL -15960 MINUTE)),
  (8, 28, 1531, 1558, DATE_ADD(@lw, INTERVAL -15960 MINUTE)),
  (21, 29, 1599, 1588, DATE_ADD(@lw, INTERVAL -14640 MINUTE)),
  (10, 29, 1522, 1514, DATE_ADD(@lw, INTERVAL -14640 MINUTE)),
  (15, 29, 1548, 1571, DATE_ADD(@lw, INTERVAL -14640 MINUTE)),
  (11, 29, 1579, 1601, DATE_ADD(@lw, INTERVAL -14640 MINUTE)),
  (32, 29, 1571, 1593, DATE_ADD(@lw, INTERVAL -14640 MINUTE)),
  (37, 29, 1542, 1533, DATE_ADD(@lw, INTERVAL -14640 MINUTE)),
  (25, 29, 1489, 1482, DATE_ADD(@lw, INTERVAL -14640 MINUTE)),
  (33, 29, 1615, 1635, DATE_ADD(@lw, INTERVAL -14640 MINUTE)),
  (16, 29, 1521, 1513, DATE_ADD(@lw, INTERVAL -14640 MINUTE)),
  (31, 29, 1502, 1495, DATE_ADD(@lw, INTERVAL -14640 MINUTE)),
  (39, 29, 1563, 1585, DATE_ADD(@lw, INTERVAL -14640 MINUTE)),
  (40, 29, 1581, 1603, DATE_ADD(@lw, INTERVAL -14640 MINUTE)),
  (28, 29, 1560, 1583, DATE_ADD(@lw, INTERVAL -14640 MINUTE)),
  (13, 29, 1552, 1575, DATE_ADD(@lw, INTERVAL -14640 MINUTE)),
  (36, 29, 1502, 1495, DATE_ADD(@lw, INTERVAL -14640 MINUTE)),
  (41, 29, 1495, 1488, DATE_ADD(@lw, INTERVAL -14640 MINUTE)),
  (30, 29, 1514, 1538, DATE_ADD(@lw, INTERVAL -14640 MINUTE)),
  (14, 29, 1523, 1547, DATE_ADD(@lw, INTERVAL -14640 MINUTE)),
  (2, 29, 1609, 1630, DATE_ADD(@lw, INTERVAL -14640 MINUTE)),
  (12, 29, 1540, 1531, DATE_ADD(@lw, INTERVAL -14640 MINUTE)),
  (26, 29, 1592, 1613, DATE_ADD(@lw, INTERVAL -14640 MINUTE)),
  (35, 29, 1512, 1504, DATE_ADD(@lw, INTERVAL -14640 MINUTE)),
  (29, 29, 1518, 1542, DATE_ADD(@lw, INTERVAL -14640 MINUTE)),
  (9, 29, 1533, 1557, DATE_ADD(@lw, INTERVAL -14640 MINUTE)),
  (37, 30, 1533, 1525, DATE_ADD(@lw, INTERVAL -13050 MINUTE)),
  (35, 30, 1504, 1529, DATE_ADD(@lw, INTERVAL -13050 MINUTE)),
  (24, 30, 1511, 1536, DATE_ADD(@lw, INTERVAL -13050 MINUTE)),
  (3, 30, 1562, 1553, DATE_ADD(@lw, INTERVAL -13050 MINUTE)),
  (5, 30, 1598, 1620, DATE_ADD(@lw, INTERVAL -13050 MINUTE)),
  (12, 30, 1531, 1555, DATE_ADD(@lw, INTERVAL -13050 MINUTE)),
  (39, 30, 1585, 1576, DATE_ADD(@lw, INTERVAL -13050 MINUTE)),
  (15, 30, 1571, 1562, DATE_ADD(@lw, INTERVAL -13050 MINUTE)),
  (20, 30, 1566, 1557, DATE_ADD(@lw, INTERVAL -13050 MINUTE)),
  (21, 30, 1588, 1578, DATE_ADD(@lw, INTERVAL -13050 MINUTE)),
  (34, 30, 1533, 1557, DATE_ADD(@lw, INTERVAL -13050 MINUTE)),
  (18, 30, 1522, 1515, DATE_ADD(@lw, INTERVAL -13050 MINUTE)),
  (36, 30, 1495, 1521, DATE_ADD(@lw, INTERVAL -13050 MINUTE)),
  (14, 30, 1547, 1539, DATE_ADD(@lw, INTERVAL -13050 MINUTE)),
  (4, 30, 1534, 1558, DATE_ADD(@lw, INTERVAL -13050 MINUTE)),
  (13, 30, 1575, 1598, DATE_ADD(@lw, INTERVAL -13050 MINUTE)),
  (2, 30, 1630, 1651, DATE_ADD(@lw, INTERVAL -13050 MINUTE)),
  (41, 30, 1488, 1514, DATE_ADD(@lw, INTERVAL -13050 MINUTE)),
  (22, 30, 1569, 1592, DATE_ADD(@lw, INTERVAL -13050 MINUTE)),
  (23, 30, 1531, 1523, DATE_ADD(@lw, INTERVAL -13050 MINUTE)),
  (11, 30, 1601, 1623, DATE_ADD(@lw, INTERVAL -13050 MINUTE)),
  (39, 15, 1576, 1601, DATE_ADD(@lw, INTERVAL -198 HOUR)),
  (10, 15, 1514, 1540, DATE_ADD(@lw, INTERVAL -198 HOUR)),
  (33, 15, 1635, 1657, DATE_ADD(@lw, INTERVAL -198 HOUR)),
  (17, 15, 1540, 1566, DATE_ADD(@lw, INTERVAL -198 HOUR)),
  (32, 15, 1593, 1617, DATE_ADD(@lw, INTERVAL -198 HOUR)),
  (23, 15, 1523, 1549, DATE_ADD(@lw, INTERVAL -198 HOUR)),
  (36, 15, 1521, 1547, DATE_ADD(@lw, INTERVAL -198 HOUR)),
  (25, 15, 1482, 1509, DATE_ADD(@lw, INTERVAL -198 HOUR)),
  (11, 15, 1623, 1646, DATE_ADD(@lw, INTERVAL -198 HOUR)),
  (21, 15, 1578, 1602, DATE_ADD(@lw, INTERVAL -198 HOUR)),
  (22, 15, 1592, 1616, DATE_ADD(@lw, INTERVAL -198 HOUR)),
  (26, 15, 1613, 1604, DATE_ADD(@lw, INTERVAL -198 HOUR)),
  (38, 15, 1511, 1505, DATE_ADD(@lw, INTERVAL -198 HOUR)),
  (12, 15, 1555, 1548, DATE_ADD(@lw, INTERVAL -198 HOUR)),
  (34, 15, 1557, 1550, DATE_ADD(@lw, INTERVAL -198 HOUR)),
  (40, 15, 1603, 1595, DATE_ADD(@lw, INTERVAL -198 HOUR)),
  (41, 15, 1514, 1508, DATE_ADD(@lw, INTERVAL -198 HOUR)),
  (37, 15, 1525, 1519, DATE_ADD(@lw, INTERVAL -198 HOUR)),
  (6, 15, 1592, 1584, DATE_ADD(@lw, INTERVAL -198 HOUR)),
  (40, 31, 1595, 1588, DATE_ADD(@lw, INTERVAL -11700 MINUTE)),
  (7, 31, 1505, 1501, DATE_ADD(@lw, INTERVAL -11700 MINUTE)),
  (11, 31, 1646, 1637, DATE_ADD(@lw, INTERVAL -11700 MINUTE)),
  (16, 31, 1513, 1540, DATE_ADD(@lw, INTERVAL -11700 MINUTE)),
  (18, 31, 1515, 1510, DATE_ADD(@lw, INTERVAL -11700 MINUTE)),
  (31, 31, 1495, 1491, DATE_ADD(@lw, INTERVAL -11700 MINUTE)),
  (25, 31, 1509, 1504, DATE_ADD(@lw, INTERVAL -11700 MINUTE)),
  (17, 31, 1566, 1592, DATE_ADD(@lw, INTERVAL -11700 MINUTE)),
  (41, 31, 1508, 1503, DATE_ADD(@lw, INTERVAL -11700 MINUTE)),
  (29, 31, 1542, 1569, DATE_ADD(@lw, INTERVAL -11700 MINUTE)),
  (14, 31, 1539, 1534, DATE_ADD(@lw, INTERVAL -11700 MINUTE)),
  (5, 31, 1620, 1612, DATE_ADD(@lw, INTERVAL -11700 MINUTE)),
  (39, 31, 1601, 1594, DATE_ADD(@lw, INTERVAL -11700 MINUTE)),
  (19, 31, 1514, 1509, DATE_ADD(@lw, INTERVAL -11700 MINUTE)),
  (34, 31, 1550, 1544, DATE_ADD(@lw, INTERVAL -11700 MINUTE)),
  (15, 31, 1562, 1556, DATE_ADD(@lw, INTERVAL -11700 MINUTE)),
  (38, 31, 1505, 1533, DATE_ADD(@lw, INTERVAL -11700 MINUTE)),
  (24, 31, 1536, 1563, DATE_ADD(@lw, INTERVAL -11700 MINUTE)),
  (27, 31, 1563, 1557, DATE_ADD(@lw, INTERVAL -11700 MINUTE)),
  (13, 31, 1598, 1623, DATE_ADD(@lw, INTERVAL -11700 MINUTE)),
  (6, 31, 1584, 1577, DATE_ADD(@lw, INTERVAL -11700 MINUTE)),
  (21, 31, 1602, 1627, DATE_ADD(@lw, INTERVAL -11700 MINUTE)),
  (26, 31, 1604, 1629, DATE_ADD(@lw, INTERVAL -11700 MINUTE)),
  (8, 31, 1558, 1584, DATE_ADD(@lw, INTERVAL -11700 MINUTE)),
  (30, 32, 1538, 1534, DATE_ADD(@lw, INTERVAL -10620 MINUTE)),
  (38, 32, 1533, 1561, DATE_ADD(@lw, INTERVAL -10620 MINUTE)),
  (7, 32, 1501, 1497, DATE_ADD(@lw, INTERVAL -10620 MINUTE)),
  (15, 32, 1556, 1551, DATE_ADD(@lw, INTERVAL -10620 MINUTE)),
  (17, 32, 1592, 1618, DATE_ADD(@lw, INTERVAL -10620 MINUTE)),
  (2, 32, 1651, 1644, DATE_ADD(@lw, INTERVAL -10620 MINUTE)),
  (32, 32, 1617, 1611, DATE_ADD(@lw, INTERVAL -10620 MINUTE)),
  (31, 32, 1491, 1520, DATE_ADD(@lw, INTERVAL -10620 MINUTE)),
  (21, 32, 1627, 1620, DATE_ADD(@lw, INTERVAL -10620 MINUTE)),
  (29, 32, 1569, 1596, DATE_ADD(@lw, INTERVAL -10620 MINUTE)),
  (24, 32, 1563, 1558, DATE_ADD(@lw, INTERVAL -10620 MINUTE)),
  (4, 32, 1558, 1585, DATE_ADD(@lw, INTERVAL -10620 MINUTE)),
  (3, 32, 1553, 1548, DATE_ADD(@lw, INTERVAL -10620 MINUTE)),
  (23, 32, 1549, 1577, DATE_ADD(@lw, INTERVAL -10620 MINUTE)),
  (27, 32, 1557, 1584, DATE_ADD(@lw, INTERVAL -10620 MINUTE)),
  (41, 32, 1503, 1531, DATE_ADD(@lw, INTERVAL -10620 MINUTE)),
  (20, 32, 1557, 1584, DATE_ADD(@lw, INTERVAL -10620 MINUTE)),
  (18, 32, 1510, 1506, DATE_ADD(@lw, INTERVAL -10620 MINUTE)),
  (36, 32, 1547, 1543, DATE_ADD(@lw, INTERVAL -10620 MINUTE)),
  (40, 32, 1588, 1615, DATE_ADD(@lw, INTERVAL -10620 MINUTE)),
  (25, 32, 1504, 1500, DATE_ADD(@lw, INTERVAL -10620 MINUTE)),
  (22, 32, 1616, 1642, DATE_ADD(@lw, INTERVAL -10620 MINUTE)),
  (14, 33, 1534, 1562, DATE_ADD(@lw, INTERVAL -8880 MINUTE)),
  (3, 33, 1548, 1543, DATE_ADD(@lw, INTERVAL -8880 MINUTE)),
  (2, 33, 1644, 1669, DATE_ADD(@lw, INTERVAL -8880 MINUTE)),
  (18, 33, 1506, 1534, DATE_ADD(@lw, INTERVAL -8880 MINUTE)),
  (6, 33, 1577, 1604, DATE_ADD(@lw, INTERVAL -8880 MINUTE)),
  (23, 33, 1577, 1572, DATE_ADD(@lw, INTERVAL -8880 MINUTE)),
  (33, 33, 1657, 1681, DATE_ADD(@lw, INTERVAL -8880 MINUTE)),
  (22, 33, 1642, 1667, DATE_ADD(@lw, INTERVAL -8880 MINUTE)),
  (39, 33, 1594, 1620, DATE_ADD(@lw, INTERVAL -8880 MINUTE)),
  (4, 33, 1585, 1580, DATE_ADD(@lw, INTERVAL -8880 MINUTE)),
  (10, 33, 1540, 1536, DATE_ADD(@lw, INTERVAL -8880 MINUTE)),
  (5, 33, 1612, 1606, DATE_ADD(@lw, INTERVAL -8880 MINUTE)),
  (19, 33, 1509, 1505, DATE_ADD(@lw, INTERVAL -8880 MINUTE)),
  (25, 33, 1500, 1528, DATE_ADD(@lw, INTERVAL -8880 MINUTE)),
  (12, 33, 1548, 1543, DATE_ADD(@lw, INTERVAL -8880 MINUTE)),
  (21, 33, 1620, 1614, DATE_ADD(@lw, INTERVAL -8880 MINUTE)),
  (26, 33, 1629, 1622, DATE_ADD(@lw, INTERVAL -8880 MINUTE)),
  (9, 33, 1557, 1584, DATE_ADD(@lw, INTERVAL -8880 MINUTE)),
  (27, 33, 1584, 1579, DATE_ADD(@lw, INTERVAL -8880 MINUTE)),
  (41, 33, 1531, 1559, DATE_ADD(@lw, INTERVAL -8880 MINUTE)),
  (32, 33, 1611, 1605, DATE_ADD(@lw, INTERVAL -8880 MINUTE)),
  (16, 33, 1540, 1536, DATE_ADD(@lw, INTERVAL -8880 MINUTE)),
  (8, 33, 1584, 1611, DATE_ADD(@lw, INTERVAL -8880 MINUTE)),
  (15, 33, 1551, 1546, DATE_ADD(@lw, INTERVAL -8880 MINUTE)),
  (13, 33, 1623, 1616, DATE_ADD(@lw, INTERVAL -8880 MINUTE)),
  (30, 33, 1534, 1530, DATE_ADD(@lw, INTERVAL -8880 MINUTE)),
  (23, 34, 1572, 1557, DATE_ADD(@lw, INTERVAL -7590 MINUTE)),
  (27, 34, 1579, 1564, DATE_ADD(@lw, INTERVAL -7590 MINUTE)),
  (35, 34, 1529, 1548, DATE_ADD(@lw, INTERVAL -7590 MINUTE)),
  (9, 34, 1584, 1600, DATE_ADD(@lw, INTERVAL -7590 MINUTE)),
  (10, 34, 1536, 1523, DATE_ADD(@lw, INTERVAL -7590 MINUTE)),
  (2, 34, 1669, 1682, DATE_ADD(@lw, INTERVAL -7590 MINUTE)),
  (29, 34, 1596, 1580, DATE_ADD(@lw, INTERVAL -7590 MINUTE)),
  (18, 34, 1534, 1553, DATE_ADD(@lw, INTERVAL -7590 MINUTE)),
  (24, 34, 1558, 1576, DATE_ADD(@lw, INTERVAL -7590 MINUTE)),
  (14, 34, 1562, 1547, DATE_ADD(@lw, INTERVAL -7590 MINUTE)),
  (25, 34, 1528, 1515, DATE_ADD(@lw, INTERVAL -7590 MINUTE)),
  (11, 34, 1637, 1651, DATE_ADD(@lw, INTERVAL -7590 MINUTE)),
  (15, 34, 1546, 1564, DATE_ADD(@lw, INTERVAL -7590 MINUTE)),
  (21, 34, 1614, 1629, DATE_ADD(@lw, INTERVAL -7590 MINUTE)),
  (33, 34, 1681, 1693, DATE_ADD(@lw, INTERVAL -7590 MINUTE)),
  (34, 34, 1544, 1562, DATE_ADD(@lw, INTERVAL -7590 MINUTE)),
  (38, 34, 1561, 1579, DATE_ADD(@lw, INTERVAL -7590 MINUTE)),
  (36, 34, 1543, 1529, DATE_ADD(@lw, INTERVAL -7590 MINUTE)),
  (26, 34, 1622, 1637, DATE_ADD(@lw, INTERVAL -7590 MINUTE)),
  (22, 34, 1667, 1648, DATE_ADD(@lw, INTERVAL -7590 MINUTE)),
  (41, 34, 1559, 1577, DATE_ADD(@lw, INTERVAL -7590 MINUTE)),
  (4, 34, 1580, 1597, DATE_ADD(@lw, INTERVAL -7590 MINUTE)),
  (28, 34, 1583, 1600, DATE_ADD(@lw, INTERVAL -7590 MINUTE)),
  (6, 14, 1604, 1597, DATE_ADD(@lw, INTERVAL -126 HOUR)),
  (21, 14, 1629, 1621, DATE_ADD(@lw, INTERVAL -126 HOUR)),
  (19, 14, 1505, 1501, DATE_ADD(@lw, INTERVAL -126 HOUR)),
  (40, 14, 1615, 1607, DATE_ADD(@lw, INTERVAL -126 HOUR)),
  (22, 14, 1648, 1639, DATE_ADD(@lw, INTERVAL -126 HOUR)),
  (16, 14, 1536, 1531, DATE_ADD(@lw, INTERVAL -126 HOUR)),
  (10, 14, 1523, 1518, DATE_ADD(@lw, INTERVAL -126 HOUR)),
  (5, 14, 1606, 1599, DATE_ADD(@lw, INTERVAL -126 HOUR)),
  (3, 14, 1543, 1538, DATE_ADD(@lw, INTERVAL -126 HOUR)),
  (13, 14, 1616, 1608, DATE_ADD(@lw, INTERVAL -126 HOUR)),
  (2, 14, 1682, 1704, DATE_ADD(@lw, INTERVAL -126 HOUR)),
  (7, 14, 1497, 1525, DATE_ADD(@lw, INTERVAL -126 HOUR)),
  (12, 14, 1543, 1570, DATE_ADD(@lw, INTERVAL -126 HOUR)),
  (20, 14, 1584, 1609, DATE_ADD(@lw, INTERVAL -126 HOUR)),
  (23, 14, 1557, 1583, DATE_ADD(@lw, INTERVAL -126 HOUR)),
  (33, 14, 1693, 1715, DATE_ADD(@lw, INTERVAL -126 HOUR)),
  (26, 14, 1637, 1661, DATE_ADD(@lw, INTERVAL -126 HOUR)),
  (41, 14, 1577, 1603, DATE_ADD(@lw, INTERVAL -126 HOUR)),
  (26, 13, 1661, 1682, DATE_ADD(@lw, INTERVAL -102 HOUR)),
  (35, 13, 1548, 1573, DATE_ADD(@lw, INTERVAL -102 HOUR)),
  (10, 13, 1518, 1544, DATE_ADD(@lw, INTERVAL -102 HOUR)),
  (29, 13, 1580, 1604, DATE_ADD(@lw, INTERVAL -102 HOUR)),
  (38, 13, 1579, 1603, DATE_ADD(@lw, INTERVAL -102 HOUR)),
  (33, 13, 1715, 1733, DATE_ADD(@lw, INTERVAL -102 HOUR)),
  (22, 13, 1639, 1661, DATE_ADD(@lw, INTERVAL -102 HOUR)),
  (21, 13, 1621, 1643, DATE_ADD(@lw, INTERVAL -102 HOUR)),
  (12, 13, 1570, 1594, DATE_ADD(@lw, INTERVAL -102 HOUR)),
  (27, 13, 1564, 1588, DATE_ADD(@lw, INTERVAL -102 HOUR)),
  (36, 13, 1529, 1523, DATE_ADD(@lw, INTERVAL -102 HOUR)),
  (13, 13, 1608, 1599, DATE_ADD(@lw, INTERVAL -102 HOUR)),
  (14, 13, 1547, 1540, DATE_ADD(@lw, INTERVAL -102 HOUR)),
  (9, 13, 1600, 1591, DATE_ADD(@lw, INTERVAL -102 HOUR)),
  (16, 13, 1531, 1524, DATE_ADD(@lw, INTERVAL -102 HOUR)),
  (34, 13, 1562, 1554, DATE_ADD(@lw, INTERVAL -102 HOUR)),
  (41, 13, 1603, 1594, DATE_ADD(@lw, INTERVAL -102 HOUR)),
  (4, 13, 1597, 1588, DATE_ADD(@lw, INTERVAL -102 HOUR)),
  (7, 35, 1525, 1518, DATE_ADD(@lw, INTERVAL -6030 MINUTE)),
  (27, 35, 1588, 1579, DATE_ADD(@lw, INTERVAL -6030 MINUTE)),
  (3, 35, 1538, 1531, DATE_ADD(@lw, INTERVAL -6030 MINUTE)),
  (38, 35, 1603, 1625, DATE_ADD(@lw, INTERVAL -6030 MINUTE)),
  (29, 35, 1604, 1626, DATE_ADD(@lw, INTERVAL -6030 MINUTE)),
  (24, 35, 1576, 1599, DATE_ADD(@lw, INTERVAL -6030 MINUTE)),
  (19, 35, 1501, 1527, DATE_ADD(@lw, INTERVAL -6030 MINUTE)),
  (36, 35, 1523, 1548, DATE_ADD(@lw, INTERVAL -6030 MINUTE)),
  (4, 35, 1588, 1579, DATE_ADD(@lw, INTERVAL -6030 MINUTE)),
  (23, 35, 1583, 1574, DATE_ADD(@lw, INTERVAL -6030 MINUTE)),
  (17, 35, 1618, 1608, DATE_ADD(@lw, INTERVAL -6030 MINUTE)),
  (8, 35, 1611, 1633, DATE_ADD(@lw, INTERVAL -6030 MINUTE)),
  (13, 35, 1599, 1590, DATE_ADD(@lw, INTERVAL -6030 MINUTE)),
  (33, 35, 1733, 1750, DATE_ADD(@lw, INTERVAL -6030 MINUTE)),
  (12, 35, 1594, 1585, DATE_ADD(@lw, INTERVAL -6030 MINUTE)),
  (6, 35, 1597, 1620, DATE_ADD(@lw, INTERVAL -6030 MINUTE)),
  (5, 35, 1599, 1622, DATE_ADD(@lw, INTERVAL -6030 MINUTE)),
  (25, 35, 1515, 1508, DATE_ADD(@lw, INTERVAL -6030 MINUTE)),
  (10, 35, 1544, 1569, DATE_ADD(@lw, INTERVAL -6030 MINUTE)),
  (22, 35, 1661, 1649, DATE_ADD(@lw, INTERVAL -6030 MINUTE)),
  (32, 35, 1605, 1595, DATE_ADD(@lw, INTERVAL -6030 MINUTE)),
  (2, 35, 1704, 1722, DATE_ADD(@lw, INTERVAL -6030 MINUTE)),
  (41, 35, 1594, 1585, DATE_ADD(@lw, INTERVAL -6030 MINUTE)),
  (20, 35, 1609, 1599, DATE_ADD(@lw, INTERVAL -6030 MINUTE)),
  (33, 36, 1750, 1761, DATE_ADD(@lw, INTERVAL -5940 MINUTE)),
  (25, 36, 1508, 1530, DATE_ADD(@lw, INTERVAL -5940 MINUTE)),
  (11, 36, 1651, 1666, DATE_ADD(@lw, INTERVAL -5940 MINUTE)),
  (17, 36, 1608, 1625, DATE_ADD(@lw, INTERVAL -5940 MINUTE)),
  (8, 36, 1633, 1617, DATE_ADD(@lw, INTERVAL -5940 MINUTE)),
  (27, 36, 1579, 1597, DATE_ADD(@lw, INTERVAL -5940 MINUTE)),
  (41, 36, 1585, 1603, DATE_ADD(@lw, INTERVAL -5940 MINUTE)),
  (23, 36, 1574, 1561, DATE_ADD(@lw, INTERVAL -5940 MINUTE)),
  (19, 36, 1527, 1516, DATE_ADD(@lw, INTERVAL -5940 MINUTE)),
  (2, 36, 1722, 1734, DATE_ADD(@lw, INTERVAL -5940 MINUTE)),
  (16, 36, 1524, 1513, DATE_ADD(@lw, INTERVAL -5940 MINUTE)),
  (15, 36, 1564, 1583, DATE_ADD(@lw, INTERVAL -5940 MINUTE)),
  (4, 36, 1579, 1597, DATE_ADD(@lw, INTERVAL -5940 MINUTE)),
  (13, 36, 1590, 1576, DATE_ADD(@lw, INTERVAL -5940 MINUTE)),
  (28, 36, 1600, 1618, DATE_ADD(@lw, INTERVAL -5940 MINUTE)),
  (12, 36, 1585, 1603, DATE_ADD(@lw, INTERVAL -5940 MINUTE)),
  (24, 36, 1599, 1617, DATE_ADD(@lw, INTERVAL -5940 MINUTE)),
  (18, 36, 1553, 1573, DATE_ADD(@lw, INTERVAL -5940 MINUTE)),
  (32, 36, 1595, 1581, DATE_ADD(@lw, INTERVAL -5940 MINUTE)),
  (14, 36, 1540, 1560, DATE_ADD(@lw, INTERVAL -5940 MINUTE)),
  (21, 36, 1643, 1659, DATE_ADD(@lw, INTERVAL -5940 MINUTE)),
  (35, 36, 1573, 1560, DATE_ADD(@lw, INTERVAL -5940 MINUTE)),
  (30, 36, 1530, 1519, DATE_ADD(@lw, INTERVAL -5940 MINUTE)),
  (38, 36, 1625, 1609, DATE_ADD(@lw, INTERVAL -5940 MINUTE)),
  (27, 37, 1597, 1589, DATE_ADD(@lw, INTERVAL -4650 MINUTE)),
  (20, 37, 1599, 1623, DATE_ADD(@lw, INTERVAL -4650 MINUTE)),
  (36, 37, 1548, 1541, DATE_ADD(@lw, INTERVAL -4650 MINUTE)),
  (14, 37, 1560, 1585, DATE_ADD(@lw, INTERVAL -4650 MINUTE)),
  (39, 37, 1620, 1643, DATE_ADD(@lw, INTERVAL -4650 MINUTE)),
  (26, 37, 1682, 1702, DATE_ADD(@lw, INTERVAL -4650 MINUTE)),
  (24, 37, 1617, 1608, DATE_ADD(@lw, INTERVAL -4650 MINUTE)),
  (37, 37, 1519, 1513, DATE_ADD(@lw, INTERVAL -4650 MINUTE)),
  (2, 37, 1734, 1720, DATE_ADD(@lw, INTERVAL -4650 MINUTE)),
  (3, 37, 1531, 1525, DATE_ADD(@lw, INTERVAL -4650 MINUTE)),
  (40, 37, 1607, 1630, DATE_ADD(@lw, INTERVAL -4650 MINUTE)),
  (17, 37, 1625, 1616, DATE_ADD(@lw, INTERVAL -4650 MINUTE)),
  (19, 37, 1516, 1542, DATE_ADD(@lw, INTERVAL -4650 MINUTE)),
  (16, 37, 1513, 1507, DATE_ADD(@lw, INTERVAL -4650 MINUTE)),
  (31, 37, 1520, 1514, DATE_ADD(@lw, INTERVAL -4650 MINUTE)),
  (29, 37, 1626, 1649, DATE_ADD(@lw, INTERVAL -4650 MINUTE)),
  (22, 37, 1649, 1671, DATE_ADD(@lw, INTERVAL -4650 MINUTE)),
  (25, 37, 1530, 1524, DATE_ADD(@lw, INTERVAL -4650 MINUTE)),
  (13, 37, 1576, 1600, DATE_ADD(@lw, INTERVAL -4650 MINUTE)),
  (10, 37, 1569, 1594, DATE_ADD(@lw, INTERVAL -4650 MINUTE)),
  (33, 37, 1761, 1778, DATE_ADD(@lw, INTERVAL -4650 MINUTE)),
  (18, 37, 1573, 1566, DATE_ADD(@lw, INTERVAL -4650 MINUTE)),
  (8, 37, 1617, 1608, DATE_ADD(@lw, INTERVAL -4650 MINUTE)),
  (35, 37, 1560, 1585, DATE_ADD(@lw, INTERVAL -4650 MINUTE)),
  (15, 37, 1583, 1607, DATE_ADD(@lw, INTERVAL -4650 MINUTE)),
  (25, 38, 1524, 1551, DATE_ADD(@lw, INTERVAL -3120 MINUTE)),
  (8, 38, 1608, 1633, DATE_ADD(@lw, INTERVAL -3120 MINUTE)),
  (33, 38, 1778, 1797, DATE_ADD(@lw, INTERVAL -3120 MINUTE)),
  (2, 38, 1720, 1741, DATE_ADD(@lw, INTERVAL -3120 MINUTE)),
  (32, 38, 1581, 1575, DATE_ADD(@lw, INTERVAL -3120 MINUTE)),
  (34, 38, 1554, 1549, DATE_ADD(@lw, INTERVAL -3120 MINUTE)),
  (23, 38, 1561, 1587, DATE_ADD(@lw, INTERVAL -3120 MINUTE)),
  (7, 38, 1518, 1514, DATE_ADD(@lw, INTERVAL -3120 MINUTE)),
  (27, 38, 1589, 1583, DATE_ADD(@lw, INTERVAL -3120 MINUTE)),
  (36, 38, 1541, 1536, DATE_ADD(@lw, INTERVAL -3120 MINUTE)),
  (5, 38, 1622, 1647, DATE_ADD(@lw, INTERVAL -3120 MINUTE)),
  (17, 38, 1616, 1641, DATE_ADD(@lw, INTERVAL -3120 MINUTE)),
  (14, 38, 1585, 1579, DATE_ADD(@lw, INTERVAL -3120 MINUTE)),
  (4, 38, 1597, 1590, DATE_ADD(@lw, INTERVAL -3120 MINUTE)),
  (30, 38, 1519, 1514, DATE_ADD(@lw, INTERVAL -3120 MINUTE)),
  (26, 38, 1702, 1724, DATE_ADD(@lw, INTERVAL -3120 MINUTE)),
  (22, 38, 1671, 1662, DATE_ADD(@lw, INTERVAL -3120 MINUTE)),
  (24, 38, 1608, 1633, DATE_ADD(@lw, INTERVAL -3120 MINUTE)),
  (21, 38, 1659, 1650, DATE_ADD(@lw, INTERVAL -3120 MINUTE)),
  (29, 38, 1649, 1641, DATE_ADD(@lw, INTERVAL -3120 MINUTE)),
  (31, 38, 1514, 1542, DATE_ADD(@lw, INTERVAL -3120 MINUTE)),
  (6, 38, 1620, 1645, DATE_ADD(@lw, INTERVAL -3120 MINUTE)),
  (18, 38, 1566, 1560, DATE_ADD(@lw, INTERVAL -3120 MINUTE)),
  (15, 38, 1607, 1632, DATE_ADD(@lw, INTERVAL -3120 MINUTE)),
  (18, 39, 1560, 1579, DATE_ADD(@lw, INTERVAL -3000 MINUTE)),
  (30, 39, 1514, 1535, DATE_ADD(@lw, INTERVAL -3000 MINUTE)),
  (2, 39, 1741, 1752, DATE_ADD(@lw, INTERVAL -3000 MINUTE)),
  (32, 39, 1575, 1593, DATE_ADD(@lw, INTERVAL -3000 MINUTE)),
  (37, 39, 1513, 1502, DATE_ADD(@lw, INTERVAL -3000 MINUTE)),
  (22, 39, 1662, 1676, DATE_ADD(@lw, INTERVAL -3000 MINUTE)),
  (8, 39, 1633, 1649, DATE_ADD(@lw, INTERVAL -3000 MINUTE)),
  (29, 39, 1641, 1624, DATE_ADD(@lw, INTERVAL -3000 MINUTE)),
  (38, 39, 1609, 1626, DATE_ADD(@lw, INTERVAL -3000 MINUTE)),
  (20, 39, 1623, 1639, DATE_ADD(@lw, INTERVAL -3000 MINUTE)),
  (9, 39, 1591, 1577, DATE_ADD(@lw, INTERVAL -3000 MINUTE)),
  (33, 39, 1797, 1806, DATE_ADD(@lw, INTERVAL -3000 MINUTE)),
  (5, 39, 1647, 1662, DATE_ADD(@lw, INTERVAL -3000 MINUTE)),
  (40, 39, 1630, 1646, DATE_ADD(@lw, INTERVAL -3000 MINUTE)),
  (10, 39, 1594, 1611, DATE_ADD(@lw, INTERVAL -3000 MINUTE)),
  (25, 39, 1551, 1570, DATE_ADD(@lw, INTERVAL -3000 MINUTE)),
  (39, 39, 1643, 1658, DATE_ADD(@lw, INTERVAL -3000 MINUTE)),
  (16, 39, 1507, 1496, DATE_ADD(@lw, INTERVAL -3000 MINUTE)),
  (31, 39, 1542, 1530, DATE_ADD(@lw, INTERVAL -3000 MINUTE)),
  (23, 39, 1587, 1573, DATE_ADD(@lw, INTERVAL -3000 MINUTE)),
  (13, 39, 1600, 1585, DATE_ADD(@lw, INTERVAL -3000 MINUTE)),
  (36, 39, 1536, 1556, DATE_ADD(@lw, INTERVAL -3000 MINUTE)),
  (24, 39, 1633, 1649, DATE_ADD(@lw, INTERVAL -3000 MINUTE)),
  (17, 39, 1641, 1624, DATE_ADD(@lw, INTERVAL -3000 MINUTE)),
  (3, 40, 1525, 1515, DATE_ADD(@lw, INTERVAL -1500 MINUTE)),
  (14, 40, 1579, 1599, DATE_ADD(@lw, INTERVAL -1500 MINUTE)),
  (34, 40, 1549, 1538, DATE_ADD(@lw, INTERVAL -1500 MINUTE)),
  (27, 40, 1583, 1602, DATE_ADD(@lw, INTERVAL -1500 MINUTE)),
  (15, 40, 1632, 1649, DATE_ADD(@lw, INTERVAL -1500 MINUTE)),
  (25, 40, 1570, 1590, DATE_ADD(@lw, INTERVAL -1500 MINUTE)),
  (22, 40, 1676, 1659, DATE_ADD(@lw, INTERVAL -1500 MINUTE)),
  (2, 40, 1752, 1764, DATE_ADD(@lw, INTERVAL -1500 MINUTE)),
  (6, 40, 1645, 1662, DATE_ADD(@lw, INTERVAL -1500 MINUTE)),
  (17, 40, 1624, 1642, DATE_ADD(@lw, INTERVAL -1500 MINUTE)),
  (23, 40, 1573, 1561, DATE_ADD(@lw, INTERVAL -1500 MINUTE)),
  (38, 40, 1626, 1644, DATE_ADD(@lw, INTERVAL -1500 MINUTE)),
  (7, 40, 1514, 1504, DATE_ADD(@lw, INTERVAL -1500 MINUTE)),
  (35, 40, 1585, 1604, DATE_ADD(@lw, INTERVAL -1500 MINUTE)),
  (41, 40, 1603, 1590, DATE_ADD(@lw, INTERVAL -1500 MINUTE)),
  (4, 40, 1590, 1577, DATE_ADD(@lw, INTERVAL -1500 MINUTE)),
  (39, 40, 1658, 1674, DATE_ADD(@lw, INTERVAL -1500 MINUTE)),
  (18, 40, 1579, 1567, DATE_ADD(@lw, INTERVAL -1500 MINUTE)),
  (20, 40, 1639, 1656, DATE_ADD(@lw, INTERVAL -1500 MINUTE)),
  (5, 40, 1662, 1678, DATE_ADD(@lw, INTERVAL -1500 MINUTE)),
  (10, 40, 1611, 1629, DATE_ADD(@lw, INTERVAL -1500 MINUTE)),
  (21, 40, 1650, 1666, DATE_ADD(@lw, INTERVAL -1500 MINUTE)),
  (24, 40, 1649, 1666, DATE_ADD(@lw, INTERVAL -1500 MINUTE)),
  (36, 40, 1556, 1577, DATE_ADD(@lw, INTERVAL -1500 MINUTE)),
  (9, 41, 1577, 1569, DATE_ADD(@lw, INTERVAL -180 MINUTE)),
  (33, 41, 1806, 1821, DATE_ADD(@lw, INTERVAL -180 MINUTE)),
  (41, 41, 1590, 1614, DATE_ADD(@lw, INTERVAL -180 MINUTE)),
  (22, 41, 1659, 1680, DATE_ADD(@lw, INTERVAL -180 MINUTE)),
  (34, 41, 1538, 1532, DATE_ADD(@lw, INTERVAL -180 MINUTE)),
  (32, 41, 1593, 1585, DATE_ADD(@lw, INTERVAL -180 MINUTE)),
  (27, 41, 1602, 1594, DATE_ADD(@lw, INTERVAL -180 MINUTE)),
  (36, 41, 1577, 1569, DATE_ADD(@lw, INTERVAL -180 MINUTE)),
  (37, 41, 1502, 1529, DATE_ADD(@lw, INTERVAL -180 MINUTE)),
  (31, 41, 1530, 1524, DATE_ADD(@lw, INTERVAL -180 MINUTE)),
  (4, 41, 1577, 1569, DATE_ADD(@lw, INTERVAL -180 MINUTE)),
  (20, 41, 1656, 1678, DATE_ADD(@lw, INTERVAL -180 MINUTE)),
  (8, 41, 1649, 1639, DATE_ADD(@lw, INTERVAL -180 MINUTE)),
  (16, 41, 1496, 1491, DATE_ADD(@lw, INTERVAL -180 MINUTE)),
  (6, 41, 1662, 1683, DATE_ADD(@lw, INTERVAL -180 MINUTE)),
  (35, 41, 1604, 1596, DATE_ADD(@lw, INTERVAL -180 MINUTE)),
  (23, 41, 1561, 1586, DATE_ADD(@lw, INTERVAL -180 MINUTE)),
  (12, 41, 1603, 1595, DATE_ADD(@lw, INTERVAL -180 MINUTE)),
  (39, 41, 1674, 1695, DATE_ADD(@lw, INTERVAL -180 MINUTE)),
  (40, 41, 1646, 1668, DATE_ADD(@lw, INTERVAL -180 MINUTE)),
  (25, 41, 1590, 1614, DATE_ADD(@lw, INTERVAL -180 MINUTE)),
  (2, 41, 1764, 1781, DATE_ADD(@lw, INTERVAL -180 MINUTE)),
  (17, 41, 1642, 1632, DATE_ADD(@lw, INTERVAL -180 MINUTE)),
  (7, 41, 1504, 1499, DATE_ADD(@lw, INTERVAL -180 MINUTE)),
  (25, 42, 1614, 1608, DATE_ADD(@lw, INTERVAL -90 MINUTE)),
  (41, 42, 1614, 1608, DATE_ADD(@lw, INTERVAL -90 MINUTE)),
  (14, 42, 1599, 1625, DATE_ADD(@lw, INTERVAL -90 MINUTE)),
  (24, 42, 1666, 1658, DATE_ADD(@lw, INTERVAL -90 MINUTE)),
  (15, 42, 1649, 1642, DATE_ADD(@lw, INTERVAL -90 MINUTE)),
  (18, 42, 1567, 1562, DATE_ADD(@lw, INTERVAL -90 MINUTE)),
  (37, 42, 1529, 1557, DATE_ADD(@lw, INTERVAL -90 MINUTE)),
  (33, 42, 1821, 1839, DATE_ADD(@lw, INTERVAL -90 MINUTE)),
  (38, 42, 1644, 1669, DATE_ADD(@lw, INTERVAL -90 MINUTE)),
  (35, 42, 1596, 1590, DATE_ADD(@lw, INTERVAL -90 MINUTE)),
  (36, 42, 1569, 1564, DATE_ADD(@lw, INTERVAL -90 MINUTE)),
  (8, 42, 1639, 1632, DATE_ADD(@lw, INTERVAL -90 MINUTE)),
  (27, 42, 1594, 1588, DATE_ADD(@lw, INTERVAL -90 MINUTE)),
  (23, 42, 1586, 1613, DATE_ADD(@lw, INTERVAL -90 MINUTE)),
  (2, 42, 1781, 1801, DATE_ADD(@lw, INTERVAL -90 MINUTE)),
  (9, 42, 1569, 1596, DATE_ADD(@lw, INTERVAL -90 MINUTE)),
  (7, 42, 1499, 1495, DATE_ADD(@lw, INTERVAL -90 MINUTE)),
  (34, 42, 1532, 1560, DATE_ADD(@lw, INTERVAL -90 MINUTE)),
  (13, 42, 1585, 1612, DATE_ADD(@lw, INTERVAL -90 MINUTE)),
  (31, 42, 1524, 1520, DATE_ADD(@lw, INTERVAL -90 MINUTE)),
  (28, 42, 1618, 1644, DATE_ADD(@lw, INTERVAL -90 MINUTE)),
  (39, 42, 1695, 1686, DATE_ADD(@lw, INTERVAL -90 MINUTE)),
  (11, 42, 1666, 1658, DATE_ADD(@lw, INTERVAL -90 MINUTE)),
  (6, 42, 1683, 1675, DATE_ADD(@lw, INTERVAL -90 MINUTE)),
  (29, 42, 1624, 1649, DATE_ADD(@lw, INTERVAL -90 MINUTE)),
  (21, 42, 1666, 1658, DATE_ADD(@lw, INTERVAL -90 MINUTE)),
  (30, 1, 1535, 1562, DATE_ADD(@lw, INTERVAL 18 HOUR)),
  (7, 1, 1495, 1523, DATE_ADD(@lw, INTERVAL 18 HOUR)),
  (3, 1, 1515, 1542, DATE_ADD(@lw, INTERVAL 18 HOUR)),
  (9, 1, 1596, 1621, DATE_ADD(@lw, INTERVAL 18 HOUR)),
  (16, 1, 1491, 1519, DATE_ADD(@lw, INTERVAL 18 HOUR)),
  (24, 1, 1658, 1681, DATE_ADD(@lw, INTERVAL 18 HOUR)),
  (19, 1, 1542, 1569, DATE_ADD(@lw, INTERVAL 18 HOUR)),
  (23, 1, 1613, 1638, DATE_ADD(@lw, INTERVAL 18 HOUR)),
  (36, 1, 1564, 1590, DATE_ADD(@lw, INTERVAL 18 HOUR)),
  (12, 1, 1595, 1588, DATE_ADD(@lw, INTERVAL 18 HOUR)),
  (14, 1, 1625, 1617, DATE_ADD(@lw, INTERVAL 18 HOUR)),
  (41, 1, 1608, 1601, DATE_ADD(@lw, INTERVAL 18 HOUR)),
  (6, 1, 1675, 1665, DATE_ADD(@lw, INTERVAL 18 HOUR)),
  (10, 1, 1629, 1621, DATE_ADD(@lw, INTERVAL 18 HOUR)),
  (31, 1, 1520, 1515, DATE_ADD(@lw, INTERVAL 18 HOUR)),
  (35, 1, 1590, 1583, DATE_ADD(@lw, INTERVAL 18 HOUR)),
  (2, 1, 1801, 1786, DATE_ADD(@lw, INTERVAL 18 HOUR)),
  (39, 1, 1686, 1676, DATE_ADD(@lw, INTERVAL 18 HOUR)),
  (23, 43, 1638, 1623, DATE_ADD(@lw, INTERVAL 1200 MINUTE)),
  (15, 43, 1642, 1627, DATE_ADD(@lw, INTERVAL 1200 MINUTE)),
  (8, 43, 1632, 1650, DATE_ADD(@lw, INTERVAL 1200 MINUTE)),
  (29, 43, 1649, 1666, DATE_ADD(@lw, INTERVAL 1200 MINUTE)),
  (14, 43, 1617, 1635, DATE_ADD(@lw, INTERVAL 1200 MINUTE)),
  (3, 43, 1542, 1532, DATE_ADD(@lw, INTERVAL 1200 MINUTE)),
  (11, 43, 1658, 1674, DATE_ADD(@lw, INTERVAL 1200 MINUTE)),
  (21, 43, 1658, 1674, DATE_ADD(@lw, INTERVAL 1200 MINUTE)),
  (32, 43, 1585, 1573, DATE_ADD(@lw, INTERVAL 1200 MINUTE)),
  (7, 43, 1523, 1513, DATE_ADD(@lw, INTERVAL 1200 MINUTE)),
  (34, 43, 1560, 1581, DATE_ADD(@lw, INTERVAL 1200 MINUTE)),
  (33, 43, 1839, 1816, DATE_ADD(@lw, INTERVAL 1200 MINUTE)),
  (13, 43, 1612, 1631, DATE_ADD(@lw, INTERVAL 1200 MINUTE)),
  (40, 43, 1668, 1684, DATE_ADD(@lw, INTERVAL 1200 MINUTE)),
  (10, 43, 1621, 1639, DATE_ADD(@lw, INTERVAL 1200 MINUTE)),
  (16, 43, 1519, 1541, DATE_ADD(@lw, INTERVAL 1200 MINUTE)),
  (28, 43, 1644, 1661, DATE_ADD(@lw, INTERVAL 1200 MINUTE)),
  (9, 43, 1621, 1639, DATE_ADD(@lw, INTERVAL 1200 MINUTE)),
  (38, 43, 1669, 1685, DATE_ADD(@lw, INTERVAL 1200 MINUTE)),
  (36, 43, 1590, 1578, DATE_ADD(@lw, INTERVAL 1200 MINUTE)),
  (39, 43, 1676, 1660, DATE_ADD(@lw, INTERVAL 1200 MINUTE)),
  (5, 43, 1678, 1694, DATE_ADD(@lw, INTERVAL 1200 MINUTE)),
  (12, 43, 1588, 1608, DATE_ADD(@lw, INTERVAL 1200 MINUTE)),
  (31, 43, 1515, 1506, DATE_ADD(@lw, INTERVAL 1200 MINUTE)),
  (7, 44, 1513, 1503, DATE_ADD(@lw, INTERVAL 1320 MINUTE)),
  (11, 44, 1674, 1688, DATE_ADD(@lw, INTERVAL 1320 MINUTE)),
  (14, 44, 1635, 1651, DATE_ADD(@lw, INTERVAL 1320 MINUTE)),
  (26, 44, 1724, 1736, DATE_ADD(@lw, INTERVAL 1320 MINUTE)),
  (5, 44, 1694, 1676, DATE_ADD(@lw, INTERVAL 1320 MINUTE)),
  (36, 44, 1578, 1565, DATE_ADD(@lw, INTERVAL 1320 MINUTE)),
  (33, 44, 1816, 1825, DATE_ADD(@lw, INTERVAL 1320 MINUTE)),
  (31, 44, 1506, 1528, DATE_ADD(@lw, INTERVAL 1320 MINUTE)),
  (32, 44, 1573, 1592, DATE_ADD(@lw, INTERVAL 1320 MINUTE)),
  (37, 44, 1557, 1577, DATE_ADD(@lw, INTERVAL 1320 MINUTE)),
  (39, 44, 1660, 1675, DATE_ADD(@lw, INTERVAL 1320 MINUTE)),
  (20, 44, 1678, 1692, DATE_ADD(@lw, INTERVAL 1320 MINUTE)),
  (28, 44, 1661, 1644, DATE_ADD(@lw, INTERVAL 1320 MINUTE)),
  (9, 44, 1639, 1623, DATE_ADD(@lw, INTERVAL 1320 MINUTE)),
  (30, 44, 1562, 1582, DATE_ADD(@lw, INTERVAL 1320 MINUTE)),
  (12, 44, 1608, 1594, DATE_ADD(@lw, INTERVAL 1320 MINUTE)),
  (18, 44, 1562, 1550, DATE_ADD(@lw, INTERVAL 1320 MINUTE)),
  (23, 44, 1623, 1608, DATE_ADD(@lw, INTERVAL 1320 MINUTE)),
  (4, 44, 1569, 1588, DATE_ADD(@lw, INTERVAL 1320 MINUTE)),
  (2, 44, 1786, 1764, DATE_ADD(@lw, INTERVAL 1320 MINUTE)),
  (38, 44, 1685, 1699, DATE_ADD(@lw, INTERVAL 1320 MINUTE)),
  (24, 44, 1681, 1695, DATE_ADD(@lw, INTERVAL 1320 MINUTE)),
  (15, 44, 1627, 1612, DATE_ADD(@lw, INTERVAL 1320 MINUTE)),
  (19, 44, 1569, 1588, DATE_ADD(@lw, INTERVAL 1320 MINUTE)),
  (2, 45, 1764, 1751, DATE_ADD(@lw, INTERVAL 2430 MINUTE)),
  (39, 45, 1675, 1666, DATE_ADD(@lw, INTERVAL 2430 MINUTE)),
  (16, 45, 1541, 1568, DATE_ADD(@lw, INTERVAL 2430 MINUTE)),
  (31, 45, 1528, 1523, DATE_ADD(@lw, INTERVAL 2430 MINUTE)),
  (29, 45, 1666, 1689, DATE_ADD(@lw, INTERVAL 2430 MINUTE)),
  (27, 45, 1588, 1582, DATE_ADD(@lw, INTERVAL 2430 MINUTE)),
  (23, 45, 1608, 1601, DATE_ADD(@lw, INTERVAL 2430 MINUTE)),
  (40, 45, 1684, 1675, DATE_ADD(@lw, INTERVAL 2430 MINUTE)),
  (20, 45, 1692, 1714, DATE_ADD(@lw, INTERVAL 2430 MINUTE)),
  (15, 45, 1612, 1605, DATE_ADD(@lw, INTERVAL 2430 MINUTE)),
  (5, 45, 1676, 1699, DATE_ADD(@lw, INTERVAL 2430 MINUTE)),
  (36, 45, 1565, 1591, DATE_ADD(@lw, INTERVAL 2430 MINUTE)),
  (28, 45, 1644, 1668, DATE_ADD(@lw, INTERVAL 2430 MINUTE)),
  (10, 45, 1639, 1663, DATE_ADD(@lw, INTERVAL 2430 MINUTE)),
  (33, 45, 1825, 1842, DATE_ADD(@lw, INTERVAL 2430 MINUTE)),
  (13, 45, 1631, 1624, DATE_ADD(@lw, INTERVAL 2430 MINUTE)),
  (41, 45, 1601, 1594, DATE_ADD(@lw, INTERVAL 2430 MINUTE)),
  (14, 45, 1651, 1643, DATE_ADD(@lw, INTERVAL 2430 MINUTE)),
  (38, 45, 1699, 1721, DATE_ADD(@lw, INTERVAL 2430 MINUTE)),
  (12, 45, 1594, 1588, DATE_ADD(@lw, INTERVAL 2430 MINUTE)),
  (32, 45, 1592, 1618, DATE_ADD(@lw, INTERVAL 2430 MINUTE)),
  (4, 45, 1588, 1614, DATE_ADD(@lw, INTERVAL 2430 MINUTE)),
  (24, 45, 1695, 1685, DATE_ADD(@lw, INTERVAL 2430 MINUTE)),
  (20, 2, 1714, 1729, DATE_ADD(@lw, INTERVAL 42 HOUR)),
  (17, 2, 1632, 1651, DATE_ADD(@lw, INTERVAL 42 HOUR)),
  (8, 2, 1650, 1668, DATE_ADD(@lw, INTERVAL 42 HOUR)),
  (16, 2, 1568, 1590, DATE_ADD(@lw, INTERVAL 42 HOUR)),
  (22, 2, 1680, 1697, DATE_ADD(@lw, INTERVAL 42 HOUR)),
  (12, 2, 1588, 1609, DATE_ADD(@lw, INTERVAL 42 HOUR)),
  (13, 2, 1624, 1643, DATE_ADD(@lw, INTERVAL 42 HOUR)),
  (30, 2, 1582, 1603, DATE_ADD(@lw, INTERVAL 42 HOUR)),
  (26, 2, 1736, 1750, DATE_ADD(@lw, INTERVAL 42 HOUR)),
  (37, 2, 1577, 1598, DATE_ADD(@lw, INTERVAL 42 HOUR)),
  (33, 2, 1842, 1852, DATE_ADD(@lw, INTERVAL 42 HOUR)),
  (23, 2, 1601, 1621, DATE_ADD(@lw, INTERVAL 42 HOUR)),
  (29, 2, 1689, 1674, DATE_ADD(@lw, INTERVAL 42 HOUR)),
  (6, 2, 1665, 1651, DATE_ADD(@lw, INTERVAL 42 HOUR)),
  (27, 2, 1582, 1571, DATE_ADD(@lw, INTERVAL 42 HOUR)),
  (7, 2, 1503, 1495, DATE_ADD(@lw, INTERVAL 42 HOUR)),
  (31, 2, 1523, 1515, DATE_ADD(@lw, INTERVAL 42 HOUR)),
  (5, 2, 1699, 1683, DATE_ADD(@lw, INTERVAL 42 HOUR)),
  (13, 3, 1643, 1630, DATE_ADD(@lw, INTERVAL 42 HOUR)),
  (5, 3, 1683, 1669, DATE_ADD(@lw, INTERVAL 42 HOUR)),
  (30, 3, 1603, 1592, DATE_ADD(@lw, INTERVAL 42 HOUR)),
  (12, 3, 1609, 1598, DATE_ADD(@lw, INTERVAL 42 HOUR)),
  (4, 3, 1614, 1603, DATE_ADD(@lw, INTERVAL 42 HOUR)),
  (24, 3, 1685, 1671, DATE_ADD(@lw, INTERVAL 42 HOUR)),
  (39, 3, 1666, 1652, DATE_ADD(@lw, INTERVAL 42 HOUR)),
  (25, 3, 1608, 1597, DATE_ADD(@lw, INTERVAL 42 HOUR)),
  (22, 3, 1697, 1682, DATE_ADD(@lw, INTERVAL 42 HOUR)),
  (14, 3, 1643, 1630, DATE_ADD(@lw, INTERVAL 42 HOUR)),
  (26, 3, 1750, 1733, DATE_ADD(@lw, INTERVAL 42 HOUR)),
  (35, 3, 1583, 1605, DATE_ADD(@lw, INTERVAL 42 HOUR)),
  (19, 3, 1588, 1610, DATE_ADD(@lw, INTERVAL 42 HOUR)),
  (41, 3, 1594, 1615, DATE_ADD(@lw, INTERVAL 42 HOUR)),
  (28, 3, 1668, 1686, DATE_ADD(@lw, INTERVAL 42 HOUR)),
  (32, 3, 1618, 1638, DATE_ADD(@lw, INTERVAL 42 HOUR)),
  (20, 3, 1729, 1745, DATE_ADD(@lw, INTERVAL 42 HOUR)),
  (10, 3, 1663, 1682, DATE_ADD(@lw, INTERVAL 42 HOUR)),
  (9, 3, 1623, 1643, DATE_ADD(@lw, INTERVAL 42 HOUR)),
  (37, 3, 1598, 1619, DATE_ADD(@lw, INTERVAL 42 HOUR)),
  (30, 46, 1592, 1584, DATE_ADD(@lw, INTERVAL 2700 MINUTE)),
  (5, 46, 1669, 1691, DATE_ADD(@lw, INTERVAL 2700 MINUTE)),
  (22, 46, 1682, 1703, DATE_ADD(@lw, INTERVAL 2700 MINUTE)),
  (24, 46, 1671, 1692, DATE_ADD(@lw, INTERVAL 2700 MINUTE)),
  (20, 46, 1745, 1763, DATE_ADD(@lw, INTERVAL 2700 MINUTE)),
  (28, 46, 1686, 1707, DATE_ADD(@lw, INTERVAL 2700 MINUTE)),
  (14, 46, 1630, 1653, DATE_ADD(@lw, INTERVAL 2700 MINUTE)),
  (38, 46, 1721, 1740, DATE_ADD(@lw, INTERVAL 2700 MINUTE)),
  (35, 46, 1605, 1597, DATE_ADD(@lw, INTERVAL 2700 MINUTE)),
  (40, 46, 1675, 1664, DATE_ADD(@lw, INTERVAL 2700 MINUTE)),
  (12, 46, 1598, 1590, DATE_ADD(@lw, INTERVAL 2700 MINUTE)),
  (4, 46, 1603, 1627, DATE_ADD(@lw, INTERVAL 2700 MINUTE)),
  (32, 46, 1638, 1629, DATE_ADD(@lw, INTERVAL 2700 MINUTE)),
  (9, 46, 1643, 1666, DATE_ADD(@lw, INTERVAL 2700 MINUTE)),
  (33, 46, 1852, 1833, DATE_ADD(@lw, INTERVAL 2700 MINUTE)),
  (31, 46, 1515, 1510, DATE_ADD(@lw, INTERVAL 2700 MINUTE)),
  (11, 46, 1688, 1677, DATE_ADD(@lw, INTERVAL 2700 MINUTE)),
  (10, 46, 1682, 1703, DATE_ADD(@lw, INTERVAL 2700 MINUTE)),
  (18, 46, 1550, 1544, DATE_ADD(@lw, INTERVAL 2700 MINUTE)),
  (7, 46, 1495, 1522, DATE_ADD(@lw, INTERVAL 2700 MINUTE)),
  (15, 46, 1605, 1597, DATE_ADD(@lw, INTERVAL 2700 MINUTE)),
  (34, 46, 1581, 1574, DATE_ADD(@lw, INTERVAL 2700 MINUTE)),
  (36, 46, 1591, 1583, DATE_ADD(@lw, INTERVAL 2700 MINUTE)),
  (25, 46, 1597, 1621, DATE_ADD(@lw, INTERVAL 2700 MINUTE)),
  (39, 4, 1652, 1672, DATE_ADD(@lw, INTERVAL 66 HOUR)),
  (15, 4, 1597, 1620, DATE_ADD(@lw, INTERVAL 66 HOUR)),
  (14, 4, 1653, 1673, DATE_ADD(@lw, INTERVAL 66 HOUR)),
  (26, 4, 1733, 1750, DATE_ADD(@lw, INTERVAL 66 HOUR)),
  (31, 4, 1510, 1536, DATE_ADD(@lw, INTERVAL 66 HOUR)),
  (36, 4, 1583, 1606, DATE_ADD(@lw, INTERVAL 66 HOUR)),
  (22, 4, 1703, 1721, DATE_ADD(@lw, INTERVAL 66 HOUR)),
  (6, 4, 1651, 1671, DATE_ADD(@lw, INTERVAL 66 HOUR)),
  (40, 4, 1664, 1684, DATE_ADD(@lw, INTERVAL 66 HOUR)),
  (10, 4, 1703, 1721, DATE_ADD(@lw, INTERVAL 66 HOUR)),
  (4, 4, 1627, 1648, DATE_ADD(@lw, INTERVAL 66 HOUR)),
  (32, 4, 1629, 1618, DATE_ADD(@lw, INTERVAL 66 HOUR)),
  (5, 4, 1691, 1678, DATE_ADD(@lw, INTERVAL 66 HOUR)),
  (20, 4, 1763, 1746, DATE_ADD(@lw, INTERVAL 66 HOUR)),
  (33, 4, 1833, 1813, DATE_ADD(@lw, INTERVAL 66 HOUR)),
  (23, 4, 1621, 1611, DATE_ADD(@lw, INTERVAL 66 HOUR)),
  (8, 4, 1668, 1656, DATE_ADD(@lw, INTERVAL 66 HOUR)),
  (34, 4, 1574, 1565, DATE_ADD(@lw, INTERVAL 66 HOUR)),
  (21, 5, 1674, 1696, DATE_ADD(@lw, INTERVAL 66 HOUR)),
  (4, 5, 1648, 1671, DATE_ADD(@lw, INTERVAL 66 HOUR)),
  (38, 5, 1740, 1759, DATE_ADD(@lw, INTERVAL 66 HOUR)),
  (9, 5, 1666, 1688, DATE_ADD(@lw, INTERVAL 66 HOUR)),
  (11, 5, 1677, 1698, DATE_ADD(@lw, INTERVAL 66 HOUR)),
  (2, 5, 1751, 1769, DATE_ADD(@lw, INTERVAL 66 HOUR)),
  (40, 5, 1684, 1705, DATE_ADD(@lw, INTERVAL 66 HOUR)),
  (23, 5, 1611, 1635, DATE_ADD(@lw, INTERVAL 66 HOUR)),
  (28, 5, 1707, 1727, DATE_ADD(@lw, INTERVAL 66 HOUR)),
  (12, 5, 1590, 1615, DATE_ADD(@lw, INTERVAL 66 HOUR)),
  (24, 5, 1692, 1681, DATE_ADD(@lw, INTERVAL 66 HOUR)),
  (36, 5, 1606, 1598, DATE_ADD(@lw, INTERVAL 66 HOUR)),
  (35, 5, 1597, 1589, DATE_ADD(@lw, INTERVAL 66 HOUR)),
  (41, 5, 1615, 1607, DATE_ADD(@lw, INTERVAL 66 HOUR)),
  (3, 5, 1532, 1526, DATE_ADD(@lw, INTERVAL 66 HOUR)),
  (33, 5, 1813, 1796, DATE_ADD(@lw, INTERVAL 66 HOUR)),
  (25, 5, 1621, 1613, DATE_ADD(@lw, INTERVAL 66 HOUR)),
  (16, 5, 1590, 1583, DATE_ADD(@lw, INTERVAL 66 HOUR)),
  (31, 5, 1536, 1530, DATE_ADD(@lw, INTERVAL 66 HOUR)),
  (13, 47, 1630, 1650, DATE_ADD(@lw, INTERVAL 4110 MINUTE)),
  (39, 47, 1672, 1690, DATE_ADD(@lw, INTERVAL 4110 MINUTE)),
  (23, 47, 1635, 1623, DATE_ADD(@lw, INTERVAL 4110 MINUTE)),
  (36, 47, 1598, 1587, DATE_ADD(@lw, INTERVAL 4110 MINUTE)),
  (32, 47, 1618, 1607, DATE_ADD(@lw, INTERVAL 4110 MINUTE)),
  (33, 47, 1796, 1809, DATE_ADD(@lw, INTERVAL 4110 MINUTE)),
  (2, 47, 1769, 1783, DATE_ADD(@lw, INTERVAL 4110 MINUTE)),
  (19, 47, 1610, 1599, DATE_ADD(@lw, INTERVAL 4110 MINUTE)),
  (24, 47, 1681, 1699, DATE_ADD(@lw, INTERVAL 4110 MINUTE)),
  (37, 47, 1619, 1640, DATE_ADD(@lw, INTERVAL 4110 MINUTE)),
  (40, 47, 1705, 1722, DATE_ADD(@lw, INTERVAL 4110 MINUTE)),
  (38, 47, 1759, 1741, DATE_ADD(@lw, INTERVAL 4110 MINUTE)),
  (25, 47, 1613, 1634, DATE_ADD(@lw, INTERVAL 4110 MINUTE)),
  (11, 47, 1698, 1715, DATE_ADD(@lw, INTERVAL 4110 MINUTE)),
  (29, 47, 1674, 1692, DATE_ADD(@lw, INTERVAL 4110 MINUTE)),
  (26, 47, 1750, 1765, DATE_ADD(@lw, INTERVAL 4110 MINUTE)),
  (8, 47, 1656, 1675, DATE_ADD(@lw, INTERVAL 4110 MINUTE)),
  (28, 47, 1727, 1711, DATE_ADD(@lw, INTERVAL 4110 MINUTE)),
  (9, 47, 1688, 1674, DATE_ADD(@lw, INTERVAL 4110 MINUTE)),
  (34, 47, 1565, 1556, DATE_ADD(@lw, INTERVAL 4110 MINUTE)),
  (6, 47, 1671, 1689, DATE_ADD(@lw, INTERVAL 4110 MINUTE)),
  (4, 47, 1671, 1657, DATE_ADD(@lw, INTERVAL 4110 MINUTE)),
  (31, 47, 1530, 1522, DATE_ADD(@lw, INTERVAL 4110 MINUTE)),
  (16, 47, 1583, 1573, DATE_ADD(@lw, INTERVAL 4110 MINUTE)),
  (20, 48, 1746, 1730, DATE_ADD(@lw, INTERVAL 4200 MINUTE)),
  (15, 48, 1620, 1610, DATE_ADD(@lw, INTERVAL 4200 MINUTE)),
  (8, 48, 1675, 1695, DATE_ADD(@lw, INTERVAL 4200 MINUTE)),
  (30, 48, 1584, 1607, DATE_ADD(@lw, INTERVAL 4200 MINUTE)),
  (26, 48, 1765, 1748, DATE_ADD(@lw, INTERVAL 4200 MINUTE)),
  (38, 48, 1741, 1758, DATE_ADD(@lw, INTERVAL 4200 MINUTE)),
  (27, 48, 1571, 1563, DATE_ADD(@lw, INTERVAL 4200 MINUTE)),
  (13, 48, 1650, 1671, DATE_ADD(@lw, INTERVAL 4200 MINUTE)),
  (35, 48, 1589, 1580, DATE_ADD(@lw, INTERVAL 4200 MINUTE)),
  (31, 48, 1522, 1515, DATE_ADD(@lw, INTERVAL 4200 MINUTE)),
  (29, 48, 1692, 1679, DATE_ADD(@lw, INTERVAL 4200 MINUTE)),
  (22, 48, 1721, 1706, DATE_ADD(@lw, INTERVAL 4200 MINUTE)),
  (25, 48, 1634, 1655, DATE_ADD(@lw, INTERVAL 4200 MINUTE)),
  (36, 48, 1587, 1610, DATE_ADD(@lw, INTERVAL 4200 MINUTE)),
  (5, 48, 1678, 1697, DATE_ADD(@lw, INTERVAL 4200 MINUTE)),
  (39, 48, 1690, 1709, DATE_ADD(@lw, INTERVAL 4200 MINUTE)),
  (2, 48, 1783, 1766, DATE_ADD(@lw, INTERVAL 4200 MINUTE)),
  (7, 48, 1522, 1515, DATE_ADD(@lw, INTERVAL 4200 MINUTE)),
  (17, 48, 1651, 1640, DATE_ADD(@lw, INTERVAL 4200 MINUTE)),
  (37, 48, 1640, 1661, DATE_ADD(@lw, INTERVAL 4200 MINUTE)),
  (6, 48, 1689, 1708, DATE_ADD(@lw, INTERVAL 4200 MINUTE)),
  (24, 48, 1699, 1717, DATE_ADD(@lw, INTERVAL 4200 MINUTE)),
  (28, 48, 1711, 1729, DATE_ADD(@lw, INTERVAL 4200 MINUTE)),
  (33, 48, 1809, 1822, DATE_ADD(@lw, INTERVAL 4200 MINUTE)),
  (11, 6, 1715, 1703, DATE_ADD(@lw, INTERVAL 90 HOUR)),
  (28, 6, 1729, 1716, DATE_ADD(@lw, INTERVAL 90 HOUR)),
  (7, 6, 1515, 1510, DATE_ADD(@lw, INTERVAL 90 HOUR)),
  (13, 6, 1671, 1661, DATE_ADD(@lw, INTERVAL 90 HOUR)),
  (8, 6, 1695, 1684, DATE_ADD(@lw, INTERVAL 90 HOUR)),
  (31, 6, 1515, 1510, DATE_ADD(@lw, INTERVAL 90 HOUR)),
  (35, 6, 1580, 1605, DATE_ADD(@lw, INTERVAL 90 HOUR)),
  (12, 6, 1615, 1639, DATE_ADD(@lw, INTERVAL 90 HOUR)),
  (29, 6, 1679, 1700, DATE_ADD(@lw, INTERVAL 90 HOUR)),
  (27, 6, 1563, 1588, DATE_ADD(@lw, INTERVAL 90 HOUR)),
  (21, 6, 1696, 1717, DATE_ADD(@lw, INTERVAL 90 HOUR)),
  (4, 6, 1657, 1679, DATE_ADD(@lw, INTERVAL 90 HOUR)),
  (25, 6, 1655, 1677, DATE_ADD(@lw, INTERVAL 90 HOUR)),
  (17, 6, 1640, 1663, DATE_ADD(@lw, INTERVAL 90 HOUR)),
  (39, 6, 1709, 1729, DATE_ADD(@lw, INTERVAL 90 HOUR)),
  (20, 6, 1730, 1749, DATE_ADD(@lw, INTERVAL 90 HOUR)),
  (22, 6, 1706, 1694, DATE_ADD(@lw, INTERVAL 90 HOUR)),
  (14, 6, 1673, 1663, DATE_ADD(@lw, INTERVAL 90 HOUR)),
  (18, 6, 1544, 1538, DATE_ADD(@lw, INTERVAL 90 HOUR)),
  (27, 7, 1588, 1582, DATE_ADD(@lw, INTERVAL 90 HOUR)),
  (34, 7, 1556, 1551, DATE_ADD(@lw, INTERVAL 90 HOUR)),
  (16, 7, 1573, 1568, DATE_ADD(@lw, INTERVAL 90 HOUR)),
  (33, 7, 1822, 1808, DATE_ADD(@lw, INTERVAL 90 HOUR)),
  (3, 7, 1526, 1522, DATE_ADD(@lw, INTERVAL 90 HOUR)),
  (29, 7, 1700, 1691, DATE_ADD(@lw, INTERVAL 90 HOUR)),
  (25, 7, 1677, 1669, DATE_ADD(@lw, INTERVAL 90 HOUR)),
  (22, 7, 1694, 1685, DATE_ADD(@lw, INTERVAL 90 HOUR)),
  (8, 7, 1684, 1675, DATE_ADD(@lw, INTERVAL 90 HOUR)),
  (24, 7, 1717, 1739, DATE_ADD(@lw, INTERVAL 90 HOUR)),
  (41, 7, 1607, 1633, DATE_ADD(@lw, INTERVAL 90 HOUR)),
  (23, 7, 1623, 1648, DATE_ADD(@lw, INTERVAL 90 HOUR)),
  (30, 7, 1607, 1633, DATE_ADD(@lw, INTERVAL 90 HOUR)),
  (12, 7, 1639, 1664, DATE_ADD(@lw, INTERVAL 90 HOUR)),
  (11, 7, 1703, 1726, DATE_ADD(@lw, INTERVAL 90 HOUR)),
  (31, 7, 1510, 1538, DATE_ADD(@lw, INTERVAL 90 HOUR)),
  (4, 7, 1679, 1702, DATE_ADD(@lw, INTERVAL 90 HOUR)),
  (37, 7, 1661, 1685, DATE_ADD(@lw, INTERVAL 90 HOUR)),
  (5, 7, 1697, 1720, DATE_ADD(@lw, INTERVAL 90 HOUR)),
  (27, 49, 1582, 1573, DATE_ADD(@lw, INTERVAL 5400 MINUTE)),
  (15, 49, 1610, 1632, DATE_ADD(@lw, INTERVAL 5400 MINUTE)),
  (25, 49, 1669, 1688, DATE_ADD(@lw, INTERVAL 5400 MINUTE)),
  (18, 49, 1538, 1563, DATE_ADD(@lw, INTERVAL 5400 MINUTE)),
  (32, 49, 1607, 1597, DATE_ADD(@lw, INTERVAL 5400 MINUTE)),
  (21, 49, 1717, 1702, DATE_ADD(@lw, INTERVAL 5400 MINUTE)),
  (40, 49, 1722, 1707, DATE_ADD(@lw, INTERVAL 5400 MINUTE)),
  (33, 49, 1808, 1789, DATE_ADD(@lw, INTERVAL 5400 MINUTE)),
  (36, 49, 1610, 1632, DATE_ADD(@lw, INTERVAL 5400 MINUTE)),
  (41, 49, 1633, 1622, DATE_ADD(@lw, INTERVAL 5400 MINUTE)),
  (24, 49, 1739, 1723, DATE_ADD(@lw, INTERVAL 5400 MINUTE)),
  (3, 49, 1522, 1547, DATE_ADD(@lw, INTERVAL 5400 MINUTE)),
  (20, 49, 1749, 1733, DATE_ADD(@lw, INTERVAL 5400 MINUTE)),
  (6, 49, 1708, 1726, DATE_ADD(@lw, INTERVAL 5400 MINUTE)),
  (13, 49, 1661, 1681, DATE_ADD(@lw, INTERVAL 5400 MINUTE)),
  (19, 49, 1599, 1589, DATE_ADD(@lw, INTERVAL 5400 MINUTE)),
  (37, 49, 1685, 1704, DATE_ADD(@lw, INTERVAL 5400 MINUTE)),
  (26, 49, 1748, 1764, DATE_ADD(@lw, INTERVAL 5400 MINUTE)),
  (22, 49, 1685, 1704, DATE_ADD(@lw, INTERVAL 5400 MINUTE)),
  (39, 49, 1729, 1714, DATE_ADD(@lw, INTERVAL 5400 MINUTE)),
  (9, 49, 1674, 1661, DATE_ADD(@lw, INTERVAL 5400 MINUTE)),
  (2, 49, 1766, 1749, DATE_ADD(@lw, INTERVAL 5400 MINUTE)),
  (23, 49, 1648, 1668, DATE_ADD(@lw, INTERVAL 5400 MINUTE)),
  (11, 49, 1726, 1711, DATE_ADD(@lw, INTERVAL 5400 MINUTE)),
  (37, 50, 1704, 1720, DATE_ADD(@lw, INTERVAL 5520 MINUTE)),
  (29, 50, 1691, 1707, DATE_ADD(@lw, INTERVAL 5520 MINUTE)),
  (6, 50, 1726, 1741, DATE_ADD(@lw, INTERVAL 5520 MINUTE)),
  (25, 50, 1688, 1705, DATE_ADD(@lw, INTERVAL 5520 MINUTE)),
  (34, 50, 1551, 1573, DATE_ADD(@lw, INTERVAL 5520 MINUTE)),
  (2, 50, 1749, 1763, DATE_ADD(@lw, INTERVAL 5520 MINUTE)),
  (38, 50, 1758, 1771, DATE_ADD(@lw, INTERVAL 5520 MINUTE)),
  (33, 50, 1789, 1801, DATE_ADD(@lw, INTERVAL 5520 MINUTE)),
  (30, 50, 1633, 1652, DATE_ADD(@lw, INTERVAL 5520 MINUTE)),
  (31, 50, 1538, 1529, DATE_ADD(@lw, INTERVAL 5520 MINUTE)),
  (24, 50, 1723, 1738, DATE_ADD(@lw, INTERVAL 5520 MINUTE)),
  (20, 50, 1733, 1747, DATE_ADD(@lw, INTERVAL 5520 MINUTE)),
  (14, 50, 1663, 1649, DATE_ADD(@lw, INTERVAL 5520 MINUTE)),
  (40, 50, 1707, 1723, DATE_ADD(@lw, INTERVAL 5520 MINUTE)),
  (8, 50, 1675, 1660, DATE_ADD(@lw, INTERVAL 5520 MINUTE)),
  (22, 50, 1704, 1720, DATE_ADD(@lw, INTERVAL 5520 MINUTE)),
  (9, 50, 1661, 1647, DATE_ADD(@lw, INTERVAL 5520 MINUTE)),
  (41, 50, 1622, 1610, DATE_ADD(@lw, INTERVAL 5520 MINUTE)),
  (13, 50, 1681, 1666, DATE_ADD(@lw, INTERVAL 5520 MINUTE)),
  (36, 50, 1632, 1619, DATE_ADD(@lw, INTERVAL 5520 MINUTE)),
  (11, 50, 1711, 1726, DATE_ADD(@lw, INTERVAL 5520 MINUTE)),
  (5, 50, 1720, 1735, DATE_ADD(@lw, INTERVAL 5520 MINUTE)),
  (15, 50, 1632, 1619, DATE_ADD(@lw, INTERVAL 5520 MINUTE)),
  (26, 50, 1764, 1777, DATE_ADD(@lw, INTERVAL 5520 MINUTE)),
  (34, 51, 1573, 1595, DATE_ADD(@lw, INTERVAL 6540 MINUTE)),
  (39, 51, 1714, 1730, DATE_ADD(@lw, INTERVAL 6540 MINUTE)),
  (32, 51, 1597, 1618, DATE_ADD(@lw, INTERVAL 6540 MINUTE)),
  (2, 51, 1763, 1777, DATE_ADD(@lw, INTERVAL 6540 MINUTE)),
  (14, 51, 1649, 1668, DATE_ADD(@lw, INTERVAL 6540 MINUTE)),
  (37, 51, 1720, 1704, DATE_ADD(@lw, INTERVAL 6540 MINUTE)),
  (25, 51, 1705, 1689, DATE_ADD(@lw, INTERVAL 6540 MINUTE)),
  (11, 51, 1726, 1741, DATE_ADD(@lw, INTERVAL 6540 MINUTE)),
  (17, 51, 1663, 1681, DATE_ADD(@lw, INTERVAL 6540 MINUTE)),
  (38, 51, 1771, 1752, DATE_ADD(@lw, INTERVAL 6540 MINUTE)),
  (22, 51, 1720, 1736, DATE_ADD(@lw, INTERVAL 6540 MINUTE)),
  (13, 51, 1666, 1652, DATE_ADD(@lw, INTERVAL 6540 MINUTE)),
  (7, 51, 1510, 1534, DATE_ADD(@lw, INTERVAL 6540 MINUTE)),
  (40, 51, 1723, 1738, DATE_ADD(@lw, INTERVAL 6540 MINUTE)),
  (16, 51, 1568, 1558, DATE_ADD(@lw, INTERVAL 6540 MINUTE)),
  (27, 51, 1573, 1563, DATE_ADD(@lw, INTERVAL 6540 MINUTE)),
  (12, 51, 1664, 1682, DATE_ADD(@lw, INTERVAL 6540 MINUTE)),
  (8, 51, 1660, 1678, DATE_ADD(@lw, INTERVAL 6540 MINUTE)),
  (5, 51, 1735, 1750, DATE_ADD(@lw, INTERVAL 6540 MINUTE)),
  (35, 51, 1605, 1626, DATE_ADD(@lw, INTERVAL 6540 MINUTE)),
  (18, 51, 1563, 1553, DATE_ADD(@lw, INTERVAL 6540 MINUTE)),
  (4, 51, 1702, 1686, DATE_ADD(@lw, INTERVAL 6540 MINUTE)),
  (23, 51, 1668, 1654, DATE_ADD(@lw, INTERVAL 6540 MINUTE)),
  (9, 51, 1647, 1634, DATE_ADD(@lw, INTERVAL 6540 MINUTE)),
  (17, 8, 1681, 1673, DATE_ADD(@lw, INTERVAL 114 HOUR)),
  (19, 8, 1589, 1584, DATE_ADD(@lw, INTERVAL 114 HOUR)),
  (30, 8, 1652, 1645, DATE_ADD(@lw, INTERVAL 114 HOUR)),
  (39, 8, 1730, 1720, DATE_ADD(@lw, INTERVAL 114 HOUR)),
  (31, 8, 1529, 1525, DATE_ADD(@lw, INTERVAL 114 HOUR)),
  (13, 8, 1652, 1645, DATE_ADD(@lw, INTERVAL 114 HOUR)),
  (2, 8, 1777, 1765, DATE_ADD(@lw, INTERVAL 114 HOUR)),
  (34, 8, 1595, 1589, DATE_ADD(@lw, INTERVAL 114 HOUR)),
  (36, 8, 1619, 1613, DATE_ADD(@lw, INTERVAL 114 HOUR)),
  (4, 8, 1686, 1678, DATE_ADD(@lw, INTERVAL 114 HOUR)),
  (40, 8, 1738, 1728, DATE_ADD(@lw, INTERVAL 114 HOUR)),
  (33, 8, 1801, 1820, DATE_ADD(@lw, INTERVAL 114 HOUR)),
  (23, 8, 1654, 1679, DATE_ADD(@lw, INTERVAL 114 HOUR)),
  (15, 8, 1619, 1645, DATE_ADD(@lw, INTERVAL 114 HOUR)),
  (7, 8, 1534, 1562, DATE_ADD(@lw, INTERVAL 114 HOUR)),
  (10, 8, 1721, 1743, DATE_ADD(@lw, INTERVAL 114 HOUR)),
  (37, 8, 1704, 1727, DATE_ADD(@lw, INTERVAL 114 HOUR)),
  (9, 8, 1634, 1659, DATE_ADD(@lw, INTERVAL 114 HOUR)),
  (3, 8, 1547, 1575, DATE_ADD(@lw, INTERVAL 114 HOUR)),
  (8, 8, 1678, 1702, DATE_ADD(@lw, INTERVAL 114 HOUR)),
  (25, 9, 1689, 1701, DATE_ADD(@lw, INTERVAL 114 HOUR)),
  (36, 9, 1613, 1628, DATE_ADD(@lw, INTERVAL 114 HOUR)),
  (4, 9, 1678, 1690, DATE_ADD(@lw, INTERVAL 114 HOUR)),
  (6, 9, 1741, 1751, DATE_ADD(@lw, INTERVAL 114 HOUR)),
  (37, 9, 1727, 1737, DATE_ADD(@lw, INTERVAL 114 HOUR)),
  (22, 9, 1736, 1746, DATE_ADD(@lw, INTERVAL 114 HOUR)),
  (41, 9, 1610, 1625, DATE_ADD(@lw, INTERVAL 114 HOUR)),
  (8, 9, 1702, 1713, DATE_ADD(@lw, INTERVAL 114 HOUR)),
  (7, 9, 1562, 1579, DATE_ADD(@lw, INTERVAL 114 HOUR)),
  (3, 9, 1575, 1592, DATE_ADD(@lw, INTERVAL 114 HOUR)),
  (35, 9, 1626, 1641, DATE_ADD(@lw, INTERVAL 114 HOUR)),
  (27, 9, 1563, 1580, DATE_ADD(@lw, INTERVAL 114 HOUR)),
  (19, 9, 1584, 1600, DATE_ADD(@lw, INTERVAL 114 HOUR)),
  (29, 9, 1707, 1718, DATE_ADD(@lw, INTERVAL 114 HOUR)),
  (39, 9, 1720, 1730, DATE_ADD(@lw, INTERVAL 114 HOUR)),
  (31, 9, 1525, 1512, DATE_ADD(@lw, INTERVAL 114 HOUR)),
  (30, 9, 1645, 1627, DATE_ADD(@lw, INTERVAL 114 HOUR)),
  (14, 9, 1668, 1649, DATE_ADD(@lw, INTERVAL 114 HOUR)),
  (31, 52, 1512, 1508, DATE_ADD(@lw, INTERVAL 6900 MINUTE)),
  (13, 52, 1645, 1637, DATE_ADD(@lw, INTERVAL 6900 MINUTE)),
  (29, 52, 1718, 1708, DATE_ADD(@lw, INTERVAL 6900 MINUTE)),
  (8, 52, 1713, 1735, DATE_ADD(@lw, INTERVAL 6900 MINUTE)),
  (21, 52, 1702, 1692, DATE_ADD(@lw, INTERVAL 6900 MINUTE)),
  (28, 52, 1716, 1738, DATE_ADD(@lw, INTERVAL 6900 MINUTE)),
  (17, 52, 1673, 1696, DATE_ADD(@lw, INTERVAL 6900 MINUTE)),
  (30, 52, 1627, 1652, DATE_ADD(@lw, INTERVAL 6900 MINUTE)),
  (25, 52, 1701, 1691, DATE_ADD(@lw, INTERVAL 6900 MINUTE)),
  (18, 52, 1553, 1548, DATE_ADD(@lw, INTERVAL 6900 MINUTE)),
  (34, 52, 1589, 1583, DATE_ADD(@lw, INTERVAL 6900 MINUTE)),
  (22, 52, 1746, 1734, DATE_ADD(@lw, INTERVAL 6900 MINUTE)),
  (7, 52, 1579, 1573, DATE_ADD(@lw, INTERVAL 6900 MINUTE)),
  (6, 52, 1751, 1771, DATE_ADD(@lw, INTERVAL 6900 MINUTE)),
  (10, 52, 1743, 1731, DATE_ADD(@lw, INTERVAL 6900 MINUTE)),
  (5, 52, 1750, 1770, DATE_ADD(@lw, INTERVAL 6900 MINUTE)),
  (39, 52, 1730, 1751, DATE_ADD(@lw, INTERVAL 6900 MINUTE)),
  (15, 52, 1645, 1637, DATE_ADD(@lw, INTERVAL 6900 MINUTE)),
  (16, 52, 1558, 1553, DATE_ADD(@lw, INTERVAL 6900 MINUTE)),
  (19, 52, 1600, 1626, DATE_ADD(@lw, INTERVAL 6900 MINUTE)),
  (14, 52, 1649, 1641, DATE_ADD(@lw, INTERVAL 6900 MINUTE)),
  (36, 52, 1628, 1621, DATE_ADD(@lw, INTERVAL 6900 MINUTE)),
  (9, 52, 1659, 1683, DATE_ADD(@lw, INTERVAL 6900 MINUTE)),
  (28, 53, 1738, 1727, DATE_ADD(@lw, INTERVAL 7050 MINUTE)),
  (25, 53, 1691, 1714, DATE_ADD(@lw, INTERVAL 7050 MINUTE)),
  (31, 53, 1508, 1504, DATE_ADD(@lw, INTERVAL 7050 MINUTE)),
  (19, 53, 1626, 1619, DATE_ADD(@lw, INTERVAL 7050 MINUTE)),
  (30, 53, 1652, 1676, DATE_ADD(@lw, INTERVAL 7050 MINUTE)),
  (7, 53, 1573, 1599, DATE_ADD(@lw, INTERVAL 7050 MINUTE)),
  (2, 53, 1765, 1753, DATE_ADD(@lw, INTERVAL 7050 MINUTE)),
  (17, 53, 1696, 1718, DATE_ADD(@lw, INTERVAL 7050 MINUTE)),
  (38, 53, 1752, 1772, DATE_ADD(@lw, INTERVAL 7050 MINUTE)),
  (3, 53, 1592, 1586, DATE_ADD(@lw, INTERVAL 7050 MINUTE)),
  (37, 53, 1737, 1726, DATE_ADD(@lw, INTERVAL 7050 MINUTE)),
  (10, 53, 1731, 1752, DATE_ADD(@lw, INTERVAL 7050 MINUTE)),
  (29, 53, 1708, 1698, DATE_ADD(@lw, INTERVAL 7050 MINUTE)),
  (15, 53, 1637, 1662, DATE_ADD(@lw, INTERVAL 7050 MINUTE)),
  (14, 53, 1641, 1633, DATE_ADD(@lw, INTERVAL 7050 MINUTE)),
  (21, 53, 1692, 1683, DATE_ADD(@lw, INTERVAL 7050 MINUTE)),
  (40, 53, 1728, 1717, DATE_ADD(@lw, INTERVAL 7050 MINUTE)),
  (41, 53, 1625, 1618, DATE_ADD(@lw, INTERVAL 7050 MINUTE)),
  (27, 53, 1580, 1606, DATE_ADD(@lw, INTERVAL 7050 MINUTE)),
  (23, 53, 1679, 1702, DATE_ADD(@lw, INTERVAL 7050 MINUTE)),
  (24, 53, 1738, 1759, DATE_ADD(@lw, INTERVAL 7050 MINUTE)),
  (26, 53, 1777, 1764, DATE_ADD(@lw, INTERVAL 7050 MINUTE)),
  (18, 53, 1548, 1543, DATE_ADD(@lw, INTERVAL 7050 MINUTE)),
  (16, 53, 1553, 1548, DATE_ADD(@lw, INTERVAL 7050 MINUTE)),
  (37, 54, 1726, 1712, DATE_ADD(@lw, INTERVAL 8100 MINUTE)),
  (4, 54, 1690, 1677, DATE_ADD(@lw, INTERVAL 8100 MINUTE)),
  (24, 54, 1759, 1775, DATE_ADD(@lw, INTERVAL 8100 MINUTE)),
  (22, 54, 1734, 1751, DATE_ADD(@lw, INTERVAL 8100 MINUTE)),
  (27, 54, 1606, 1597, DATE_ADD(@lw, INTERVAL 8100 MINUTE)),
  (10, 54, 1752, 1769, DATE_ADD(@lw, INTERVAL 8100 MINUTE)),
  (29, 54, 1698, 1717, DATE_ADD(@lw, INTERVAL 8100 MINUTE)),
  (13, 54, 1637, 1627, DATE_ADD(@lw, INTERVAL 8100 MINUTE)),
  (36, 54, 1621, 1611, DATE_ADD(@lw, INTERVAL 8100 MINUTE)),
  (38, 54, 1772, 1756, DATE_ADD(@lw, INTERVAL 8100 MINUTE)),
  (12, 54, 1682, 1702, DATE_ADD(@lw, INTERVAL 8100 MINUTE)),
  (32, 54, 1618, 1608, DATE_ADD(@lw, INTERVAL 8100 MINUTE)),
  (21, 54, 1683, 1703, DATE_ADD(@lw, INTERVAL 8100 MINUTE)),
  (23, 54, 1702, 1689, DATE_ADD(@lw, INTERVAL 8100 MINUTE)),
  (26, 54, 1764, 1780, DATE_ADD(@lw, INTERVAL 8100 MINUTE)),
  (2, 54, 1753, 1770, DATE_ADD(@lw, INTERVAL 8100 MINUTE)),
  (9, 54, 1683, 1671, DATE_ADD(@lw, INTERVAL 8100 MINUTE)),
  (40, 54, 1717, 1703, DATE_ADD(@lw, INTERVAL 8100 MINUTE)),
  (31, 54, 1504, 1498, DATE_ADD(@lw, INTERVAL 8100 MINUTE)),
  (41, 54, 1618, 1640, DATE_ADD(@lw, INTERVAL 8100 MINUTE)),
  (35, 54, 1641, 1663, DATE_ADD(@lw, INTERVAL 8100 MINUTE)),
  (33, 54, 1820, 1834, DATE_ADD(@lw, INTERVAL 8100 MINUTE)),
  (8, 54, 1735, 1752, DATE_ADD(@lw, INTERVAL 8100 MINUTE)),
  (6, 54, 1771, 1755, DATE_ADD(@lw, INTERVAL 8100 MINUTE)),
  (37, 10, 1712, 1730, DATE_ADD(@lw, INTERVAL 138 HOUR)),
  (21, 10, 1703, 1721, DATE_ADD(@lw, INTERVAL 138 HOUR)),
  (29, 10, 1717, 1734, DATE_ADD(@lw, INTERVAL 138 HOUR)),
  (22, 10, 1751, 1767, DATE_ADD(@lw, INTERVAL 138 HOUR)),
  (28, 10, 1727, 1744, DATE_ADD(@lw, INTERVAL 138 HOUR)),
  (5, 10, 1770, 1785, DATE_ADD(@lw, INTERVAL 138 HOUR)),
  (11, 10, 1741, 1757, DATE_ADD(@lw, INTERVAL 138 HOUR)),
  (10, 10, 1769, 1784, DATE_ADD(@lw, INTERVAL 138 HOUR)),
  (16, 10, 1548, 1572, DATE_ADD(@lw, INTERVAL 138 HOUR)),
  (31, 10, 1498, 1492, DATE_ADD(@lw, INTERVAL 138 HOUR)),
  (9, 10, 1671, 1658, DATE_ADD(@lw, INTERVAL 138 HOUR)),
  (8, 10, 1752, 1736, DATE_ADD(@lw, INTERVAL 138 HOUR)),
  (18, 10, 1543, 1535, DATE_ADD(@lw, INTERVAL 138 HOUR)),
  (27, 10, 1597, 1587, DATE_ADD(@lw, INTERVAL 138 HOUR)),
  (7, 10, 1599, 1589, DATE_ADD(@lw, INTERVAL 138 HOUR)),
  (34, 10, 1583, 1574, DATE_ADD(@lw, INTERVAL 138 HOUR)),
  (26, 10, 1780, 1762, DATE_ADD(@lw, INTERVAL 138 HOUR)),
  (30, 10, 1676, 1663, DATE_ADD(@lw, INTERVAL 138 HOUR)),
  (17, 10, 1718, 1703, DATE_ADD(@lw, INTERVAL 138 HOUR)),
  (35, 10, 1663, 1651, DATE_ADD(@lw, INTERVAL 138 HOUR)),
  (18, 11, 1535, 1528, DATE_ADD(@lw, INTERVAL 138 HOUR)),
  (14, 11, 1633, 1622, DATE_ADD(@lw, INTERVAL 138 HOUR)),
  (9, 11, 1658, 1646, DATE_ADD(@lw, INTERVAL 138 HOUR)),
  (17, 11, 1703, 1689, DATE_ADD(@lw, INTERVAL 138 HOUR)),
  (26, 11, 1762, 1745, DATE_ADD(@lw, INTERVAL 138 HOUR)),
  (5, 11, 1785, 1799, DATE_ADD(@lw, INTERVAL 138 HOUR)),
  (6, 11, 1755, 1771, DATE_ADD(@lw, INTERVAL 138 HOUR)),
  (33, 11, 1834, 1846, DATE_ADD(@lw, INTERVAL 138 HOUR)),
  (10, 11, 1784, 1798, DATE_ADD(@lw, INTERVAL 138 HOUR)),
  (4, 11, 1677, 1696, DATE_ADD(@lw, INTERVAL 138 HOUR)),
  (2, 11, 1770, 1785, DATE_ADD(@lw, INTERVAL 138 HOUR)),
  (21, 11, 1721, 1738, DATE_ADD(@lw, INTERVAL 138 HOUR)),
  (35, 11, 1651, 1671, DATE_ADD(@lw, INTERVAL 138 HOUR)),
  (8, 11, 1736, 1753, DATE_ADD(@lw, INTERVAL 138 HOUR)),
  (29, 11, 1734, 1751, DATE_ADD(@lw, INTERVAL 138 HOUR)),
  (37, 11, 1730, 1747, DATE_ADD(@lw, INTERVAL 138 HOUR)),
  (12, 11, 1702, 1688, DATE_ADD(@lw, INTERVAL 138 HOUR)),
  (11, 11, 1757, 1741, DATE_ADD(@lw, INTERVAL 138 HOUR)),
  (23, 55, 1689, 1678, DATE_ADD(@lw, INTERVAL 8400 MINUTE)),
  (9, 55, 1646, 1636, DATE_ADD(@lw, INTERVAL 8400 MINUTE)),
  (4, 55, 1696, 1684, DATE_ADD(@lw, INTERVAL 8400 MINUTE)),
  (19, 55, 1619, 1610, DATE_ADD(@lw, INTERVAL 8400 MINUTE)),
  (12, 55, 1688, 1677, DATE_ADD(@lw, INTERVAL 8400 MINUTE)),
  (22, 55, 1767, 1784, DATE_ADD(@lw, INTERVAL 8400 MINUTE)),
  (30, 55, 1663, 1653, DATE_ADD(@lw, INTERVAL 8400 MINUTE)),
  (5, 55, 1799, 1815, DATE_ADD(@lw, INTERVAL 8400 MINUTE)),
  (17, 55, 1689, 1710, DATE_ADD(@lw, INTERVAL 8400 MINUTE)),
  (10, 55, 1798, 1814, DATE_ADD(@lw, INTERVAL 8400 MINUTE)),
  (15, 55, 1662, 1684, DATE_ADD(@lw, INTERVAL 8400 MINUTE)),
  (36, 55, 1611, 1635, DATE_ADD(@lw, INTERVAL 8400 MINUTE)),
  (16, 55, 1572, 1597, DATE_ADD(@lw, INTERVAL 8400 MINUTE)),
  (21, 55, 1738, 1725, DATE_ADD(@lw, INTERVAL 8400 MINUTE)),
  (29, 55, 1751, 1769, DATE_ADD(@lw, INTERVAL 8400 MINUTE)),
  (27, 55, 1587, 1580, DATE_ADD(@lw, INTERVAL 8400 MINUTE)),
  (41, 55, 1640, 1663, DATE_ADD(@lw, INTERVAL 8400 MINUTE)),
  (8, 55, 1753, 1739, DATE_ADD(@lw, INTERVAL 8400 MINUTE)),
  (13, 55, 1627, 1618, DATE_ADD(@lw, INTERVAL 8400 MINUTE)),
  (40, 55, 1703, 1723, DATE_ADD(@lw, INTERVAL 8400 MINUTE)),
  (28, 55, 1744, 1762, DATE_ADD(@lw, INTERVAL 8400 MINUTE)),
  (3, 55, 1586, 1611, DATE_ADD(@lw, INTERVAL 8400 MINUTE)),
  (33, 55, 1846, 1828, DATE_ADD(@lw, INTERVAL 8400 MINUTE)),
  (7, 55, 1589, 1582, DATE_ADD(@lw, INTERVAL 8400 MINUTE)),
  (17, 56, 1710, 1698, DATE_ADD(@lw, INTERVAL 8580 MINUTE)),
  (13, 56, 1618, 1609, DATE_ADD(@lw, INTERVAL 8580 MINUTE)),
  (29, 56, 1769, 1754, DATE_ADD(@lw, INTERVAL 8580 MINUTE)),
  (4, 56, 1684, 1673, DATE_ADD(@lw, INTERVAL 8580 MINUTE)),
  (12, 56, 1677, 1666, DATE_ADD(@lw, INTERVAL 8580 MINUTE)),
  (31, 56, 1492, 1487, DATE_ADD(@lw, INTERVAL 8580 MINUTE)),
  (34, 56, 1574, 1567, DATE_ADD(@lw, INTERVAL 8580 MINUTE)),
  (26, 56, 1745, 1763, DATE_ADD(@lw, INTERVAL 8580 MINUTE)),
  (39, 56, 1751, 1769, DATE_ADD(@lw, INTERVAL 8580 MINUTE)),
  (7, 56, 1582, 1575, DATE_ADD(@lw, INTERVAL 8580 MINUTE)),
  (18, 56, 1528, 1522, DATE_ADD(@lw, INTERVAL 8580 MINUTE)),
  (21, 56, 1725, 1712, DATE_ADD(@lw, INTERVAL 8580 MINUTE)),
  (32, 56, 1608, 1632, DATE_ADD(@lw, INTERVAL 8580 MINUTE)),
  (38, 56, 1756, 1774, DATE_ADD(@lw, INTERVAL 8580 MINUTE)),
  (8, 56, 1739, 1757, DATE_ADD(@lw, INTERVAL 8580 MINUTE)),
  (23, 56, 1678, 1699, DATE_ADD(@lw, INTERVAL 8580 MINUTE)),
  (2, 56, 1785, 1801, DATE_ADD(@lw, INTERVAL 8580 MINUTE)),
  (22, 56, 1784, 1800, DATE_ADD(@lw, INTERVAL 8580 MINUTE)),
  (20, 56, 1747, 1765, DATE_ADD(@lw, INTERVAL 8580 MINUTE)),
  (5, 56, 1815, 1830, DATE_ADD(@lw, INTERVAL 8580 MINUTE)),
  (40, 56, 1723, 1742, DATE_ADD(@lw, INTERVAL 8580 MINUTE)),
  (14, 56, 1622, 1613, DATE_ADD(@lw, INTERVAL 8580 MINUTE)),
  (11, 56, 1741, 1759, DATE_ADD(@lw, INTERVAL 8580 MINUTE)),
  (12, 57, 1666, 1655, DATE_ADD(@lw, INTERVAL 9660 MINUTE)),
  (13, 57, 1609, 1600, DATE_ADD(@lw, INTERVAL 9660 MINUTE)),
  (17, 57, 1698, 1685, DATE_ADD(@lw, INTERVAL 9660 MINUTE)),
  (7, 57, 1575, 1567, DATE_ADD(@lw, INTERVAL 9660 MINUTE)),
  (35, 57, 1671, 1659, DATE_ADD(@lw, INTERVAL 9660 MINUTE)),
  (22, 57, 1800, 1782, DATE_ADD(@lw, INTERVAL 9660 MINUTE)),
  (10, 57, 1814, 1828, DATE_ADD(@lw, INTERVAL 9660 MINUTE)),
  (30, 57, 1653, 1674, DATE_ADD(@lw, INTERVAL 9660 MINUTE)),
  (2, 57, 1801, 1815, DATE_ADD(@lw, INTERVAL 9660 MINUTE)),
  (26, 57, 1763, 1779, DATE_ADD(@lw, INTERVAL 9660 MINUTE)),
  (20, 57, 1765, 1781, DATE_ADD(@lw, INTERVAL 9660 MINUTE)),
  (39, 57, 1769, 1753, DATE_ADD(@lw, INTERVAL 9660 MINUTE)),
  (40, 57, 1742, 1759, DATE_ADD(@lw, INTERVAL 9660 MINUTE)),
  (41, 57, 1663, 1652, DATE_ADD(@lw, INTERVAL 9660 MINUTE)),
  (23, 57, 1699, 1686, DATE_ADD(@lw, INTERVAL 9660 MINUTE)),
  (36, 57, 1635, 1625, DATE_ADD(@lw, INTERVAL 9660 MINUTE)),
  (33, 57, 1828, 1841, DATE_ADD(@lw, INTERVAL 9660 MINUTE)),
  (16, 57, 1597, 1588, DATE_ADD(@lw, INTERVAL 9660 MINUTE)),
  (14, 57, 1613, 1604, DATE_ADD(@lw, INTERVAL 9660 MINUTE)),
  (27, 57, 1580, 1604, DATE_ADD(@lw, INTERVAL 9660 MINUTE)),
  (21, 57, 1712, 1730, DATE_ADD(@lw, INTERVAL 9660 MINUTE)),
  (32, 57, 1632, 1622, DATE_ADD(@lw, INTERVAL 9660 MINUTE)),
  (25, 57, 1714, 1700, DATE_ADD(@lw, INTERVAL 9660 MINUTE)),
  (15, 57, 1684, 1704, DATE_ADD(@lw, INTERVAL 9660 MINUTE)),
  (30, 12, 1674, 1696, DATE_ADD(@lw, INTERVAL 162 HOUR)),
  (25, 12, 1700, 1721, DATE_ADD(@lw, INTERVAL 162 HOUR)),
  (39, 12, 1753, 1772, DATE_ADD(@lw, INTERVAL 162 HOUR)),
  (2, 12, 1815, 1831, DATE_ADD(@lw, INTERVAL 162 HOUR)),
  (38, 12, 1774, 1792, DATE_ADD(@lw, INTERVAL 162 HOUR)),
  (6, 12, 1771, 1789, DATE_ADD(@lw, INTERVAL 162 HOUR)),
  (7, 12, 1567, 1593, DATE_ADD(@lw, INTERVAL 162 HOUR)),
  (22, 12, 1782, 1800, DATE_ADD(@lw, INTERVAL 162 HOUR)),
  (29, 12, 1754, 1773, DATE_ADD(@lw, INTERVAL 162 HOUR)),
  (12, 12, 1655, 1646, DATE_ADD(@lw, INTERVAL 162 HOUR)),
  (40, 12, 1759, 1746, DATE_ADD(@lw, INTERVAL 162 HOUR)),
  (37, 12, 1747, 1734, DATE_ADD(@lw, INTERVAL 162 HOUR)),
  (3, 12, 1611, 1604, DATE_ADD(@lw, INTERVAL 162 HOUR)),
  (16, 12, 1588, 1581, DATE_ADD(@lw, INTERVAL 162 HOUR)),
  (34, 12, 1567, 1561, DATE_ADD(@lw, INTERVAL 162 HOUR)),
  (35, 12, 1659, 1650, DATE_ADD(@lw, INTERVAL 162 HOUR)),
  (26, 12, 1779, 1765, DATE_ADD(@lw, INTERVAL 162 HOUR)),
  (5, 12, 1830, 1814, DATE_ADD(@lw, INTERVAL 162 HOUR)),
  (20, 58, 1781, 1790, DATE_ADD(@lw, INTERVAL 9900 MINUTE)),
  (22, 58, 1800, 1808, DATE_ADD(@lw, INTERVAL 9900 MINUTE)),
  (33, 58, 1841, 1848, DATE_ADD(@lw, INTERVAL 9900 MINUTE)),
  (19, 58, 1610, 1626, DATE_ADD(@lw, INTERVAL 9900 MINUTE)),
  (27, 58, 1604, 1621, DATE_ADD(@lw, INTERVAL 9900 MINUTE)),
  (9, 58, 1636, 1651, DATE_ADD(@lw, INTERVAL 9900 MINUTE)),
  (17, 58, 1685, 1698, DATE_ADD(@lw, INTERVAL 9900 MINUTE)),
  (4, 58, 1673, 1687, DATE_ADD(@lw, INTERVAL 9900 MINUTE)),
  (41, 58, 1652, 1635, DATE_ADD(@lw, INTERVAL 9900 MINUTE)),
  (11, 58, 1759, 1769, DATE_ADD(@lw, INTERVAL 9900 MINUTE)),
  (10, 58, 1828, 1835, DATE_ADD(@lw, INTERVAL 9900 MINUTE)),
  (40, 58, 1746, 1756, DATE_ADD(@lw, INTERVAL 9900 MINUTE)),
  (6, 58, 1789, 1798, DATE_ADD(@lw, INTERVAL 9900 MINUTE)),
  (34, 58, 1561, 1580, DATE_ADD(@lw, INTERVAL 9900 MINUTE)),
  (8, 58, 1757, 1767, DATE_ADD(@lw, INTERVAL 9900 MINUTE)),
  (13, 58, 1600, 1585, DATE_ADD(@lw, INTERVAL 9900 MINUTE)),
  (2, 58, 1831, 1838, DATE_ADD(@lw, INTERVAL 9900 MINUTE)),
  (25, 58, 1721, 1700, DATE_ADD(@lw, INTERVAL 9900 MINUTE)),
  (31, 58, 1487, 1477, DATE_ADD(@lw, INTERVAL 9900 MINUTE)),
  (26, 58, 1765, 1775, DATE_ADD(@lw, INTERVAL 9900 MINUTE)),
  (12, 58, 1646, 1629, DATE_ADD(@lw, INTERVAL 9900 MINUTE)),
  (36, 58, 1625, 1609, DATE_ADD(@lw, INTERVAL 9900 MINUTE)),
  (15, 58, 1704, 1716, DATE_ADD(@lw, INTERVAL 9900 MINUTE)),
  (32, 58, 1622, 1606, DATE_ADD(@lw, INTERVAL 9900 MINUTE));
UPDATE member SET elo = 1838 WHERE member_id = 2;
UPDATE member SET elo = 1604 WHERE member_id = 3;
UPDATE member SET elo = 1687 WHERE member_id = 4;
UPDATE member SET elo = 1814 WHERE member_id = 5;
UPDATE member SET elo = 1798 WHERE member_id = 6;
UPDATE member SET elo = 1593 WHERE member_id = 7;
UPDATE member SET elo = 1767 WHERE member_id = 8;
UPDATE member SET elo = 1651 WHERE member_id = 9;
UPDATE member SET elo = 1835 WHERE member_id = 10;
UPDATE member SET elo = 1769 WHERE member_id = 11;
UPDATE member SET elo = 1629 WHERE member_id = 12;
UPDATE member SET elo = 1585 WHERE member_id = 13;
UPDATE member SET elo = 1604 WHERE member_id = 14;
UPDATE member SET elo = 1716 WHERE member_id = 15;
UPDATE member SET elo = 1581 WHERE member_id = 16;
UPDATE member SET elo = 1698 WHERE member_id = 17;
UPDATE member SET elo = 1522 WHERE member_id = 18;
UPDATE member SET elo = 1626 WHERE member_id = 19;
UPDATE member SET elo = 1790 WHERE member_id = 20;
UPDATE member SET elo = 1730 WHERE member_id = 21;
UPDATE member SET elo = 1808 WHERE member_id = 22;
UPDATE member SET elo = 1686 WHERE member_id = 23;
UPDATE member SET elo = 1775 WHERE member_id = 24;
UPDATE member SET elo = 1700 WHERE member_id = 25;
UPDATE member SET elo = 1775 WHERE member_id = 26;
UPDATE member SET elo = 1621 WHERE member_id = 27;
UPDATE member SET elo = 1762 WHERE member_id = 28;
UPDATE member SET elo = 1773 WHERE member_id = 29;
UPDATE member SET elo = 1696 WHERE member_id = 30;
UPDATE member SET elo = 1477 WHERE member_id = 31;
UPDATE member SET elo = 1606 WHERE member_id = 32;
UPDATE member SET elo = 1848 WHERE member_id = 33;
UPDATE member SET elo = 1580 WHERE member_id = 34;
UPDATE member SET elo = 1650 WHERE member_id = 35;
UPDATE member SET elo = 1609 WHERE member_id = 36;
UPDATE member SET elo = 1734 WHERE member_id = 37;
UPDATE member SET elo = 1792 WHERE member_id = 38;
UPDATE member SET elo = 1772 WHERE member_id = 39;
UPDATE member SET elo = 1756 WHERE member_id = 40;
UPDATE member SET elo = 1635 WHERE member_id = 41;

-- AI 판사 vs 배심원 일치율 - 원래 랭킹 정산 Job(04:00)이 채우는 집계를 미리 채워 둡니다.
INSERT INTO match_stats (category, total, matched, rate)
  SELECT c.category, COUNT(*), COALESCE(SUM(vd.is_matched = 1), 0), COALESCE(SUM(vd.is_matched = 1), 0) / COUNT(*)
  FROM verdict vd JOIN trial_case c ON c.case_id = vd.case_id
  WHERE vd.is_matched IS NOT NULL AND vd.instance = 1 GROUP BY c.category;

-- 공지 · 자유게시판 · 댓글 · QnA · 신고
INSERT INTO notice (member_id, title, content, pinned, view_count, created_at) VALUES
  (1, '탕탕 이용 안내', '사건을 접수하면 상대방에게 초대 링크가 발송됩니다. 상대가 24시간 안에 응답하지 않으면 AI 국선변호인이 대신 변론합니다.\n\n판결은 재미를 위한 시뮬레이션이며 법적 효력이 없습니다.', 1, 312, DATE_SUB(@lw, INTERVAL 20 DAY)),
  (1, '배심원 논리력 점수(Elo) 안내', '내 투표가 배심원 다수 의견과 같으면 점수가 오르고 다르면 내려갑니다. 의견이 팽팽하게 갈린 사건일수록 점수 변화가 큽니다. 점수는 선고되면 바로 정산되고, 판결 화면에서 내 성적표를 볼 수 있습니다.', 1, 201, DATE_SUB(@lw, INTERVAL 10 DAY)),
  (1, '매주 월요일 주간 판례집 PDF 발행', '지난주 선고된 사건 중 화제의 판결 5건을 골라 매주 월요일 아침 6시에 판례집 PDF를 발행합니다. 판례 메뉴에서 내려받을 수 있습니다.', 0, 98, DATE_SUB(@lw, INTERVAL 3 DAY));
INSERT INTO board (board_id, member_id, title, content, view_count, created_at) VALUES
  (1, 5, '탕수육 판결 보고 왔습니다', '찍먹파 승리라니 감격입니다. 다들 회식 때 꼭 물어보고 부으세요.', 57, DATE_ADD(@lw, INTERVAL 2 DAY)),
  (2, 10, '층간소음 사건 판결 현실적이네요', '주말엔 10시 반까지 허용하는 절충안이 마음에 들었습니다.', 34, DATE_ADD(@lw, INTERVAL 3 DAY)),
  (3, 14, '배심원 점수 올리는 팁 있나요?', '다수 의견 따라가면 오르나요, 아니면 판사 성향을 봐야 하나요?', 41, DATE_ADD(@lw, INTERVAL 5 DAY));
INSERT INTO comment (target_type, target_id, member_id, content, blinded, created_at) VALUES
  ('CASE', 1, 22, '재밌는 사건이네요', 0, DATE_ADD(DATE_ADD(@lw, INTERVAL 18 HOUR), INTERVAL 5 MINUTE)),
  ('CASE', 1, 18, '저도 비슷한 일 있었어요', 0, DATE_ADD(DATE_ADD(@lw, INTERVAL 18 HOUR), INTERVAL 18 MINUTE)),
  ('CASE', 1, 8, '판결 납득됩니다', 0, DATE_ADD(DATE_ADD(@lw, INTERVAL 18 HOUR), INTERVAL 31 MINUTE)),
  ('CASE', 2, 9, '재밌는 사건이네요', 0, DATE_ADD(DATE_ADD(@lw, INTERVAL 42 HOUR), INTERVAL 5 MINUTE)),
  ('CASE', 2, 22, '저도 비슷한 일 있었어요', 0, DATE_ADD(DATE_ADD(@lw, INTERVAL 42 HOUR), INTERVAL 18 MINUTE)),
  ('CASE', 3, 35, '재밌는 사건이네요', 0, DATE_ADD(DATE_ADD(@lw, INTERVAL 42 HOUR), INTERVAL 5 MINUTE)),
  ('CASE', 3, 24, '저도 비슷한 일 있었어요', 0, DATE_ADD(DATE_ADD(@lw, INTERVAL 42 HOUR), INTERVAL 18 MINUTE)),
  ('CASE', 4, 4, '재밌는 사건이네요', 0, DATE_ADD(DATE_ADD(@lw, INTERVAL 66 HOUR), INTERVAL 5 MINUTE)),
  ('CASE', 4, 20, '저도 비슷한 일 있었어요', 0, DATE_ADD(DATE_ADD(@lw, INTERVAL 66 HOUR), INTERVAL 18 MINUTE)),
  ('CASE', 4, 16, '판결 납득됩니다', 0, DATE_ADD(DATE_ADD(@lw, INTERVAL 66 HOUR), INTERVAL 31 MINUTE)),
  ('CASE', 5, 6, '재밌는 사건이네요', 0, DATE_ADD(DATE_ADD(@lw, INTERVAL 66 HOUR), INTERVAL 5 MINUTE)),
  ('CASE', 5, 33, '저도 비슷한 일 있었어요', 0, DATE_ADD(DATE_ADD(@lw, INTERVAL 66 HOUR), INTERVAL 18 MINUTE)),
  ('CASE', 6, 29, '재밌는 사건이네요', 0, DATE_ADD(DATE_ADD(@lw, INTERVAL 90 HOUR), INTERVAL 5 MINUTE)),
  ('CASE', 6, 5, '저도 비슷한 일 있었어요', 0, DATE_ADD(DATE_ADD(@lw, INTERVAL 90 HOUR), INTERVAL 18 MINUTE)),
  ('CASE', 7, 10, '재밌는 사건이네요', 0, DATE_ADD(DATE_ADD(@lw, INTERVAL 90 HOUR), INTERVAL 5 MINUTE)),
  ('CASE', 7, 24, '저도 비슷한 일 있었어요', 0, DATE_ADD(DATE_ADD(@lw, INTERVAL 90 HOUR), INTERVAL 18 MINUTE)),
  ('CASE', 7, 24, '판결 납득됩니다', 0, DATE_ADD(DATE_ADD(@lw, INTERVAL 90 HOUR), INTERVAL 31 MINUTE)),
  ('CASE', 7, 18, '민심이랑 판사가 갈렸네', 0, DATE_ADD(DATE_ADD(@lw, INTERVAL 90 HOUR), INTERVAL 44 MINUTE)),
  ('CASE', 8, 35, '재밌는 사건이네요', 0, DATE_ADD(DATE_ADD(@lw, INTERVAL 114 HOUR), INTERVAL 5 MINUTE)),
  ('CASE', 8, 11, '저도 비슷한 일 있었어요', 0, DATE_ADD(DATE_ADD(@lw, INTERVAL 114 HOUR), INTERVAL 18 MINUTE)),
  ('CASE', 9, 20, '재밌는 사건이네요', 0, DATE_ADD(DATE_ADD(@lw, INTERVAL 114 HOUR), INTERVAL 5 MINUTE)),
  ('CASE', 9, 21, '저도 비슷한 일 있었어요', 0, DATE_ADD(DATE_ADD(@lw, INTERVAL 114 HOUR), INTERVAL 18 MINUTE)),
  ('CASE', 10, 32, '재밌는 사건이네요', 0, DATE_ADD(DATE_ADD(@lw, INTERVAL 138 HOUR), INTERVAL 5 MINUTE)),
  ('CASE', 10, 13, '저도 비슷한 일 있었어요', 0, DATE_ADD(DATE_ADD(@lw, INTERVAL 138 HOUR), INTERVAL 18 MINUTE)),
  ('CASE', 10, 28, '판결 납득됩니다', 0, DATE_ADD(DATE_ADD(@lw, INTERVAL 138 HOUR), INTERVAL 31 MINUTE)),
  ('CASE', 11, 4, '재밌는 사건이네요', 0, DATE_ADD(DATE_ADD(@lw, INTERVAL 138 HOUR), INTERVAL 5 MINUTE)),
  ('CASE', 11, 7, '저도 비슷한 일 있었어요', 0, DATE_ADD(DATE_ADD(@lw, INTERVAL 138 HOUR), INTERVAL 18 MINUTE)),
  ('CASE', 11, 25, '판결 납득됩니다', 0, DATE_ADD(DATE_ADD(@lw, INTERVAL 138 HOUR), INTERVAL 31 MINUTE)),
  ('CASE', 12, 38, '재밌는 사건이네요', 0, DATE_ADD(DATE_ADD(@lw, INTERVAL 162 HOUR), INTERVAL 5 MINUTE)),
  ('CASE', 12, 32, '저도 비슷한 일 있었어요', 0, DATE_ADD(DATE_ADD(@lw, INTERVAL 162 HOUR), INTERVAL 18 MINUTE)),
  ('CASE', 12, 35, '판결 납득됩니다', 0, DATE_ADD(DATE_ADD(@lw, INTERVAL 162 HOUR), INTERVAL 31 MINUTE)),
  ('CASE', 13, 33, '재밌는 사건이네요', 0, DATE_ADD(DATE_ADD(@lw, INTERVAL -102 HOUR), INTERVAL 5 MINUTE)),
  ('CASE', 13, 31, '저도 비슷한 일 있었어요', 0, DATE_ADD(DATE_ADD(@lw, INTERVAL -102 HOUR), INTERVAL 18 MINUTE)),
  ('CASE', 14, 7, '재밌는 사건이네요', 0, DATE_ADD(DATE_ADD(@lw, INTERVAL -126 HOUR), INTERVAL 5 MINUTE)),
  ('CASE', 14, 13, '저도 비슷한 일 있었어요', 0, DATE_ADD(DATE_ADD(@lw, INTERVAL -126 HOUR), INTERVAL 18 MINUTE)),
  ('CASE', 15, 3, '재밌는 사건이네요', 0, DATE_ADD(DATE_ADD(@lw, INTERVAL -198 HOUR), INTERVAL 5 MINUTE)),
  ('CASE', 15, 21, '저도 비슷한 일 있었어요', 0, DATE_ADD(DATE_ADD(@lw, INTERVAL -198 HOUR), INTERVAL 18 MINUTE)),
  ('CASE', 15, 30, '판결 납득됩니다', 0, DATE_ADD(DATE_ADD(@lw, INTERVAL -198 HOUR), INTERVAL 31 MINUTE)),
  ('CASE', 16, 27, '재밌는 사건이네요', 0, DATE_ADD(DATE_ADD(@lw, INTERVAL -270 HOUR), INTERVAL 5 MINUTE)),
  ('CASE', 16, 3, '저도 비슷한 일 있었어요', 0, DATE_ADD(DATE_ADD(@lw, INTERVAL -270 HOUR), INTERVAL 18 MINUTE)),
  ('CASE', 16, 9, '판결 납득됩니다', 0, DATE_ADD(DATE_ADD(@lw, INTERVAL -270 HOUR), INTERVAL 31 MINUTE)),
  ('CASE', 16, 4, '민심이랑 판사가 갈렸네', 0, DATE_ADD(DATE_ADD(@lw, INTERVAL -270 HOUR), INTERVAL 44 MINUTE)),
  ('CASE', 23, 14, '새벽 4시간 줄서기는 진짜 고생인데... 근데 30%는 좀 세다', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -26160 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 336 MINUTE)),
  ('CASE', 23, 16, '팔 거라고 미리 말했으면 원고도 수고비 달라고 했겠지', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -26160 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 672 MINUTE)),
  ('CASE', 23, 7, '피고 쪽 "값 떨어졌으면 손해도 나눌 거냐" 논리 날카롭다', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -26160 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1008 MINUTE)),
  ('CASE', 23, 17, '이건 법보다 염치 문제 같음', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -26160 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1344 MINUTE)),
  ('CASE', 23, 12, '수익 배분은 기각인데 소고기 미션 웃기다', 0, DATE_ADD(DATE_ADD(@lw, INTERVAL -26160 MINUTE), INTERVAL 9 MINUTE)),
  ('CASE', 23, 4, '판결이 원고 수고를 인정해 준 게 좋네요', 0, DATE_ADD(DATE_ADD(@lw, INTERVAL -26160 MINUTE), INTERVAL 35 MINUTE)),
  ('CASE', 24, 34, '스티커까지 붙였으면 할 말이 없을 듯...', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -23220 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 336 MINUTE)),
  ('CASE', 24, 27, '근데 친구 입장에서 알려줄 수는 있었잖아', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -23220 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 672 MINUTE)),
  ('CASE', 24, 12, '피고가 직접 고친 거면 30만 원은 피고 노동값도 포함', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -23220 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1008 MINUTE)),
  ('CASE', 24, 32, '저는 원고 마음은 이해되는데 청구는 무리라고 봐요', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -23220 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1344 MINUTE)),
  ('CASE', 24, 39, '무주물 조문 처음 알았네요', 0, DATE_ADD(DATE_ADD(@lw, INTERVAL -23220 MINUTE), INTERVAL 9 MINUTE)),
  ('CASE', 24, 21, '버리기 전에 검색 한 번 하자는 교훈', 0, DATE_ADD(DATE_ADD(@lw, INTERVAL -23220 MINUTE), INTERVAL 35 MINUTE)),
  ('CASE', 25, 5, '체육대회에서 넘어져 우는 사진 10초... 상상만 해도 얼굴 빨개짐', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -21900 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 280 MINUTE)),
  ('CASE', 25, 22, '공유 앨범 사진은 공유 앨범 안에서만', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -21900 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 560 MINUTE)),
  ('CASE', 25, 11, '피고 악의 없는 건 알겠는데 결혼식은 하객 규모가 다르잖아', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -21900 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 840 MINUTE)),
  ('CASE', 25, 21, '피고가 최종변론에서 다 인정한 게 좋았음', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -21900 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1120 MINUTE)),
  ('CASE', 25, 8, '단톡방 사과가 맞는 듯. 앨범이 거기서 나왔으니까', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -21900 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1400 MINUTE)),
  ('CASE', 25, 35, '원고 승 납득. 앞으로 앨범 쓸 때 한 번씩 물어보는 문화 생기길', 0, DATE_ADD(DATE_ADD(@lw, INTERVAL -21900 MINUTE), INTERVAL 9 MINUTE)),
  ('CASE', 25, 36, '판결에 "웃음은 동의가 아니다" 들어간 거 좋다', 0, DATE_ADD(DATE_ADD(@lw, INTERVAL -21900 MINUTE), INTERVAL 35 MINUTE)),
  ('CASE', 26, 40, '네고 사절 써있는데 네고 오는 거 진짜 하루에 다섯 번 겪음', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -18870 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 336 MINUTE)),
  ('CASE', 26, 12, '"본문 안 읽으셨어요?" 이 말이 킥이네요. 맞는 말인데 듣는 사람은 기분 나쁠 수 있음', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -18870 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 672 MINUTE)),
  ('CASE', 26, 30, '형법 307조까지 나온 건 좀 과했다 싶었는데, 원고 측이 처벌 원하는 거 아니라고 바로 선 그은 게 좋았음', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -18870 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1008 MINUTE)),
  ('CASE', 26, 5, '정가에 사 간 거 보면 피고도 물건은 진짜 마음에 들었나 봄 ㅋㅋ', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -18870 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1344 MINUTE)),
  ('CASE', 26, 4, '후기 수정 명령 현실적이네요', 0, DATE_ADD(DATE_ADD(@lw, INTERVAL -18870 MINUTE), INTERVAL 9 MINUTE)),
  ('CASE', 26, 3, '판사님 "거절은 권리, 말은 선택" 이 문장 좋다', 0, DATE_ADD(DATE_ADD(@lw, INTERVAL -18870 MINUTE), INTERVAL 35 MINUTE)),
  ('CASE', 27, 41, '이건 무조건 돌려받아야죠. 45만 원이면 한 달 식비', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -17580 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 336 MINUTE)),
  ('CASE', 27, 14, '"서운함이 45만 원의 주인을 바꾸지는 않는다" 원고 측 2라운드 명문장', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -17580 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 672 MINUTE)),
  ('CASE', 27, 11, '근데 신랑 입장도 좀 짠하다 ㅋㅋ 부모님한테 자랑까지 했는데', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -17580 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1008 MINUTE)),
  ('CASE', 27, 24, '착오송금 반환지원 제도도 있다던데 친구끼리면 이렇게 푸는 게 낫지', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -17580 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1344 MINUTE)),
  ('CASE', 27, 34, '피고가 항소했네요. 분할만 해달라는 거면 이해함', 0, DATE_ADD(DATE_ADD(@lw, INTERVAL -17580 MINUTE), INTERVAL 9 MINUTE)),
  ('CASE', 27, 18, '1심 2주 안에 전액은 좀 빡셌나 봐요', 0, DATE_ADD(DATE_ADD(@lw, INTERVAL -17580 MINUTE), INTERVAL 35 MINUTE)),
  ('CASE', 27, 18, '항소 이유가 분할이면 2심은 금방 끝나겠네', 0, DATE_ADD(DATE_ADD(DATE_ADD(@lw, INTERVAL -17580 MINUTE), INTERVAL 180 MINUTE), INTERVAL 50 MINUTE)),
  ('CASE', 27, 31, '원고 측도 최종변론에서 나눠 받아도 된다고 했으니까 받아줄 듯', 0, DATE_ADD(DATE_ADD(DATE_ADD(@lw, INTERVAL -17580 MINUTE), INTERVAL 180 MINUTE), INTERVAL 170 MINUTE)),
  ('CASE', 28, 13, '스냅 9시간에 보정 1,200장이면 축의금 몇 배다', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -15960 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 336 MINUTE)),
  ('CASE', 28, 14, '근데 원고 말도 이해 가는 게 방명록에 이름이 없으면 좀 허전함', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -15960 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 672 MINUTE)),
  ('CASE', 28, 17, '나중에 피고 결혼할 때 원고가 얼마 해야 하냐는 질문이 핵심 같아요', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -15960 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1008 MINUTE)),
  ('CASE', 28, 19, '"내가 찍어 줄게, 그게 내 선물이야" 이 한마디로 끝난 듯', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -15960 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1344 MINUTE)),
  ('CASE', 28, 38, 'AI는 피고 손, 배심원은 화해 쪽이 많았네', 0, DATE_ADD(DATE_ADD(@lw, INTERVAL -15960 MINUTE), INTERVAL 9 MINUTE)),
  ('CASE', 28, 40, '재능기부도 축의금이다! 판결 기억해 둘게요', 0, DATE_ADD(DATE_ADD(@lw, INTERVAL -15960 MINUTE), INTERVAL 35 MINUTE)),
  ('CASE', 29, 41, '목줄 풀린 대형견 주인이 1순위 책임 아닌가요', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -14640 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 336 MINUTE)),
  ('CASE', 29, 20, '호의로 해 준 산책인데 병원비까지는 좀...', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -14640 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 672 MINUTE)),
  ('CASE', 29, 31, '원고 마음은 이해. 내 강아지 다쳐 오면 누구라도 속상함', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -14640 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1008 MINUTE)),
  ('CASE', 29, 34, '759조 2항 들고 온 원고 측 날카로웠는데 피고가 바로 받아침', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -14640 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1344 MINUTE)),
  ('CASE', 29, 33, '대형견 주인한테 받는 걸 피고가 돕는 결말 좋네요', 0, DATE_ADD(DATE_ADD(@lw, INTERVAL -14640 MINUTE), INTERVAL 9 MINUTE)),
  ('CASE', 29, 11, '호의에는 책임보다 고마움이 먼저', 0, DATE_ADD(DATE_ADD(@lw, INTERVAL -14640 MINUTE), INTERVAL 35 MINUTE)),
  ('CASE', 30, 3, '민법 제262조 공유 나온 거 너무 웃김 ㅋㅋㅋ 피자 공유물', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -13050 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 280 MINUTE)),
  ('CASE', 30, 38, '"배부르다는 건 지금 못 먹겠다는 뜻이지 몫을 포기한다는 뜻이 아니다" 명언이다', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -13050 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 560 MINUTE)),
  ('CASE', 30, 20, '피고 측 "기름 묻은 피자를 접시도 없이 두고 가라는 거냐" 이것도 일리 있음', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -13050 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 840 MINUTE)),
  ('CASE', 30, 24, '저는 그냥 남은 거 반 나눠서 지퍼백에 담아요', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -13050 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1120 MINUTE)),
  ('CASE', 30, 21, '들고 나가는 쪽이 묻는 게 맞다에 한 표', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -13050 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1400 MINUTE)),
  ('CASE', 30, 13, '다음 피자 모임 선택권 판결 귀엽다', 0, DATE_ADD(DATE_ADD(@lw, INTERVAL -13050 MINUTE), INTERVAL 9 MINUTE)),
  ('CASE', 30, 12, '공유물 법리로 피자 재판하는 재판소 처음 봄', 0, DATE_ADD(DATE_ADD(@lw, INTERVAL -13050 MINUTE), INTERVAL 35 MINUTE)),
  ('CASE', 31, 30, '취켓팅 새벽 2시간은 해 본 사람만 앎...', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -11700 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 336 MINUTE)),
  ('CASE', 31, 23, '피고가 정가에 넘기려다 상대가 25만 원 부른 거면 고의는 아니네', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -11700 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 672 MINUTE)),
  ('CASE', 31, 13, '먼저 물어봤으면 원고 지인한테 정가로 갔을 텐데', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -11700 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1008 MINUTE)),
  ('CASE', 31, 11, '피고 최종변론에서 반 나눈다고 한 거 멋있다', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -11700 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1344 MINUTE)),
  ('CASE', 31, 28, '5만 원씩 나누고 다음 표는 피고가 잡기. 완벽한 결말', 0, DATE_ADD(DATE_ADD(@lw, INTERVAL -11700 MINUTE), INTERVAL 9 MINUTE)),
  ('CASE', 31, 29, '배심원도 원고랑 화해가 동률이었네', 0, DATE_ADD(DATE_ADD(@lw, INTERVAL -11700 MINUTE), INTERVAL 35 MINUTE)),
  ('CASE', 32, 35, '알림 두 번 오는 거 승인-취소일 때 많아요. 저도 당황해서 고객센터 전화한 적 있음', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -10620 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 280 MINUTE)),
  ('CASE', 32, 29, '연락처 없는 무인 가게 진짜 많음. 문제 생기면 어디다 말하라는 건지', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -10620 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 560 MINUTE)),
  ('CASE', 32, 32, '피고 측 2라운드 "확인되면 2,500원 바로 보내겠다" 이게 분위기 바꿨네', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -10620 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 840 MINUTE)),
  ('CASE', 32, 36, '근데 가져가는 순간 CCTV에는 그냥 두 개 들고 나간 사람으로 찍히잖아요...', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -10620 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1120 MINUTE)),
  ('CASE', 32, 4, '이건 화해 권고 각이다', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -10620 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1400 MINUTE)),
  ('CASE', 32, 7, '사장님 연락처 QR 붙이라는 미션 좋네요', 0, DATE_ADD(DATE_ADD(@lw, INTERVAL -10620 MINUTE), INTERVAL 9 MINUTE)),
  ('CASE', 32, 17, '판결문에 "물건보다 메모가 먼저" 나온 거 원고 측 표현 그대로네', 0, DATE_ADD(DATE_ADD(@lw, INTERVAL -10620 MINUTE), INTERVAL 35 MINUTE)),
  ('CASE', 33, 10, '이거 진짜 공감... 돈 빌려 간 친구 여행 사진 보면 속 뒤집힘', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -8880 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 336 MINUTE)),
  ('CASE', 33, 12, '근데 7개월 전 결제면 피고 말도 맞음', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -8880 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 672 MINUTE)),
  ('CASE', 33, 39, '여행 간 것보다 말 안 한 게 문제인 듯', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -8880 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1008 MINUTE)),
  ('CASE', 33, 32, '매달 20만 원씩 보내는 걸로 정리되면 서로 좋겠다', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -8880 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1344 MINUTE)),
  ('CASE', 33, 35, '법적으로는 기한의 이익. 이 단어 처음 앎', 0, DATE_ADD(DATE_ADD(@lw, INTERVAL -8880 MINUTE), INTERVAL 9 MINUTE)),
  ('CASE', 33, 25, '분할 상환 약속으로 정리된 거 현실적이네요', 0, DATE_ADD(DATE_ADD(@lw, INTERVAL -8880 MINUTE), INTERVAL 35 MINUTE)),
  ('CASE', 34, 40, '반쯤 쓴 샴푸 ㅋㅋㅋㅋ 회사 샤워실에서 썼다는 게 너무 웃김', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -7590 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 336 MINUTE)),
  ('CASE', 34, 39, '피고 측이 2라운드에서 "피고 자리 세트 가져가면 된다"고 한 순간 원고 측이 바로 받아침', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -7590 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 672 MINUTE)),
  ('CASE', 34, 28, '이름 스티커는 확인하는 게 맞다', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -7590 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1008 MINUTE)),
  ('CASE', 34, 20, '이건 원고 승 확실. 근데 새 세트까지는 과한 듯', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -7590 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1344 MINUTE)),
  ('CASE', 34, 25, '결국 피고 세트 넘기는 걸로. 현실적인 판결', 0, DATE_ADD(DATE_ADD(@lw, INTERVAL -7590 MINUTE), INTERVAL 9 MINUTE)),
  ('CASE', 34, 5, '"회사가 준 물건도 받은 사람 것" 이 말 맞음', 0, DATE_ADD(DATE_ADD(@lw, INTERVAL -7590 MINUTE), INTERVAL 35 MINUTE)),
  ('CASE', 35, 10, '자소서에 "첨삭: 원고" 표시는 좀 현실적으로 어렵긴 함', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -6030 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 336 MINUTE)),
  ('CASE', 35, 32, '근데 합격 자소서로 퍼지는 건 원고 입장에서 진짜 허탈할 듯', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -6030 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 672 MINUTE)),
  ('CASE', 35, 9, '저작권법 조문까지 나와서 신기했어요', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -6030 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1008 MINUTE)),
  ('CASE', 35, 3, '후배들한테 직접 말해 주는 걸로 정리하면 서로 체면 살 듯', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -6030 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1344 MINUTE)),
  ('CASE', 35, 26, '표시 대신 후배들한테 알리기. 현실적인 화해안', 0, DATE_ADD(DATE_ADD(@lw, INTERVAL -6030 MINUTE), INTERVAL 9 MINUTE)),
  ('CASE', 35, 13, '다음 첨삭부터는 공유 범위부터 정하고 시작하자', 0, DATE_ADD(DATE_ADD(@lw, INTERVAL -6030 MINUTE), INTERVAL 35 MINUTE)),
  ('CASE', 36, 27, '층간소음 재판은 늘 마음 아프다... 양쪽 다 이해가 가서', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -5940 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 280 MINUTE)),
  ('CASE', 36, 7, '원고가 편지를 냉장고에 붙여 뒀다는 말에서 이 사람 진짜 싸우고 싶은 게 아니구나 느낌', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -5940 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 560 MINUTE)),
  ('CASE', 36, 41, '1.5cm 매트는 진짜 아무 소용 없어요. 최소 4cm는 돼야', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -5940 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 840 MINUTE)),
  ('CASE', 36, 37, '피고가 안방 소리 몰랐다고 인정한 게 판을 바꿨네', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -5940 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1120 MINUTE)),
  ('CASE', 36, 13, '한 달 뒤에 직접 여쭤보겠다는 거 좋다', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -5940 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1400 MINUTE)),
  ('CASE', 36, 30, '판결문에 법 조문 세 개나 나왔는데 결론은 매트 + 한 달 뒤 확인. 현실적', 0, DATE_ADD(DATE_ADD(@lw, INTERVAL -5940 MINUTE), INTERVAL 9 MINUTE)),
  ('CASE', 36, 3, '이웃끼리 이렇게 풀리면 좋겠다', 0, DATE_ADD(DATE_ADD(@lw, INTERVAL -5940 MINUTE), INTERVAL 35 MINUTE)),
  ('CASE', 37, 24, '"빈방을 오래 보고 있기 힘드셨다" 피고 측 최종변론 마지막 줄에서 무너짐', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -4650 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 336 MINUTE)),
  ('CASE', 37, 32, '저도 독립하고 두 달 만에 방이 헬스장 됐어요 ㅋㅋ', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -4650 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 672 MINUTE)),
  ('CASE', 37, 15, '민법 211조 소유권 나오니까 원고가 불리해 보였는데 원고 측이 "방을 돌려달라는 게 아니다"로 잘 피함', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -4650 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1008 MINUTE)),
  ('CASE', 37, 22, '편지 상자 무사하다니 다행', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -4650 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1344 MINUTE)),
  ('CASE', 37, 21, '민심은 원고 쪽이었는데 판결은 피고 승. 그래도 주문에 정리하는 날 넣어준 건 좋네', 0, DATE_ADD(DATE_ADD(@lw, INTERVAL -4650 MINUTE), INTERVAL 9 MINUTE)),
  ('CASE', 37, 39, '부모님 마음 짚어준 판결문 좋았습니다', 0, DATE_ADD(DATE_ADD(@lw, INTERVAL -4650 MINUTE), INTERVAL 35 MINUTE)),
  ('CASE', 38, 34, '출장 지시 받은 날 바로 말했으면 피고도 최선은 한 듯', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -3120 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 336 MINUTE)),
  ('CASE', 38, 8, '근데 남은 셋이 5만 원씩 더 낸 것도 억울하긴 함', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -3120 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 672 MINUTE)),
  ('CASE', 38, 28, '방 넓게 썼다는 건 좀 억지 같기도 하고 ㅋㅋ', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -3120 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1008 MINUTE)),
  ('CASE', 38, 5, '절반 내는 게 제일 현실적인 결론일 듯', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -3120 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1344 MINUTE)),
  ('CASE', 38, 7, '7만 5천 원 화해 권고. 배심원 다수랑 같네요', 0, DATE_ADD(DATE_ADD(@lw, INTERVAL -3120 MINUTE), INTERVAL 9 MINUTE)),
  ('CASE', 38, 17, '다음 여행 숙소 예약은 피고 담당 확정', 0, DATE_ADD(DATE_ADD(@lw, INTERVAL -3120 MINUTE), INTERVAL 35 MINUTE)),
  ('CASE', 39, 4, '시청 기록 얘기 나오니까 소름... 전 애인이 내가 뭐 보는지 다 볼 수 있다니', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -3000 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 280 MINUTE)),
  ('CASE', 39, 30, '원고 측 2라운드에서 감정 문제를 "구독료 문제"로 바꿔버린 거 진짜 영리함', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -3000 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 560 MINUTE)),
  ('CASE', 39, 5, '피고도 3라운드에서 순순히 인정해서 보기 좋았어요', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -3000 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 840 MINUTE)),
  ('CASE', 39, 17, '이건 원고 압승 예상', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -3000 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1120 MINUTE)),
  ('CASE', 39, 15, '근데 전 애인도 1년 넘게 계정 안 끊은 거 보면 그냥 잊은 듯 ㅋㅋ', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -3000 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1400 MINUTE)),
  ('CASE', 39, 39, '둘이 같이 쓸 계정 이름 정하기 미션 귀엽다', 0, DATE_ADD(DATE_ADD(@lw, INTERVAL -3000 MINUTE), INTERVAL 9 MINUTE)),
  ('CASE', 39, 40, '판결문에서 "첫 반응" 짚은 거 좋네요', 0, DATE_ADD(DATE_ADD(@lw, INTERVAL -3000 MINUTE), INTERVAL 35 MINUTE)),
  ('CASE', 40, 35, '이직은 진짜 타이밍이 생명인데... 회사 동료 있는 방에 올린 건 아찔하다', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -1500 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 336 MINUTE)),
  ('CASE', 40, 12, '피고 악의 없는 건 알겠는데 23명 단톡방은 너무 큼', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -1500 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 672 MINUTE)),
  ('CASE', 40, 29, '원고 측 "좋은 친구는 소식을 지켜 주는 사람" 최종변론 멋있다', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -1500 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1008 MINUTE)),
  ('CASE', 40, 25, '저도 결혼 소식 친구가 먼저 퍼뜨려서 엄청 서운했던 기억', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -1500 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1344 MINUTE)),
  ('CASE', 40, 20, '예상대로 원고 승. "알리는 순서는 주인이 정한다" 좋네요', 0, DATE_ADD(DATE_ADD(@lw, INTERVAL -1500 MINUTE), INTERVAL 9 MINUTE)),
  ('CASE', 40, 38, '다음 좋은 소식은 피고한테 제일 먼저 말하라는 미션 귀엽다', 0, DATE_ADD(DATE_ADD(@lw, INTERVAL -1500 MINUTE), INTERVAL 35 MINUTE)),
  ('CASE', 41, 33, '받는 사람 입장에선 현금이 최고 맞는데... 주는 사람 입장도 이해감', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -180 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 280 MINUTE)),
  ('CASE', 41, 6, '작년 선물 세 개 중 두 개 안 쓴다는 말 나오는 순간 원고 측 공격 들어감 ㅋㅋ', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -180 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 560 MINUTE)),
  ('CASE', 41, 4, '민법 증여 조문까지 나올 줄은', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -180 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 840 MINUTE)),
  ('CASE', 41, 22, '노트북 수리비 사정 처음부터 말했으면 아무도 반대 안 했을 듯', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -180 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1120 MINUTE)),
  ('CASE', 41, 13, '최종변론 절충안 훈훈하다', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -180 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1400 MINUTE)),
  ('CASE', 41, 30, '"송금과 선물의 차이는 금액이 아니라 방식" 판결문에 그대로 들어갔네요', 0, DATE_ADD(DATE_ADD(@lw, INTERVAL -180 MINUTE), INTERVAL 9 MINUTE)),
  ('CASE', 41, 37, '카드 한 장 미션 좋다', 0, DATE_ADD(DATE_ADD(@lw, INTERVAL -180 MINUTE), INTERVAL 35 MINUTE)),
  ('CASE', 42, 28, '이건 진짜 어렵다... 둘 다 고양이 사랑하는 게 느껴짐', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -90 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 280 MINUTE)),
  ('CASE', 42, 38, '돈 낸 사람 vs 시간 쓴 사람. 이혼 소송 양육권 같다', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -90 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 560 MINUTE)),
  ('CASE', 42, 13, '고양이가 원고 방에서 잔다는 게 마음 아픔 ㅠ', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -90 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 840 MINUTE)),
  ('CASE', 42, 16, '면접교섭(?) 약속으로 끝나면 좋겠다', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -90 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1120 MINUTE)),
  ('CASE', 42, 23, '법적으로는 피고 소유라는 거 처음 알았어요', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL -90 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1400 MINUTE)),
  ('CASE', 42, 33, '배심원은 원고, AI는 피고. 법과 마음이 갈린 사건', 0, DATE_ADD(DATE_ADD(@lw, INTERVAL -90 MINUTE), INTERVAL 9 MINUTE)),
  ('CASE', 42, 36, '고양이 보러 갈 권리 판결에 들어간 거 좋다', 0, DATE_ADD(DATE_ADD(@lw, INTERVAL -90 MINUTE), INTERVAL 35 MINUTE)),
  ('CASE', 43, 12, '번호 불러 준 사람한테 커피 한 잔은 좀 짜다 ㅋㅋ', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 1200 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 336 MINUTE)),
  ('CASE', 43, 32, '근데 법적으로 지분 주장은 어려울 듯', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 1200 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 672 MINUTE)),
  ('CASE', 43, 18, '"꽝이었으면 5천 원 반 냈겠냐" 이 질문이 결정타', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 1200 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1008 MINUTE)),
  ('CASE', 43, 13, '앞으로 복권 번호 불러 줄 때는 지분 계약서 쓰자', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 1200 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1344 MINUTE)),
  ('CASE', 43, 25, '운에는 지분이 없다. 명언이다', 0, DATE_ADD(DATE_ADD(@lw, INTERVAL 1200 MINUTE), INTERVAL 9 MINUTE)),
  ('CASE', 43, 24, '저녁 미션이 들어가서 원고도 덜 서운할 듯', 0, DATE_ADD(DATE_ADD(@lw, INTERVAL 1200 MINUTE), INTERVAL 35 MINUTE)),
  ('CASE', 44, 6, '4년이면 450만 원... 말을 했어야지 동생아', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 1320 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 336 MINUTE)),
  ('CASE', 44, 10, '근데 언니 첫마디가 "왜 말 안 했어"면 서운하긴 하다', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 1320 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 672 MINUTE)),
  ('CASE', 44, 21, '피고가 생신 선물 혼자 준비하겠다는 거 센스 있네요', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 1320 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1008 MINUTE)),
  ('CASE', 44, 30, '가족 지출 표 만드는 거 진짜 추천합니다. 우리 집은 그거 하고 싸움 없어짐', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 1320 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1344 MINUTE)),
  ('CASE', 44, 38, '과거분은 안 나누고 앞으로만 반반, 현실적인 판결', 0, DATE_ADD(DATE_ADD(@lw, INTERVAL 1320 MINUTE), INTERVAL 9 MINUTE)),
  ('CASE', 44, 24, '가족 단톡방 정리 미션 우리 집도 해야겠다', 0, DATE_ADD(DATE_ADD(@lw, INTERVAL 1320 MINUTE), INTERVAL 35 MINUTE)),
  ('CASE', 45, 17, '이거 민심은 피고 쪽일 것 같은데 판사는 원고 줄 것 같음 ㅋㅋ', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 2430 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 240 MINUTE)),
  ('CASE', 45, 9, '유통기한 "당일"이랑 "지남"의 차이를 원고 측이 찔렀네', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 2430 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 480 MINUTE)),
  ('CASE', 45, 3, '피고 측이 스스로 사무관리 조문 꺼내서 인정하는 거 신박하다', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 2430 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 720 MINUTE)),
  ('CASE', 45, 23, '먹고 나서 말 안 한 게 젤 별로임', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 2430 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 960 MINUTE)),
  ('CASE', 45, 34, '우리 회사는 금요일에 다 버려서 금요일 푸딩은 공공재 취급...', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 2430 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1200 MINUTE)),
  ('CASE', 45, 4, '저는 버려질 음식 먹는 거 찬성이라 피고', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 2430 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1440 MINUTE)),
  ('CASE', 45, 26, '역시 민심이랑 판사가 갈렸네요', 0, DATE_ADD(DATE_ADD(@lw, INTERVAL 2430 MINUTE), INTERVAL 9 MINUTE)),
  ('CASE', 45, 29, '판결은 원고 승인데 배심원은 피고가 많았음. 이게 AI vs 민심이구나', 0, DATE_ADD(DATE_ADD(@lw, INTERVAL 2430 MINUTE), INTERVAL 35 MINUTE)),
  ('CASE', 46, 6, '스타트업 하는 사람들 사이에서 진짜 자주 있는 일이라던데', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 2700 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 336 MINUTE)),
  ('CASE', 46, 26, '녹음까지 했다는 게 좀 무섭기도 함 ㅋㅋ', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 2700 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 672 MINUTE)),
  ('CASE', 46, 30, '"잘 해 봐" 한마디가 이렇게 크다니', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 2700 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1008 MINUTE)),
  ('CASE', 46, 40, '아이디어는 1, 실행은 99라는 말이 맞는 듯', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 2700 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1344 MINUTE)),
  ('CASE', 46, 14, '지분은 기각, 대신 감사 표시와 자문 제안. 현실적이네요', 0, DATE_ADD(DATE_ADD(@lw, INTERVAL 2700 MINUTE), INTERVAL 9 MINUTE)),
  ('CASE', 46, 34, '술자리에서 아이디어 말할 땐 조심하자 ㅋㅋ', 0, DATE_ADD(DATE_ADD(@lw, INTERVAL 2700 MINUTE), INTERVAL 35 MINUTE)),
  ('CASE', 47, 13, '사흘 전에 말한 건 좀 서운할 만하다. 근데 여행 자체는 피고 자유', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 4110 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 280 MINUTE)),
  ('CASE', 47, 28, '원고 측 "혼자 간 게 아니라 알려주지 않은 게 문제" 이 프레임 좋았음', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 4110 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 560 MINUTE)),
  ('CASE', 47, 29, '피고 측 "어차피 같은 답을 했을 것" 솔직해서 웃김 ㅋㅋㅋ', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 4110 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 840 MINUTE)),
  ('CASE', 47, 24, '1인실 게스트하우스라는 디테일이 피고한테 유리했다', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 4110 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1120 MINUTE)),
  ('CASE', 47, 15, '매일 영통에 선물까지 사 왔으면 저는 용서함', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 4110 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1400 MINUTE)),
  ('CASE', 47, 37, '다음 여행 계획표 같이 짜는 미션 좋아요', 0, DATE_ADD(DATE_ADD(@lw, INTERVAL 4110 MINUTE), INTERVAL 9 MINUTE)),
  ('CASE', 47, 31, '판사님이 "개인의 시간"이랑 "알릴 의무"를 나눠서 본 게 깔끔', 0, DATE_ADD(DATE_ADD(@lw, INTERVAL 4110 MINUTE), INTERVAL 35 MINUTE)),
  ('CASE', 48, 23, '당근 동네 기준인 거 진짜 많이 잊어버림 ㅋㅋ', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 4200 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 336 MINUTE)),
  ('CASE', 48, 20, '이미 같은 거 샀으면 말하기 어려운 건 이해되는데', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 4200 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 672 MINUTE)),
  ('CASE', 48, 8, '"선물이 팔린 것보다 판매 글로 알게 된 게 아프다" 이게 핵심', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 4200 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1008 MINUTE)),
  ('CASE', 48, 41, '피고가 최종변론에서 사과한 게 다행', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 4200 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1344 MINUTE)),
  ('CASE', 48, 30, '선물은 피고 것, 하지만 사과는 필요. 납득', 0, DATE_ADD(DATE_ADD(@lw, INTERVAL 4200 MINUTE), INTERVAL 9 MINUTE)),
  ('CASE', 48, 35, '선물 겹치면 그 자리에서 솔직하게. 기억할게요', 0, DATE_ADD(DATE_ADD(@lw, INTERVAL 4200 MINUTE), INTERVAL 35 MINUTE)),
  ('CASE', 49, 39, '축가 하루 전 취소는 진짜 마음 아프겠다', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 5400 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 336 MINUTE)),
  ('CASE', 49, 4, '근데 결혼식 사흘 전 신부 측이 바꾸자고 하면 신랑은 거절 못 할 듯', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 5400 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 672 MINUTE)),
  ('CASE', 49, 23, '레슨 받는 거 3주 전에 알았으면 좀 더 빨리 말해 줬어야', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 5400 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1008 MINUTE)),
  ('CASE', 49, 14, '원고도 결혼식에 안 간 건 좀 아쉽다', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 5400 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1344 MINUTE)),
  ('CASE', 49, 10, '15만 원 화해 권고. 배심원 다수랑 같음', 0, DATE_ADD(DATE_ADD(@lw, INTERVAL 5400 MINUTE), INTERVAL 9 MINUTE)),
  ('CASE', 49, 26, '언젠가 그 노래 들을 수 있길', 0, DATE_ADD(DATE_ADD(@lw, INTERVAL 5400 MINUTE), INTERVAL 35 MINUTE)),
  ('CASE', 50, 8, '이거 우리 집 얘기라서 읽다가 멈췄어요', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 5520 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 336 MINUTE)),
  ('CASE', 50, 24, '형 측 3라운드 "자랑이 아니라 변명에 가까웠다" 여기서 눈물 날 뻔', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 5520 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 672 MINUTE)),
  ('CASE', 50, 38, '돈 vs 시간 비교 자체가 의미 없다는 결론이 맞는 듯', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 5520 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1008 MINUTE)),
  ('CASE', 50, 35, '형이 한 달에 한 번 내려가겠다고 한 거 진짜 큰 결심이다', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 5520 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1344 MINUTE)),
  ('CASE', 50, 29, '화해 권고 판결 예상대로. 판결문이 따뜻하네요', 0, DATE_ADD(DATE_ADD(@lw, INTERVAL 5520 MINUTE), INTERVAL 9 MINUTE)),
  ('CASE', 50, 19, '부모님 모시고 가족 식사 미션 좋다', 0, DATE_ADD(DATE_ADD(@lw, INTERVAL 5520 MINUTE), INTERVAL 35 MINUTE)),
  ('CASE', 51, 23, '"머리에 저작권 있어?" ㅋㅋㅋㅋ 이 말이 재판의 시작이었네', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 6540 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 336 MINUTE)),
  ('CASE', 51, 17, '같은 팀이면 진짜 매일 쌍둥이 소리 들을 텐데 그건 좀 힘들 듯', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 6540 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 672 MINUTE)),
  ('CASE', 51, 8, '피고 최종변론 "머리 모양에는 주인이 없지만 친구 마음에는 주인이 있다" 이거 누가 썼냐', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 6540 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1008 MINUTE)),
  ('CASE', 51, 36, '이건 피고 승 확실', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 6540 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1344 MINUTE)),
  ('CASE', 51, 10, '피고 승이지만 둘이 같이 미용실 가는 결말 훈훈', 0, DATE_ADD(DATE_ADD(@lw, INTERVAL 6540 MINUTE), INTERVAL 9 MINUTE)),
  ('CASE', 51, 34, '저작권 없음 판결 공식화 ㅋㅋ', 0, DATE_ADD(DATE_ADD(@lw, INTERVAL 6540 MINUTE), INTERVAL 35 MINUTE)),
  ('CASE', 52, 5, '이거 우리 팀 얘기인 줄... 조용히 고쳐줬다가 평가 때 말하는 거 진짜 애매함', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 6900 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 280 MINUTE)),
  ('CASE', 52, 14, '팀장이 구체적으로 말하라고 했다는 게 피고한테 큰 변수네요', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 6900 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 560 MINUTE)),
  ('CASE', 52, 30, '원고 측 "검토를 도왔다 vs 제가 수치를 고쳤다" 같은 사실 다른 말 이 비교 좋았다', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 6900 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 840 MINUTE)),
  ('CASE', 52, 33, '피고가 회의 끝나고 바로 사과 메시지 보낸 거 보면 악의는 없었던 듯', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 6900 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1120 MINUTE)),
  ('CASE', 52, 39, '저는 화해 권고에 한 표. 둘 다 악의는 없어 보임', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 6900 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1400 MINUTE)),
  ('CASE', 52, 26, '화해 권고 예상했어요. "그때그때 공유하기" 규칙 우리 팀도 도입하고 싶다', 0, DATE_ADD(DATE_ADD(@lw, INTERVAL 6900 MINUTE), INTERVAL 9 MINUTE)),
  ('CASE', 52, 24, '판결문이 피고 걱정(아무도 안 도와주게 될까 봐)까지 짚어준 거 좋네요', 0, DATE_ADD(DATE_ADD(@lw, INTERVAL 6900 MINUTE), INTERVAL 35 MINUTE)),
  ('CASE', 53, 6, '자매 사이에 이 정도는... 근데 1년 동안 말없이 낸 언니 마음도 이해됨', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 7050 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 336 MINUTE)),
  ('CASE', 53, 13, '"그냥 써"의 유효기간이 쟁점이라니 ㅋㅋ 재밌다', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 7050 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 672 MINUTE)),
  ('CASE', 53, 41, '취업하면 먼저 내겠다고 하는 게 센스', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 7050 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1008 MINUTE)),
  ('CASE', 53, 4, '부모님 몫을 둘이 나누자는 피고 제안 좋다', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 7050 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1344 MINUTE)),
  ('CASE', 53, 34, '과거는 선물, 미래는 반반. 깔끔한 판결', 0, DATE_ADD(DATE_ADD(@lw, INTERVAL 7050 MINUTE), INTERVAL 9 MINUTE)),
  ('CASE', 53, 33, '"그냥 써"는 사정이 바뀌면 끝난다. 기억해야지', 0, DATE_ADD(DATE_ADD(@lw, INTERVAL 7050 MINUTE), INTERVAL 35 MINUTE)),
  ('CASE', 54, 17, '향수 먼저 뜯고 스피커 나중에 열었다는 디테일이 너무 슬프다 ㅋㅋ', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 8100 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 336 MINUTE)),
  ('CASE', 54, 22, '개인 자유 맞는데 같은 날 같은 자리는 좀...', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 8100 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 672 MINUTE)),
  ('CASE', 54, 15, '피고가 "다른 날 따로 줬을 것" 이라고 하는 순간 다들 납득했을 듯', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 8100 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1008 MINUTE)),
  ('CASE', 54, 39, '선물 크기 비교는 주는 사람들끼리 한다는 말 공감', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 8100 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1344 MINUTE)),
  ('CASE', 54, 41, '민심은 원고였는데 판사는 피고. 개인 자유 쪽으로 본 듯', 0, DATE_ADD(DATE_ADD(@lw, INTERVAL 8100 MINUTE), INTERVAL 9 MINUTE)),
  ('CASE', 54, 23, '"다음부터 다른 날" 미션이 결국 정답', 0, DATE_ADD(DATE_ADD(@lw, INTERVAL 8100 MINUTE), INTERVAL 35 MINUTE)),
  ('CASE', 55, 29, '식물 맡기는 거 진짜 부담된다... 나라면 안 맡음 ㅋㅋ', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 8400 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 336 MINUTE)),
  ('CASE', 55, 36, '사진 찍어 둔 피고 꼼꼼하다', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 8400 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 672 MINUTE)),
  ('CASE', 55, 7, '남향 거실 + 닷새면 몬스테라 힘들었을 듯', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 8400 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1008 MINUTE)),
  ('CASE', 55, 33, '같이 화원 가자는 피고 최종변론 따뜻하다', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 8400 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1344 MINUTE)),
  ('CASE', 55, 30, '무상수치인은 자기 물건만큼만. 처음 배웠네요', 0, DATE_ADD(DATE_ADD(@lw, INTERVAL 8400 MINUTE), INTERVAL 9 MINUTE)),
  ('CASE', 55, 9, '작은 몬스테라 같이 고르는 결말 좋다', 0, DATE_ADD(DATE_ADD(@lw, INTERVAL 8400 MINUTE), INTERVAL 35 MINUTE)),
  ('CASE', 56, 6, '"솔직히 좀 짰어" ㅋㅋㅋ 이건 맞는 말인데 하면 안 되는 말', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 8580 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 336 MINUTE)),
  ('CASE', 56, 8, '설거지까지 도왔으면 저는 피고 편', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 8580 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 672 MINUTE)),
  ('CASE', 56, 5, '근데 친구 다섯 명 중에 혼자만 안 먹으면 티 나긴 하지', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 8580 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1008 MINUTE)),
  ('CASE', 56, 36, '원고 측 최종변론 듣고 좀 훈훈해짐', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 8580 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1344 MINUTE)),
  ('CASE', 56, 16, '배심원은 화해가 많았는데 판사는 피고 승. 판결문 읽어보니 납득', 0, DATE_ADD(DATE_ADD(@lw, INTERVAL 8580 MINUTE), INTERVAL 9 MINUTE)),
  ('CASE', 56, 30, '"억지로 먹는 것과 거짓말 둘 다 성의가 아니다" 좋은 말', 0, DATE_ADD(DATE_ADD(@lw, INTERVAL 8580 MINUTE), INTERVAL 35 MINUTE)),
  ('CASE', 57, 24, '한우를 먹었다고...? 냉장고에 넣어 두면 되잖아요 ㅋㅋㅋ', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 9660 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 280 MINUTE)),
  ('CASE', 57, 11, '근데 먼저 연락하고 돈 보낸 건 정직하긴 함', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 9660 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 560 MINUTE)),
  ('CASE', 57, 41, '원고 측 사무관리 조문 활용 좋았다. "가장 이익이 되는 방법은 냉장고"', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 9660 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 840 MINUTE)),
  ('CASE', 57, 18, '8만 원 vs 9만 원 차이 나온 게 은근 중요했던 듯', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 9660 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1120 MINUTE)),
  ('CASE', 57, 9, '이건 원고 승 아니면 화해 같은데 박빙이다', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 9660 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1400 MINUTE)),
  ('CASE', 57, 37, '판사는 원고 손. 민심도 원고가 살짝 앞섰네요', 0, DATE_ADD(DATE_ADD(@lw, INTERVAL 9660 MINUTE), INTERVAL 9 MINUTE)),
  ('CASE', 57, 28, '과일 바구니 미션 따뜻하다', 0, DATE_ADD(DATE_ADD(@lw, INTERVAL 9660 MINUTE), INTERVAL 35 MINUTE)),
  ('CASE', 58, 13, '석 달에 41건이면 이건 일주일에 세 번 넘게 연락 온 거네요', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 9900 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 280 MINUTE)),
  ('CASE', 58, 41, '진짜 문제는 팀장. "모르면 전임자한테 물어봐"는 회사가 할 일을 떠넘긴 거', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 9900 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 560 MINUTE)),
  ('CASE', 58, 34, '원고 측 2라운드에서 화살을 회사로 돌린 거 좋았음', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 9900 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 840 MINUTE)),
  ('CASE', 58, 15, '피고도 불쌍함. 인수인계 빠진 거 들고 거래처 앞에 서야 하니까', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 9900 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1120 MINUTE)),
  ('CASE', 58, 14, '마지막에 둘이 같은 결론 내서 보기 좋았다', 0, DATE_ADD(DATE_ADD(DATE_SUB(DATE_ADD(@lw, INTERVAL 9900 MINUTE), INTERVAL 1800 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1400 MINUTE)),
  ('CASE', 58, 6, '"끝을 정하는 것이 모두를 위한 일" 명언', 0, DATE_ADD(DATE_ADD(@lw, INTERVAL 9900 MINUTE), INTERVAL 9 MINUTE)),
  ('CASE', 58, 27, '판결문에 회사 책임 짚은 거 속 시원', 0, DATE_ADD(DATE_ADD(@lw, INTERVAL 9900 MINUTE), INTERVAL 35 MINUTE)),
  ('CASE', 59, 6, '와 이건 진짜 세대 차이 재판이다. 저는 AI한테 묻는 게 친구한테 묻는 것보다 낫다고 봄', 0, DATE_ADD(DATE_ADD(DATE_SUB(NOW(), INTERVAL 1740 MINUTE), INTERVAL 75 MINUTE), INTERVAL 498 MINUTE)),
  ('CASE', 59, 38, '근데 이 재판소도 AI한테 묻는 거잖아요 ㅋㅋㅋㅋ', 0, DATE_ADD(DATE_ADD(DATE_SUB(NOW(), INTERVAL 1740 MINUTE), INTERVAL 75 MINUTE), INTERVAL 664 MINUTE)),
  ('CASE', 59, 20, '이름이랑 프사 안 가린 건 피고도 인정했으니까 그 부분은 원고 승 같음', 0, DATE_ADD(DATE_ADD(DATE_SUB(NOW(), INTERVAL 1740 MINUTE), INTERVAL 75 MINUTE), INTERVAL 830 MINUTE)),
  ('CASE', 59, 40, '피고 측 3라운드 "이기려고가 아니라 확인하려고" 이거 좀 울컥함', 0, DATE_ADD(DATE_ADD(DATE_SUB(NOW(), INTERVAL 1740 MINUTE), INTERVAL 75 MINUTE), INTERVAL 996 MINUTE)),
  ('CASE', 59, 21, '원고 측 "일기에는 캡처가 안 들어간다" 반박 날카롭다', 0, DATE_ADD(DATE_ADD(DATE_SUB(NOW(), INTERVAL 1740 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1162 MINUTE)),
  ('CASE', 59, 34, '지금 원고 피고 거의 반반이네요. 박빙이라 마감 전에 다들 신중하게 투표하시길', 0, DATE_ADD(DATE_ADD(DATE_SUB(NOW(), INTERVAL 1740 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1328 MINUTE)),
  ('CASE', 59, 7, '마감 7시간 남았는데 판사가 어떻게 볼지 궁금하다', 0, DATE_SUB(NOW(), INTERVAL 3 MINUTE)),
  ('CASE', 60, 34, '15분이면 저는 치웁니다... 근데 바닥에 던졌으면 얘기가 달랐을 듯', 0, DATE_ADD(DATE_ADD(DATE_SUB(NOW(), INTERVAL 1380 MINUTE), INTERVAL 75 MINUTE), INTERVAL 390 MINUTE)),
  ('CASE', 60, 9, '피고가 수건을 개어서 올려둔 디테일 때문에 피고 쪽으로 기울었어요', 0, DATE_ADD(DATE_ADD(DATE_SUB(NOW(), INTERVAL 1380 MINUTE), INTERVAL 75 MINUTE), INTERVAL 520 MINUTE)),
  ('CASE', 60, 16, '원고 측 2라운드에서 "옆 사람에게 묻는 것과 주인을 찾는 것은 다르다" 이거 좀 셌다', 0, DATE_ADD(DATE_ADD(DATE_SUB(NOW(), INTERVAL 1380 MINUTE), INTERVAL 75 MINUTE), INTERVAL 650 MINUTE)),
  ('CASE', 60, 20, '안내문 앞부분 vs 뒷부분 싸움 ㅋㅋㅋ 둘 다 자기한테 유리한 데만 읽음', 0, DATE_ADD(DATE_ADD(DATE_SUB(NOW(), INTERVAL 1380 MINUTE), INTERVAL 75 MINUTE), INTERVAL 780 MINUTE)),
  ('CASE', 60, 24, '세트 휴식 15분은 진짜 길긴 함. 스트레칭을 벤치에서 하지', 0, DATE_ADD(DATE_ADD(DATE_SUB(NOW(), INTERVAL 1380 MINUTE), INTERVAL 75 MINUTE), INTERVAL 910 MINUTE)),
  ('CASE', 60, 5, '저 헬스장 직원인데 이런 거 하루에 세 번 봐요. 보통 직원 불러서 확인합니다', 0, DATE_ADD(DATE_ADD(DATE_SUB(NOW(), INTERVAL 1380 MINUTE), INTERVAL 75 MINUTE), INTERVAL 1040 MINUTE)),
  ('CASE', 60, 8, '지금 표 거의 반반인 것 같은데 박빙이면 맞히면 점수 많이 오르겠네요', 0, DATE_SUB(NOW(), INTERVAL 4 MINUTE)),
  ('CASE', 61, 35, '와 이거 진짜 회사 단톡방에서 봤던 싸움이다', 0, DATE_ADD(DATE_ADD(DATE_SUB(NOW(), INTERVAL 1080 MINUTE), INTERVAL 75 MINUTE), INTERVAL 325 MINUTE)),
  ('CASE', 61, 22, '상품권 비유 vs "쿠폰은 돈 주고 산 게 아니다" 반박 둘 다 그럴듯함', 0, DATE_ADD(DATE_ADD(DATE_SUB(NOW(), INTERVAL 1080 MINUTE), INTERVAL 75 MINUTE), INTERVAL 438 MINUTE)),
  ('CASE', 61, 17, '피고 측이 반반 제안한 순간 화해 쪽으로 기울었어요', 0, DATE_ADD(DATE_ADD(DATE_SUB(NOW(), INTERVAL 1080 MINUTE), INTERVAL 75 MINUTE), INTERVAL 550 MINUTE)),
  ('CASE', 61, 25, '저는 쿠폰 주인 편. 등급 올리는 것도 다 돈 쓴 거임', 0, DATE_ADD(DATE_ADD(DATE_SUB(NOW(), INTERVAL 1080 MINUTE), INTERVAL 75 MINUTE), INTERVAL 663 MINUTE)),
  ('CASE', 61, 38, '이거 지금 완전 삼파전이네요 ㅋㅋ 다수 의견 맞히기 어렵겠다', 0, DATE_ADD(DATE_ADD(DATE_SUB(NOW(), INTERVAL 1080 MINUTE), INTERVAL 75 MINUTE), INTERVAL 775 MINUTE)),
  ('CASE', 61, 27, '2만 7,500원 계산 깔끔해서 좋음', 0, DATE_SUB(NOW(), INTERVAL 5 MINUTE)),
  ('CASE', 62, 30, '도어캠 사생활 영역 기능 있는 줄 처음 알았어요', 0, DATE_ADD(DATE_ADD(DATE_SUB(NOW(), INTERVAL 840 MINUTE), INTERVAL 75 MINUTE), INTERVAL 247 MINUTE)),
  ('CASE', 62, 36, '혼자 사는 입장에선 옆집 카메라에 출입 다 찍히는 거 진짜 무섭습니다', 0, DATE_ADD(DATE_ADD(DATE_SUB(NOW(), INTERVAL 840 MINUTE), INTERVAL 75 MINUTE), INTERVAL 333 MINUTE)),
  ('CASE', 62, 15, '원고 측 3라운드에서 대안 제시한 게 결정적이었다', 0, DATE_ADD(DATE_ADD(DATE_SUB(NOW(), INTERVAL 840 MINUTE), INTERVAL 75 MINUTE), INTERVAL 418 MINUTE)),
  ('CASE', 62, 5, '피고가 녹음 기능까지 짚은 거 디테일 좋다', 0, DATE_ADD(DATE_ADD(DATE_SUB(NOW(), INTERVAL 840 MINUTE), INTERVAL 75 MINUTE), INTERVAL 504 MINUTE)),
  ('CASE', 62, 20, '이건 화해 권고로 갈 듯. 근데 피고 승도 많네', 0, DATE_ADD(DATE_ADD(DATE_SUB(NOW(), INTERVAL 840 MINUTE), INTERVAL 75 MINUTE), INTERVAL 589 MINUTE)),
  ('CASE', 62, 21, '방금 들어왔는데 투표 아직 30시간 남았네요. 다들 변론 다 보고 투표하세요', 0, DATE_SUB(NOW(), INTERVAL 6 MINUTE)),
  ('BOARD', 1, 7, '부먹파는 웁니다', 0, DATE_ADD(@lw, INTERVAL 50 HOUR)),
  ('BOARD', 3, 21, '판사는 진술서의 구체적인 사실을 중요하게 보는 것 같아요', 0, DATE_ADD(@lw, INTERVAL 125 HOUR));
INSERT INTO qna (member_id, title, content, answer, answered_by, status, created_at, answered_at) VALUES
  (4, '피고가 초대 링크를 못 받았대요', '카톡으로 보냈는데 만료됐다고 나옵니다.', '초대 링크는 접수 후 24시간 동안 유효합니다. 만료되면 AI 국선변호인이 배정되어 재판이 이어집니다.', 1, 'DONE', DATE_SUB(@lw, INTERVAL 2 DAY), DATE_SUB(@lw, INTERVAL 1 DAY)),
  (9, '판결에 이의가 있으면 어떻게 하나요?', '항소 기능이 있다고 들었는데 어디서 하나요?', NULL, NULL, 'WAITING', DATE_ADD(@lw, INTERVAL 4 DAY), NULL);
INSERT INTO report (reporter_id, target_type, target_id, reason, status, created_at) VALUES
  (12, 'BOARD', 2, '사건과 무관한 홍보 링크가 있었습니다', 'PENDING', DATE_ADD(@lw, INTERVAL 4 DAY));

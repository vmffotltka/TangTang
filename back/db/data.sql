-- =====================================================================
-- 사소한 분쟁 재판소 - 시연용 초기 데이터
--   schema.sql 다음에 실행: mysql -u ssafy -p court < db/data.sql
--   계정: admin@court.kr / admin1234 (관리자), user01@court.kr ~ user40@court.kr / pass1234
--   날짜는 적재한 날 기준 상대값 - 지난주(월~일)에 선고된 사건이 있어 주간 판례집 Job 을 바로 돌려 볼 수 있습니다.
--   배심원 Elo · 판례 벡터 · 일치율은 비워 두었습니다. 랭킹 정산 Job(rankingJob) 이 채웁니다.
-- 이 파일은 생성기로 만든 시연 데이터입니다. 실제 인물 · 사건과 관계없습니다.
-- =====================================================================
USE court;
SET NAMES utf8mb4;
SET FOREIGN_KEY_CHECKS = 0;
TRUNCATE TABLE llm_call_log; TRUNCATE TABLE batch_log; TRUNCATE TABLE report; TRUNCATE TABLE qna; TRUNCATE TABLE comment;
TRUNCATE TABLE board; TRUNCATE TABLE notice; TRUNCATE TABLE weekly_report; TRUNCATE TABLE news_source; TRUNCATE TABLE elo_history;
TRUNCATE TABLE precedent_idf; TRUNCATE TABLE precedent_vector; TRUNCATE TABLE match_stats; TRUNCATE TABLE appeal; TRUNCATE TABLE verdict;
TRUNCATE TABLE reaction; TRUNCATE TABLE jury_vote; TRUNCATE TABLE argument; TRUNCATE TABLE statement_item; TRUNCATE TABLE statement;
TRUNCATE TABLE consult_message; TRUNCATE TABLE trial_case; TRUNCATE TABLE member;
SET FOREIGN_KEY_CHECKS = 1;

-- 지난주 월요일 00:00
SET @lw = TIMESTAMP(DATE_SUB(CURDATE(), INTERVAL WEEKDAY(CURDATE()) + 7 DAY));

-- 회원 (관리자 1 + 배심원 40)
INSERT INTO member (member_id, email, password, nickname, role, created_at) VALUES
  (1, 'admin@court.kr', '$2a$10$Z5xijr.Ok1246QF7ihwHSuIrkOyn8tfqosbLiZ27u2oiihCZ4YQdy', '재판소관리자', 'ADMIN', DATE_SUB(@lw, INTERVAL 40 DAY)),
  (2, 'user01@court.kr', '$2a$10$GRkZPtxFxuvDEFRtZHOBOOpv4ZzaTjmxZA3H0M088DihgxdaVjsI.', '깻잎논쟁러', 'USER', DATE_SUB(@lw, INTERVAL 60 DAY)),
  (3, 'user02@court.kr', '$2a$10$GRkZPtxFxuvDEFRtZHOBOOpv4ZzaTjmxZA3H0M088DihgxdaVjsI.', '탕수육찍먹파', 'USER', DATE_SUB(@lw, INTERVAL 59 DAY)),
  (4, 'user03@court.kr', '$2a$10$GRkZPtxFxuvDEFRtZHOBOOpv4ZzaTjmxZA3H0M088DihgxdaVjsI.', '민트초코수호자', 'USER', DATE_SUB(@lw, INTERVAL 58 DAY)),
  (5, 'user04@court.kr', '$2a$10$GRkZPtxFxuvDEFRtZHOBOOpv4ZzaTjmxZA3H0M088DihgxdaVjsI.', '정시퇴근요정', 'USER', DATE_SUB(@lw, INTERVAL 57 DAY)),
  (6, 'user05@court.kr', '$2a$10$GRkZPtxFxuvDEFRtZHOBOOpv4ZzaTjmxZA3H0M088DihgxdaVjsI.', '더치페이장인', 'USER', DATE_SUB(@lw, INTERVAL 56 DAY)),
  (7, 'user06@court.kr', '$2a$10$GRkZPtxFxuvDEFRtZHOBOOpv4ZzaTjmxZA3H0M088DihgxdaVjsI.', '양말뒤집개', 'USER', DATE_SUB(@lw, INTERVAL 55 DAY)),
  (8, 'user07@court.kr', '$2a$10$GRkZPtxFxuvDEFRtZHOBOOpv4ZzaTjmxZA3H0M088DihgxdaVjsI.', '카톡읽씹금지', 'USER', DATE_SUB(@lw, INTERVAL 54 DAY)),
  (9, 'user08@court.kr', '$2a$10$GRkZPtxFxuvDEFRtZHOBOOpv4ZzaTjmxZA3H0M088DihgxdaVjsI.', '배달팁감별사', 'USER', DATE_SUB(@lw, INTERVAL 53 DAY)),
  (10, 'user09@court.kr', '$2a$10$GRkZPtxFxuvDEFRtZHOBOOpv4ZzaTjmxZA3H0M088DihgxdaVjsI.', '층간소음연구가', 'USER', DATE_SUB(@lw, INTERVAL 52 DAY)),
  (11, 'user10@court.kr', '$2a$10$GRkZPtxFxuvDEFRtZHOBOOpv4ZzaTjmxZA3H0M088DihgxdaVjsI.', '우산반납러', 'USER', DATE_SUB(@lw, INTERVAL 51 DAY)),
  (12, 'user11@court.kr', '$2a$10$GRkZPtxFxuvDEFRtZHOBOOpv4ZzaTjmxZA3H0M088DihgxdaVjsI.', '냉장고정리왕', 'USER', DATE_SUB(@lw, INTERVAL 50 DAY)),
  (13, 'user12@court.kr', '$2a$10$GRkZPtxFxuvDEFRtZHOBOOpv4ZzaTjmxZA3H0M088DihgxdaVjsI.', '주말늦잠러', 'USER', DATE_SUB(@lw, INTERVAL 49 DAY)),
  (14, 'user13@court.kr', '$2a$10$GRkZPtxFxuvDEFRtZHOBOOpv4ZzaTjmxZA3H0M088DihgxdaVjsI.', '단톡방관찰자', 'USER', DATE_SUB(@lw, INTERVAL 48 DAY)),
  (15, 'user14@court.kr', '$2a$10$GRkZPtxFxuvDEFRtZHOBOOpv4ZzaTjmxZA3H0M088DihgxdaVjsI.', '분리수거반장', 'USER', DATE_SUB(@lw, INTERVAL 47 DAY)),
  (16, 'user15@court.kr', '$2a$10$GRkZPtxFxuvDEFRtZHOBOOpv4ZzaTjmxZA3H0M088DihgxdaVjsI.', '택배지킴이', 'USER', DATE_SUB(@lw, INTERVAL 46 DAY)),
  (17, 'user16@court.kr', '$2a$10$GRkZPtxFxuvDEFRtZHOBOOpv4ZzaTjmxZA3H0M088DihgxdaVjsI.', '라면물조절사', 'USER', DATE_SUB(@lw, INTERVAL 45 DAY)),
  (18, 'user17@court.kr', '$2a$10$GRkZPtxFxuvDEFRtZHOBOOpv4ZzaTjmxZA3H0M088DihgxdaVjsI.', '에어컨27도파', 'USER', DATE_SUB(@lw, INTERVAL 44 DAY)),
  (19, 'user18@court.kr', '$2a$10$GRkZPtxFxuvDEFRtZHOBOOpv4ZzaTjmxZA3H0M088DihgxdaVjsI.', '엘리베이터매너', 'USER', DATE_SUB(@lw, INTERVAL 43 DAY)),
  (20, 'user19@court.kr', '$2a$10$GRkZPtxFxuvDEFRtZHOBOOpv4ZzaTjmxZA3H0M088DihgxdaVjsI.', '생일챙김러', 'USER', DATE_SUB(@lw, INTERVAL 42 DAY)),
  (21, 'user20@court.kr', '$2a$10$GRkZPtxFxuvDEFRtZHOBOOpv4ZzaTjmxZA3H0M088DihgxdaVjsI.', '소소한판사', 'USER', DATE_SUB(@lw, INTERVAL 41 DAY)),
  (22, 'user21@court.kr', '$2a$10$GRkZPtxFxuvDEFRtZHOBOOpv4ZzaTjmxZA3H0M088DihgxdaVjsI.', '반반치킨러', 'USER', DATE_SUB(@lw, INTERVAL 40 DAY)),
  (23, 'user22@court.kr', '$2a$10$GRkZPtxFxuvDEFRtZHOBOOpv4ZzaTjmxZA3H0M088DihgxdaVjsI.', '우유먼저파', 'USER', DATE_SUB(@lw, INTERVAL 39 DAY)),
  (24, 'user23@court.kr', '$2a$10$GRkZPtxFxuvDEFRtZHOBOOpv4ZzaTjmxZA3H0M088DihgxdaVjsI.', '주차선수호', 'USER', DATE_SUB(@lw, INTERVAL 38 DAY)),
  (25, 'user24@court.kr', '$2a$10$GRkZPtxFxuvDEFRtZHOBOOpv4ZzaTjmxZA3H0M088DihgxdaVjsI.', '조용한방청객', 'USER', DATE_SUB(@lw, INTERVAL 37 DAY)),
  (26, 'user25@court.kr', '$2a$10$GRkZPtxFxuvDEFRtZHOBOOpv4ZzaTjmxZA3H0M088DihgxdaVjsI.', '공정한한표', 'USER', DATE_SUB(@lw, INTERVAL 36 DAY)),
  (27, 'user26@court.kr', '$2a$10$GRkZPtxFxuvDEFRtZHOBOOpv4ZzaTjmxZA3H0M088DihgxdaVjsI.', '커피셔틀', 'USER', DATE_SUB(@lw, INTERVAL 35 DAY)),
  (28, 'user27@court.kr', '$2a$10$GRkZPtxFxuvDEFRtZHOBOOpv4ZzaTjmxZA3H0M088DihgxdaVjsI.', '기차창가석', 'USER', DATE_SUB(@lw, INTERVAL 34 DAY)),
  (29, 'user28@court.kr', '$2a$10$GRkZPtxFxuvDEFRtZHOBOOpv4ZzaTjmxZA3H0M088DihgxdaVjsI.', '답장빠른편', 'USER', DATE_SUB(@lw, INTERVAL 33 DAY)),
  (30, 'user29@court.kr', '$2a$10$GRkZPtxFxuvDEFRtZHOBOOpv4ZzaTjmxZA3H0M088DihgxdaVjsI.', '회식불참러', 'USER', DATE_SUB(@lw, INTERVAL 32 DAY)),
  (31, 'user30@court.kr', '$2a$10$GRkZPtxFxuvDEFRtZHOBOOpv4ZzaTjmxZA3H0M088DihgxdaVjsI.', '물티슈챙김', 'USER', DATE_SUB(@lw, INTERVAL 31 DAY)),
  (32, 'user31@court.kr', '$2a$10$GRkZPtxFxuvDEFRtZHOBOOpv4ZzaTjmxZA3H0M088DihgxdaVjsI.', '신발정리왕', 'USER', DATE_SUB(@lw, INTERVAL 30 DAY)),
  (33, 'user32@court.kr', '$2a$10$GRkZPtxFxuvDEFRtZHOBOOpv4ZzaTjmxZA3H0M088DihgxdaVjsI.', '휴지심교체', 'USER', DATE_SUB(@lw, INTERVAL 29 DAY)),
  (34, 'user33@court.kr', '$2a$10$GRkZPtxFxuvDEFRtZHOBOOpv4ZzaTjmxZA3H0M088DihgxdaVjsI.', '장바구니파', 'USER', DATE_SUB(@lw, INTERVAL 28 DAY)),
  (35, 'user34@court.kr', '$2a$10$GRkZPtxFxuvDEFRtZHOBOOpv4ZzaTjmxZA3H0M088DihgxdaVjsI.', '알람다섯개', 'USER', DATE_SUB(@lw, INTERVAL 27 DAY)),
  (36, 'user35@court.kr', '$2a$10$GRkZPtxFxuvDEFRtZHOBOOpv4ZzaTjmxZA3H0M088DihgxdaVjsI.', '월요병환자', 'USER', DATE_SUB(@lw, INTERVAL 26 DAY)),
  (37, 'user36@court.kr', '$2a$10$GRkZPtxFxuvDEFRtZHOBOOpv4ZzaTjmxZA3H0M088DihgxdaVjsI.', '동네고양이', 'USER', DATE_SUB(@lw, INTERVAL 25 DAY)),
  (38, 'user37@court.kr', '$2a$10$GRkZPtxFxuvDEFRtZHOBOOpv4ZzaTjmxZA3H0M088DihgxdaVjsI.', '버스앞자리', 'USER', DATE_SUB(@lw, INTERVAL 24 DAY)),
  (39, 'user38@court.kr', '$2a$10$GRkZPtxFxuvDEFRtZHOBOOpv4ZzaTjmxZA3H0M088DihgxdaVjsI.', '계란반숙파', 'USER', DATE_SUB(@lw, INTERVAL 23 DAY)),
  (40, 'user39@court.kr', '$2a$10$GRkZPtxFxuvDEFRtZHOBOOpv4ZzaTjmxZA3H0M088DihgxdaVjsI.', '조별과제장', 'USER', DATE_SUB(@lw, INTERVAL 22 DAY)),
  (41, 'user40@court.kr', '$2a$10$GRkZPtxFxuvDEFRtZHOBOOpv4ZzaTjmxZA3H0M088DihgxdaVjsI.', '평화주의자', 'USER', DATE_SUB(@lw, INTERVAL 21 DAY));

-- 사건 (선고 16 · 심리 중 3 · 변론 중 1 · 상담 중 1 · 접수 1)
INSERT INTO trial_case (case_id, case_no, title, category, summary, type, status, plaintiff_id, defendant_id, invite_code, response_deadline, vote_deadline,
  current_round, up_count, down_count, wilson_score, view_count, source_news_id, recess_count, blinded, sentenced_at, created_at) VALUES
  (1, CONCAT(YEAR(DATE_SUB(DATE_ADD(@lw, INTERVAL 18 HOUR), INTERVAL 50 HOUR)), '가소', 1), '친구 생일 선물, 받은 만큼 돌려줘야 하나', '친구', '원고는 피고 생일에 5만 원 상당의 향수를 선물했으나 피고는 원고 생일에 1만 원 기프티콘을 보냈다.', 'PRIVATE', 'SENTENCED', 32, 29, NULL, NULL, DATE_SUB(DATE_ADD(@lw, INTERVAL 18 HOUR), INTERVAL 1 HOUR), 3, 41, 6, 0, 201, NULL, 0, 0, DATE_ADD(@lw, INTERVAL 18 HOUR), DATE_SUB(DATE_ADD(@lw, INTERVAL 18 HOUR), INTERVAL 50 HOUR)),
  (2, CONCAT(YEAR(DATE_SUB(DATE_ADD(@lw, INTERVAL 42 HOUR), INTERVAL 50 HOUR)), '가소', 2), '탕수육 소스, 묻지도 않고 부어 버린 동기', '음식', '회식 자리에서 피고가 원고에게 묻지 않고 탕수육 전체에 소스를 부어 원고가 먹지 못했다.', 'PRIVATE', 'SENTENCED', 38, 19, NULL, NULL, DATE_SUB(DATE_ADD(@lw, INTERVAL 42 HOUR), INTERVAL 1 HOUR), 3, 77, 9, 0, 345, NULL, 0, 0, DATE_ADD(@lw, INTERVAL 42 HOUR), DATE_SUB(DATE_ADD(@lw, INTERVAL 42 HOUR), INTERVAL 50 HOUR)),
  (3, CONCAT(YEAR(DATE_SUB(DATE_ADD(@lw, INTERVAL 42 HOUR), INTERVAL 50 HOUR)), '가소', 3), '퇴근 10분 전 업무 지시, 받아야 하나', '직장', '피고(팀장)가 퇴근 10분 전에 다음 날 오전까지의 보고서 수정을 지시해 원고가 1시간 늦게 퇴근했다.', 'PRIVATE', 'SENTENCED', 27, 15, NULL, NULL, DATE_SUB(DATE_ADD(@lw, INTERVAL 42 HOUR), INTERVAL 1 HOUR), 3, 63, 5, 0, 289, NULL, 0, 0, DATE_ADD(@lw, INTERVAL 42 HOUR), DATE_SUB(DATE_ADD(@lw, INTERVAL 42 HOUR), INTERVAL 50 HOUR)),
  (4, CONCAT(YEAR(DATE_SUB(DATE_ADD(@lw, INTERVAL 66 HOUR), INTERVAL 50 HOUR)), '가소', 4), '더치페이 계산, 술 안 마신 사람도 똑같이?', '돈', '모임 회비를 1/N로 나누자 술을 마시지 않은 원고가 술값을 빼 달라고 요구했다.', 'PRIVATE', 'SENTENCED', 3, 24, NULL, NULL, DATE_SUB(DATE_ADD(@lw, INTERVAL 66 HOUR), INTERVAL 1 HOUR), 3, 58, 7, 0, 269, NULL, 0, 0, DATE_ADD(@lw, INTERVAL 66 HOUR), DATE_SUB(DATE_ADD(@lw, INTERVAL 66 HOUR), INTERVAL 50 HOUR)),
  (5, CONCAT(YEAR(DATE_SUB(DATE_ADD(@lw, INTERVAL 66 HOUR), INTERVAL 50 HOUR)), '가소', 5), '층간소음, 밤 10시 세탁기는 괜찮나', '이웃', '아래층 원고가 위층 피고에게 밤 10시 이후 세탁기 사용을 자제해 달라고 요구했다.', 'PRIVATE', 'SENTENCED', 5, 26, NULL, NULL, DATE_SUB(DATE_ADD(@lw, INTERVAL 66 HOUR), INTERVAL 1 HOUR), 3, 49, 8, 0, 233, NULL, 0, 0, DATE_ADD(@lw, INTERVAL 66 HOUR), DATE_SUB(DATE_ADD(@lw, INTERVAL 66 HOUR), INTERVAL 50 HOUR)),
  (6, CONCAT(YEAR(DATE_SUB(DATE_ADD(@lw, INTERVAL 90 HOUR), INTERVAL 50 HOUR)), '가소', 6), '카톡 읽고 이틀 동안 답장 안 한 연인', '연애', '원고가 보낸 메시지를 피고가 읽고도 이틀간 답하지 않아 다툼이 생겼다.', 'PRIVATE', 'SENTENCED', 33, 23, NULL, NULL, DATE_SUB(DATE_ADD(@lw, INTERVAL 90 HOUR), INTERVAL 1 HOUR), 3, 88, 12, 0, 389, NULL, 0, 0, DATE_ADD(@lw, INTERVAL 90 HOUR), DATE_SUB(DATE_ADD(@lw, INTERVAL 90 HOUR), INTERVAL 50 HOUR)),
  (7, CONCAT(YEAR(DATE_SUB(DATE_ADD(@lw, INTERVAL 90 HOUR), INTERVAL 50 HOUR)), '가소', 7), '공용 냉장고 내 푸딩을 먹은 룸메이트', '생활', '피고가 공용 냉장고에 있던 원고의 푸딩을 이름표가 없다는 이유로 먹었다.', 'PRIVATE', 'SENTENCED', 35, 15, NULL, NULL, DATE_SUB(DATE_ADD(@lw, INTERVAL 90 HOUR), INTERVAL 1 HOUR), 3, 35, 3, 0, 177, NULL, 0, 0, DATE_ADD(@lw, INTERVAL 90 HOUR), DATE_SUB(DATE_ADD(@lw, INTERVAL 90 HOUR), INTERVAL 50 HOUR)),
  (8, CONCAT(YEAR(DATE_SUB(DATE_ADD(@lw, INTERVAL 114 HOUR), INTERVAL 50 HOUR)), '가소', 8), '부모님 용돈, 형제끼리 똑같이 내야 하나', '가족', '원고(형)는 매달 부모님 용돈을 똑같이 나누자고 하지만 피고(동생)는 소득 비율로 내자고 한다.', 'PRIVATE', 'SENTENCED', 16, 24, NULL, NULL, DATE_SUB(DATE_ADD(@lw, INTERVAL 114 HOUR), INTERVAL 1 HOUR), 3, 52, 4, 0, 245, NULL, 0, 0, DATE_ADD(@lw, INTERVAL 114 HOUR), DATE_SUB(DATE_ADD(@lw, INTERVAL 114 HOUR), INTERVAL 50 HOUR)),
  (9, CONCAT(YEAR(DATE_SUB(DATE_ADD(@lw, INTERVAL 114 HOUR), INTERVAL 50 HOUR)), '가소', 9), '빌려 간 우산, 비 그친 뒤 안 돌려준 동료', '직장', '피고가 원고의 장우산을 빌려 간 뒤 2주째 돌려주지 않고 있다.', 'PRIVATE', 'SENTENCED', 38, 23, NULL, NULL, DATE_SUB(DATE_ADD(@lw, INTERVAL 114 HOUR), INTERVAL 1 HOUR), 3, 66, 4, 0, 301, NULL, 0, 0, DATE_ADD(@lw, INTERVAL 114 HOUR), DATE_SUB(DATE_ADD(@lw, INTERVAL 114 HOUR), INTERVAL 50 HOUR)),
  (10, CONCAT(YEAR(DATE_SUB(DATE_ADD(@lw, INTERVAL 138 HOUR), INTERVAL 50 HOUR)), '가소', 10), '에어컨 온도, 18도 vs 27도', '생활', '사무실 에어컨 온도를 두고 더위를 타는 원고와 추위를 타는 피고가 다투었다.', 'PRIVATE', 'SENTENCED', 39, 33, NULL, NULL, DATE_SUB(DATE_ADD(@lw, INTERVAL 138 HOUR), INTERVAL 1 HOUR), 3, 92, 6, 0, 405, NULL, 0, 0, DATE_ADD(@lw, INTERVAL 138 HOUR), DATE_SUB(DATE_ADD(@lw, INTERVAL 138 HOUR), INTERVAL 50 HOUR)),
  (11, CONCAT(YEAR(DATE_SUB(DATE_ADD(@lw, INTERVAL 138 HOUR), INTERVAL 50 HOUR)), '가소', 11), '단톡방 투표 없이 정한 여행지', '친구', '피고가 단톡방에서 투표 없이 여행지를 정하고 숙소를 예약해 원고가 반발했다.', 'PRIVATE', 'SENTENCED', 22, 28, NULL, NULL, DATE_SUB(DATE_ADD(@lw, INTERVAL 138 HOUR), INTERVAL 1 HOUR), 3, 44, 7, 0, 213, NULL, 0, 0, DATE_ADD(@lw, INTERVAL 138 HOUR), DATE_SUB(DATE_ADD(@lw, INTERVAL 138 HOUR), INTERVAL 50 HOUR)),
  (12, CONCAT(YEAR(DATE_SUB(DATE_ADD(@lw, INTERVAL 162 HOUR), INTERVAL 50 HOUR)), '가소', 12), '배달 음식 마지막 한 조각의 주인', '음식', '함께 시킨 피자의 마지막 조각을 피고가 묻지 않고 먹어 다툼이 생겼다.', 'PRIVATE', 'SENTENCED', 33, 41, NULL, NULL, DATE_SUB(DATE_ADD(@lw, INTERVAL 162 HOUR), INTERVAL 1 HOUR), 3, 71, 10, 0, 321, NULL, 0, 0, DATE_ADD(@lw, INTERVAL 162 HOUR), DATE_SUB(DATE_ADD(@lw, INTERVAL 162 HOUR), INTERVAL 50 HOUR)),
  (13, CONCAT(YEAR(DATE_SUB(DATE_ADD(@lw, INTERVAL -102 HOUR), INTERVAL 50 HOUR)), '가소', 13), '중고 거래, 직거래 약속 30분 지각', '돈', '중고 거래 직거래에 피고가 30분 늦게 나타나 원고가 택시비를 요구했다.', 'PRIVATE', 'SENTENCED', 11, 39, NULL, NULL, DATE_SUB(DATE_ADD(@lw, INTERVAL -102 HOUR), INTERVAL 1 HOUR), 3, 33, 4, 0, 169, NULL, 0, 0, DATE_ADD(@lw, INTERVAL -102 HOUR), DATE_SUB(DATE_ADD(@lw, INTERVAL -102 HOUR), INTERVAL 50 HOUR)),
  (14, CONCAT(YEAR(DATE_SUB(DATE_ADD(@lw, INTERVAL -126 HOUR), INTERVAL 50 HOUR)), '가소', 14), '엘리베이터 잡아 두기, 몇 초까지 괜찮나', '이웃', '피고가 이삿짐을 옮기며 엘리베이터를 수시로 잡아 두어 원고가 출근에 늦었다.', 'PRIVATE', 'SENTENCED', 4, 31, NULL, NULL, DATE_SUB(DATE_ADD(@lw, INTERVAL -126 HOUR), INTERVAL 1 HOUR), 3, 27, 3, 0, 145, NULL, 0, 0, DATE_ADD(@lw, INTERVAL -126 HOUR), DATE_SUB(DATE_ADD(@lw, INTERVAL -126 HOUR), INTERVAL 50 HOUR)),
  (15, CONCAT(YEAR(DATE_SUB(DATE_ADD(@lw, INTERVAL -198 HOUR), INTERVAL 50 HOUR)), '가소', 15), '결혼식 축의금, 5만 원 vs 10만 원', '친구', '원고는 피고 결혼식에 10만 원을 냈는데 피고는 원고 결혼식에 5만 원을 냈다.', 'PRIVATE', 'SENTENCED', 7, 28, NULL, NULL, DATE_SUB(DATE_ADD(@lw, INTERVAL -198 HOUR), INTERVAL 1 HOUR), 3, 95, 14, 0, 417, NULL, 0, 0, DATE_ADD(@lw, INTERVAL -198 HOUR), DATE_SUB(DATE_ADD(@lw, INTERVAL -198 HOUR), INTERVAL 50 HOUR)),
  (16, CONCAT(YEAR(DATE_SUB(DATE_ADD(@lw, INTERVAL -270 HOUR), INTERVAL 50 HOUR)), '가소', 16), '헬스장 기구 독점, 휴대폰 보며 20분', '생활', '피고가 헬스장 벤치에서 휴대폰을 보며 오래 쉬어 원고가 기다렸다.', 'PRIVATE', 'SENTENCED', 29, 19, NULL, NULL, DATE_SUB(DATE_ADD(@lw, INTERVAL -270 HOUR), INTERVAL 1 HOUR), 3, 46, 5, 0, 221, NULL, 0, 0, DATE_ADD(@lw, INTERVAL -270 HOUR), DATE_SUB(DATE_ADD(@lw, INTERVAL -270 HOUR), INTERVAL 50 HOUR)),
  (17, CONCAT(YEAR(DATE_SUB(NOW(), INTERVAL 30 HOUR)), '가소', 17), '반려견 산책 중 다른 집 화단에 들어간 개', '이웃', '원고는 피고의 반려견이 화단 꽃을 밟았다며 보상을 요구했다.', 'PRIVATE', 'DELIBERATING', 22, 5, NULL, NULL, DATE_SUB(NOW(), INTERVAL 1 HOUR), 3, 22, 2, 0, 77, NULL, 0, 0, NULL, DATE_SUB(NOW(), INTERVAL 30 HOUR)),
  (18, CONCAT(YEAR(DATE_SUB(NOW(), INTERVAL 30 HOUR)), '가소', 18), '조별 과제 무임승차, 이름 빼도 되나', '직장', '원고는 과제에 거의 참여하지 않은 피고의 이름을 최종 보고서에서 빼려 한다.', 'PRIVATE', 'DELIBERATING', 3, 21, NULL, NULL, DATE_SUB(NOW(), INTERVAL 30 MINUTE), 3, 31, 3, 0, 104, NULL, 0, 0, NULL, DATE_SUB(NOW(), INTERVAL 30 HOUR)),
  (19, CONCAT(YEAR(DATE_SUB(NOW(), INTERVAL 30 HOUR)), '가소', 19), '전 애인에게 받은 선물, 돌려줘야 하나', '연애', '헤어진 뒤 원고가 피고에게 커플링을 돌려 달라고 요구했다.', 'PRIVATE', 'DELIBERATING', 39, 9, NULL, NULL, DATE_ADD(NOW(), INTERVAL 20 HOUR), 3, 54, 6, 0, 173, NULL, 0, 0, NULL, DATE_SUB(NOW(), INTERVAL 30 HOUR)),
  (20, CONCAT(YEAR(DATE_SUB(NOW(), INTERVAL 5 HOUR)), '가소', 20), '회사 탕비실 커피, 혼자 다 마신 신입', '직장', '원고는 탕비실 캡슐 커피를 하루 여섯 개씩 마시는 피고에게 자제를 요구했다.', 'PRIVATE', 'ARGUING', 39, 29, NULL, NULL, NULL, 1, 12, 1, 0, 40, NULL, 0, 0, NULL, DATE_SUB(NOW(), INTERVAL 5 HOUR)),
  (21, CONCAT(YEAR(DATE_SUB(NOW(), INTERVAL 30 HOUR)), '가소', 21), '빌려준 게임기, 석 달째 감감무소식', '친구', '원고는 피고에게 빌려준 게임기를 석 달째 돌려받지 못했다.', 'PRIVATE', 'CONSULTING', 29, 21, 'GAME0DEMO01', DATE_SUB(NOW(), INTERVAL 6 HOUR), NULL, 0, 5, 0, 0, 9, NULL, 0, 0, NULL, DATE_SUB(NOW(), INTERVAL 30 HOUR)),
  (22, CONCAT(YEAR(NOW()), '가소', 22), '아침마다 내 자리에 앉아 있는 옆 팀 동료', '직장', '원고 출근 전 피고가 원고 자리의 듀얼 모니터를 쓰고 있다.', 'PRIVATE', 'FILED', 2, NULL, 'DESKDEMO002', DATE_ADD(NOW(), INTERVAL 20 HOUR), NULL, 0, 2, 0, 0, 3, NULL, 0, 0, NULL, DATE_SUB(NOW(), INTERVAL 4 HOUR));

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
  (41, 21, 'P', 0, 1, DATE_ADD(DATE_SUB(NOW(), INTERVAL 30 HOUR), INTERVAL 1 HOUR), NULL, 0);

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
  (123, 41, 'FACT', 'WANT', '게임기와 함께 사과를 받고 싶다.', 2);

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
  (335, 19, 32, 'SETTLE', '반반 책임이라고 본다', 9, 0, 0, DATE_ADD(DATE_SUB(NOW(), INTERVAL 26 HOUR), INTERVAL 109 MINUTE));

INSERT INTO verdict (case_id, instance, ruling, order_text, reason, penalty, cited_precedents, public_stats, planner_trace, jury_result, jury_p, jury_d, jury_settle, is_matched, created_at) VALUES
  (1, 1, 'D', '피고는 원고에게 다음 만남에서 진심을 담은 손편지를 건넨다. 선물 금액의 차액을 지급할 의무는 없다.', '[{"issue":"선물에 반대급부 의무가 있는가","judgment":"선물은 증여의 성격을 가지며 같은 금액으로 답례할 법적 · 관습적 의무는 인정되지 않는다."},{"issue":"성의 표시가 부족했는가","judgment":"피고가 당일 가장 먼저 축하했고 형편이 어려웠던 사정을 고려하면 성의가 없었다고 보기 어렵다."}]', '피고는 손편지 한 장을 쓴다', '[]', '[]', '[{"step":1,"tool":"getCaseSummary","note":"사건 개요 확인"},{"step":2,"tool":"getStatement","note":"원고 · 피고 진술서 확인 (A/B 익명화)"},{"step":3,"tool":"getArguments","note":"3라운드 변론 요약 확인"},{"step":4,"tool":"extractIssues","note":"쟁점 2개 추출"},{"step":5,"tool":"searchPrecedents","note":"같은 카테고리 유사 판례 검색 (TF-IDF 코사인 상위 3)"},{"step":6,"tool":"judge","note":"판결문 작성"}]', 'P', 9, 6, 3, 0, DATE_ADD(@lw, INTERVAL 18 HOUR)),
  (2, 1, 'P', '피고는 원고에게 탕수육 작은 접시 하나를 사되 소스는 따로 담아 제공한다.', '[{"issue":"공용 음식에 소스를 부은 행위가 예절에 어긋나는가","judgment":"여러 사람이 먹는 음식의 조리 방식을 바꾸기 전에는 동석자의 의사를 묻는 것이 통상의 예절이다."},{"issue":"군만두로 손해가 회복되었는가","judgment":"군만두는 탕수육과 다른 음식이므로 원고의 손해를 온전히 회복했다고 보기 어렵다."}]', '피고는 탕수육 소 한 접시를 사되 소스는 따로 낸다', '[]', '[]', '[{"step":1,"tool":"getCaseSummary","note":"사건 개요 확인"},{"step":2,"tool":"getStatement","note":"원고 · 피고 진술서 확인 (A/B 익명화)"},{"step":3,"tool":"getArguments","note":"3라운드 변론 요약 확인"},{"step":4,"tool":"extractIssues","note":"쟁점 2개 추출"},{"step":5,"tool":"searchPrecedents","note":"같은 카테고리 유사 판례 검색 (TF-IDF 코사인 상위 3)"},{"step":6,"tool":"judge","note":"판결문 작성"}]', 'P', 12, 4, 2, 1, DATE_ADD(@lw, INTERVAL 42 HOUR)),
  (3, 1, 'SETTLE', '원고와 피고는 급한 지시가 생기면 이유와 예상 소요 시간을 함께 알리기로 합의한다.', '[{"issue":"퇴근 직전 지시가 부당한가","judgment":"피고에게 일정 변경이라는 사정이 있었으나 같은 주에 반복된 점은 원고의 부담을 키웠다."},{"issue":"보상이 있었는가","judgment":"늦은 출근 허용은 일부 보상이 되지만 사전에 합의된 것은 아니었다."}]', '피고는 팀 회의에서 지시 규칙을 먼저 제안한다', '[]', '[]', '[{"step":1,"tool":"getCaseSummary","note":"사건 개요 확인"},{"step":2,"tool":"getStatement","note":"원고 · 피고 진술서 확인 (A/B 익명화)"},{"step":3,"tool":"getArguments","note":"3라운드 변론 요약 확인"},{"step":4,"tool":"extractIssues","note":"쟁점 2개 추출"},{"step":5,"tool":"searchPrecedents","note":"같은 카테고리 유사 판례 검색 (TF-IDF 코사인 상위 3)"},{"step":6,"tool":"judge","note":"판결문 작성"}]', 'SETTLE', 8, 3, 9, 1, DATE_ADD(@lw, INTERVAL 42 HOUR)),
  (4, 1, 'P', '피고 측 참석자들은 원고에게 술값 해당분 1만 5천 원을 돌려준다.', '[{"issue":"사전 합의가 술값까지 포함하는가","judgment":"1/N 합의는 통상 함께 소비한 비용을 전제로 하며 한 사람이 전혀 소비하지 않은 품목까지 포함한다고 보기 어렵다."},{"issue":"원고의 문제 제기가 늦었는가","judgment":"계산 직후 바로 이의를 제기했으므로 늦었다고 보기 어렵다."}]', '피고는 다음 모임에서 원고의 음료를 산다', '[]', '[]', '[{"step":1,"tool":"getCaseSummary","note":"사건 개요 확인"},{"step":2,"tool":"getStatement","note":"원고 · 피고 진술서 확인 (A/B 익명화)"},{"step":3,"tool":"getArguments","note":"3라운드 변론 요약 확인"},{"step":4,"tool":"extractIssues","note":"쟁점 2개 추출"},{"step":5,"tool":"searchPrecedents","note":"같은 카테고리 유사 판례 검색 (TF-IDF 코사인 상위 3)"},{"step":6,"tool":"judge","note":"판결문 작성"}]', 'P', 11, 5, 2, 1, DATE_ADD(@lw, INTERVAL 66 HOUR)),
  (5, 1, 'P', '피고는 평일 밤 10시 이후 세탁기 탈수를 하지 않는다. 다만 주말에는 밤 10시 30분까지 허용한다.', '[{"issue":"관리규약 위반 여부","judgment":"공동주택 관리규약상 야간 소음 자제 조항이 있으므로 반복적 야간 사용은 규약 취지에 어긋난다."},{"issue":"피고의 노력","judgment":"방진 패드 설치는 인정되나 소음이 여전히 전달되는 이상 시간 조정이 필요하다."}]', '피고는 아래층에 귤 한 봉지를 건넨다', '[]', '[]', '[{"step":1,"tool":"getCaseSummary","note":"사건 개요 확인"},{"step":2,"tool":"getStatement","note":"원고 · 피고 진술서 확인 (A/B 익명화)"},{"step":3,"tool":"getArguments","note":"3라운드 변론 요약 확인"},{"step":4,"tool":"extractIssues","note":"쟁점 2개 추출"},{"step":5,"tool":"searchPrecedents","note":"같은 카테고리 유사 판례 검색 (TF-IDF 코사인 상위 3)"},{"step":6,"tool":"judge","note":"판결문 작성"}]', 'P', 10, 6, 3, 1, DATE_ADD(@lw, INTERVAL 66 HOUR)),
  (6, 1, 'D', '원고의 청구를 기각한다. 다만 피고는 앞으로 일정이 있을 때 짧은 답이라도 남기도록 노력한다.', '[{"issue":"답장 지연이 무시에 해당하는가","judgment":"피고가 워크숍 일정을 미리 알렸으므로 연락이 어려운 사정을 원고도 알 수 있었다."},{"issue":"사후 조치","judgment":"피고가 돌아와 곧바로 전화한 것은 관계를 소홀히 하지 않았다는 사정으로 볼 수 있다."}]', '피고는 다음 데이트 장소를 원고가 고르게 한다', '[]', '[]', '[{"step":1,"tool":"getCaseSummary","note":"사건 개요 확인"},{"step":2,"tool":"getStatement","note":"원고 · 피고 진술서 확인 (A/B 익명화)"},{"step":3,"tool":"getArguments","note":"3라운드 변론 요약 확인"},{"step":4,"tool":"extractIssues","note":"쟁점 2개 추출"},{"step":5,"tool":"searchPrecedents","note":"같은 카테고리 유사 판례 검색 (TF-IDF 코사인 상위 3)"},{"step":6,"tool":"judge","note":"판결문 작성"}]', 'D', 6, 10, 3, 1, DATE_ADD(@lw, INTERVAL 90 HOUR)),
  (7, 1, 'SETTLE', '원고와 피고는 이름표 규칙을 다시 확인하고 각자 칸을 나누어 쓴다. 푸딩 문제는 피고가 이미 사 온 것으로 갈음한다.', '[{"issue":"이름표 규칙의 효력","judgment":"두 사람이 정한 규칙이 있으므로 이름표가 없는 물건에 대한 기대 보호는 약해진다."},{"issue":"원상회복","judgment":"피고가 같은 푸딩을 사 와 손해는 이미 회복되었다."}]', '두 사람이 함께 냉장고 정리를 한다', '[]', '[]', '[{"step":1,"tool":"getCaseSummary","note":"사건 개요 확인"},{"step":2,"tool":"getStatement","note":"원고 · 피고 진술서 확인 (A/B 익명화)"},{"step":3,"tool":"getArguments","note":"3라운드 변론 요약 확인"},{"step":4,"tool":"extractIssues","note":"쟁점 2개 추출"},{"step":5,"tool":"searchPrecedents","note":"같은 카테고리 유사 판례 검색 (TF-IDF 코사인 상위 3)"},{"step":6,"tool":"judge","note":"판결문 작성"}]', 'SETTLE', 5, 4, 10, 1, DATE_ADD(@lw, INTERVAL 90 HOUR)),
  (8, 1, 'SETTLE', '원고와 피고는 용돈을 소득 비율로 나누되 병원 동행 등 시간을 쓰는 일은 번갈아 맡는다.', '[{"issue":"균등 분담 의무가 있는가","judgment":"형제 사이에 균등 분담을 정한 약정이 없어 어느 한쪽 기준을 강제하기 어렵다."},{"issue":"비금전적 기여","judgment":"병원 동행 같은 시간 기여도 부양의 한 형태로 평가할 수 있다."}]', '두 사람이 다음 명절 장보기를 함께 한다', '[]', '[]', '[{"step":1,"tool":"getCaseSummary","note":"사건 개요 확인"},{"step":2,"tool":"getStatement","note":"원고 · 피고 진술서 확인 (A/B 익명화)"},{"step":3,"tool":"getArguments","note":"3라운드 변론 요약 확인"},{"step":4,"tool":"extractIssues","note":"쟁점 2개 추출"},{"step":5,"tool":"searchPrecedents","note":"같은 카테고리 유사 판례 검색 (TF-IDF 코사인 상위 3)"},{"step":6,"tool":"judge","note":"판결문 작성"}]', 'SETTLE', 6, 5, 9, 1, DATE_ADD(@lw, INTERVAL 114 HOUR)),
  (9, 1, 'P', '피고는 원고에게 우산을 내일 출근 시 반환하고 편의점 우산값 5천 원을 지급한다.', '[{"issue":"반환 의무 지체","judgment":"빌린 물건은 약속한 때 돌려주어야 하며 두 번의 요청 뒤에도 반환하지 않은 것은 지체에 해당한다."},{"issue":"손해 범위","judgment":"반환 지체로 원고가 산 편의점 우산값은 직접 손해로 볼 수 있다."}]', '피고는 우산에 고맙다는 포스트잇을 붙여 돌려준다', '[]', '[]', '[{"step":1,"tool":"getCaseSummary","note":"사건 개요 확인"},{"step":2,"tool":"getStatement","note":"원고 · 피고 진술서 확인 (A/B 익명화)"},{"step":3,"tool":"getArguments","note":"3라운드 변론 요약 확인"},{"step":4,"tool":"extractIssues","note":"쟁점 2개 추출"},{"step":5,"tool":"searchPrecedents","note":"같은 카테고리 유사 판례 검색 (TF-IDF 코사인 상위 3)"},{"step":6,"tool":"judge","note":"판결문 작성"}]', 'P', 15, 2, 1, 1, DATE_ADD(@lw, INTERVAL 114 HOUR)),
  (10, 1, 'SETTLE', '원고와 피고는 설정 온도를 24도로 하고 피고 자리에 바람막이를 설치한다.', '[{"issue":"어느 온도가 적정한가","judgment":"권장 냉방 온도와 두 사람의 체감 차이를 함께 고려하면 한쪽 기준을 그대로 받아들이기 어렵다."},{"issue":"자리 배치","judgment":"피고 자리가 송풍구 바로 아래인 구조적 사정이 갈등을 키웠다."}]', '두 사람이 바람막이 설치 비용을 반씩 낸다', '[]', '[]', '[{"step":1,"tool":"getCaseSummary","note":"사건 개요 확인"},{"step":2,"tool":"getStatement","note":"원고 · 피고 진술서 확인 (A/B 익명화)"},{"step":3,"tool":"getArguments","note":"3라운드 변론 요약 확인"},{"step":4,"tool":"extractIssues","note":"쟁점 2개 추출"},{"step":5,"tool":"searchPrecedents","note":"같은 카테고리 유사 판례 검색 (TF-IDF 코사인 상위 3)"},{"step":6,"tool":"judge","note":"판결문 작성"}]', 'P', 9, 4, 7, 0, DATE_ADD(@lw, INTERVAL 138 HOUR)),
  (11, 1, 'D', '원고의 청구를 기각한다. 다음 여행지는 원고가 먼저 제안한다.', '[{"issue":"절차상 문제","judgment":"피고가 예약 전 단톡방에 의견을 물었고 이틀간 반응이 없었던 점을 고려하면 일방적 결정으로 보기 어렵다."},{"issue":"예약의 긴급성","judgment":"숙소 마감 우려는 합리적인 사정이다."}]', '피고는 여행 첫날 커피를 산다', '[]', '[]', '[{"step":1,"tool":"getCaseSummary","note":"사건 개요 확인"},{"step":2,"tool":"getStatement","note":"원고 · 피고 진술서 확인 (A/B 익명화)"},{"step":3,"tool":"getArguments","note":"3라운드 변론 요약 확인"},{"step":4,"tool":"extractIssues","note":"쟁점 2개 추출"},{"step":5,"tool":"searchPrecedents","note":"같은 카테고리 유사 판례 검색 (TF-IDF 코사인 상위 3)"},{"step":6,"tool":"judge","note":"판결문 작성"}]', 'D', 5, 11, 2, 1, DATE_ADD(@lw, INTERVAL 138 HOUR)),
  (12, 1, 'P', '피고는 원고에게 다음 배달 때 원고가 고른 사이드 메뉴 하나를 산다.', '[{"issue":"배부르다는 말의 의미","judgment":"원고가 배부르다고 한 시점과 마지막 조각을 먹은 시점 사이에 차이가 있어 포기 의사로 보기 어렵다."},{"issue":"분배의 형평","judgment":"먹은 양의 차이가 커서 마지막 조각은 덜 먹은 쪽에 먼저 권하는 것이 형평에 맞다."}]', '피고는 다음 배달 때 사이드 메뉴를 산다', '[]', '[]', '[{"step":1,"tool":"getCaseSummary","note":"사건 개요 확인"},{"step":2,"tool":"getStatement","note":"원고 · 피고 진술서 확인 (A/B 익명화)"},{"step":3,"tool":"getArguments","note":"3라운드 변론 요약 확인"},{"step":4,"tool":"extractIssues","note":"쟁점 2개 추출"},{"step":5,"tool":"searchPrecedents","note":"같은 카테고리 유사 판례 검색 (TF-IDF 코사인 상위 3)"},{"step":6,"tool":"judge","note":"판결문 작성"}]', 'P', 9, 6, 3, 1, DATE_ADD(@lw, INTERVAL 162 HOUR)),
  (13, 1, 'P', '피고는 원고에게 택시비 중 기본요금 4,800원을 지급한다.', '[{"issue":"지각에 대한 책임","judgment":"지하철 지연은 불가피한 사정이나 늦는다는 연락을 하지 않은 점은 피고의 책임이다."},{"issue":"손해 범위","judgment":"가격 할인은 일부 보상이지만 택시비 전부를 갈음하지는 않는다."}]', '피고는 다음 거래에서 10분 먼저 도착한다', '[]', '[]', '[{"step":1,"tool":"getCaseSummary","note":"사건 개요 확인"},{"step":2,"tool":"getStatement","note":"원고 · 피고 진술서 확인 (A/B 익명화)"},{"step":3,"tool":"getArguments","note":"3라운드 변론 요약 확인"},{"step":4,"tool":"extractIssues","note":"쟁점 2개 추출"},{"step":5,"tool":"searchPrecedents","note":"같은 카테고리 유사 판례 검색 (TF-IDF 코사인 상위 3)"},{"step":6,"tool":"judge","note":"판결문 작성"}]', 'P', 10, 5, 3, 1, DATE_ADD(@lw, INTERVAL -102 HOUR)),
  (14, 1, 'SETTLE', '피고는 원고에게 사과하고, 관리사무소는 이사 시 출근 시간대 사용 제한 안내문을 붙인다.', '[{"issue":"이사 신고의 효력","judgment":"관리사무소 신고는 했으나 주민 안내가 없어 다른 주민이 대비할 수 없었다."},{"issue":"출근 시간대 이용","judgment":"출근 시간대 장시간 점유는 다른 주민의 불편이 크다."}]', '피고는 엘리베이터에 감사 인사문을 붙인다', '[]', '[]', '[{"step":1,"tool":"getCaseSummary","note":"사건 개요 확인"},{"step":2,"tool":"getStatement","note":"원고 · 피고 진술서 확인 (A/B 익명화)"},{"step":3,"tool":"getArguments","note":"3라운드 변론 요약 확인"},{"step":4,"tool":"extractIssues","note":"쟁점 2개 추출"},{"step":5,"tool":"searchPrecedents","note":"같은 카테고리 유사 판례 검색 (TF-IDF 코사인 상위 3)"},{"step":6,"tool":"judge","note":"판결문 작성"}]', 'SETTLE', 6, 4, 8, 1, DATE_ADD(@lw, INTERVAL -126 HOUR)),
  (15, 1, 'D', '원고의 청구를 기각한다.', '[{"issue":"축의금의 성격","judgment":"축의금은 증여이며 같은 금액으로 답할 법적 의무는 없다."},{"issue":"피고의 사정","judgment":"수입 감소와 식사를 하지 않은 점을 고려하면 성의가 없었다고 보기 어렵다."}]', '피고는 원고 부부를 집들이에 초대한다', '[]', '[]', '[{"step":1,"tool":"getCaseSummary","note":"사건 개요 확인"},{"step":2,"tool":"getStatement","note":"원고 · 피고 진술서 확인 (A/B 익명화)"},{"step":3,"tool":"getArguments","note":"3라운드 변론 요약 확인"},{"step":4,"tool":"extractIssues","note":"쟁점 2개 추출"},{"step":5,"tool":"searchPrecedents","note":"같은 카테고리 유사 판례 검색 (TF-IDF 코사인 상위 3)"},{"step":6,"tool":"judge","note":"판결문 작성"}]', 'P', 11, 6, 2, 0, DATE_ADD(@lw, INTERVAL -198 HOUR)),
  (16, 1, 'P', '피고는 붐비는 시간대에 기구를 번갈아 쓰자는 요청을 받아들인다.', '[{"issue":"기구 사용 매너","judgment":"규칙이 없더라도 붐비는 시간대에는 번갈아 쓰는 것이 공동 시설 이용의 통상적 매너다."},{"issue":"원고의 태도","judgment":"가까이서 기다린 점은 불편을 줄 수 있으나 피고의 장시간 사용을 정당화하지는 않는다."}]', '피고는 원고에게 단백질 음료 하나를 산다', '[]', '[]', '[{"step":1,"tool":"getCaseSummary","note":"사건 개요 확인"},{"step":2,"tool":"getStatement","note":"원고 · 피고 진술서 확인 (A/B 익명화)"},{"step":3,"tool":"getArguments","note":"3라운드 변론 요약 확인"},{"step":4,"tool":"extractIssues","note":"쟁점 2개 추출"},{"step":5,"tool":"searchPrecedents","note":"같은 카테고리 유사 판례 검색 (TF-IDF 코사인 상위 3)"},{"step":6,"tool":"judge","note":"판결문 작성"}]', 'P', 12, 5, 1, 1, DATE_ADD(@lw, INTERVAL -270 HOUR));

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
  ('CASE', 19, 22, 0);

-- 공지 · 자유게시판 · 댓글 · QnA · 신고
INSERT INTO notice (member_id, title, content, pinned, view_count, created_at) VALUES
  (1, '사소한 분쟁 재판소 이용 안내', '사건을 접수하면 상대방에게 초대 링크가 발송됩니다. 상대가 24시간 안에 응답하지 않으면 AI 국선변호인이 대신 변론합니다.\n\n판결은 재미를 위한 시뮬레이션이며 법적 효력이 없습니다.', 1, 312, DATE_SUB(@lw, INTERVAL 20 DAY)),
  (1, '배심원 논리력 점수(Elo) 안내', '배심원 투표가 최종 판결과 같으면 점수가 오르고 다르면 내려갑니다. 의견이 팽팽하게 갈린 사건일수록 점수 변화가 큽니다. 점수는 매일 새벽 4시에 정산됩니다.', 1, 201, DATE_SUB(@lw, INTERVAL 10 DAY)),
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
  ('BOARD', 1, 7, '부먹파는 웁니다', 0, DATE_ADD(@lw, INTERVAL 50 HOUR)),
  ('BOARD', 3, 21, '판사는 진술서의 구체적인 사실을 중요하게 보는 것 같아요', 0, DATE_ADD(@lw, INTERVAL 125 HOUR));
INSERT INTO qna (member_id, title, content, answer, answered_by, status, created_at, answered_at) VALUES
  (4, '피고가 초대 링크를 못 받았대요', '카톡으로 보냈는데 만료됐다고 나옵니다.', '초대 링크는 접수 후 24시간 동안 유효합니다. 만료되면 AI 국선변호인이 배정되어 재판이 이어집니다.', 1, 'DONE', DATE_SUB(@lw, INTERVAL 2 DAY), DATE_SUB(@lw, INTERVAL 1 DAY)),
  (9, '판결에 이의가 있으면 어떻게 하나요?', '항소 기능이 있다고 들었는데 어디서 하나요?', NULL, NULL, 'WAITING', DATE_ADD(@lw, INTERVAL 4 DAY), NULL);
INSERT INTO report (reporter_id, target_type, target_id, reason, status, created_at) VALUES
  (12, 'BOARD', 2, '사건과 무관한 홍보 링크가 있었습니다', 'PENDING', DATE_ADD(@lw, INTERVAL 4 DAY));

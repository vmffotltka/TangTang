-- =====================================================================
-- EnjoyTrip DB PJT - 더미 데이터 (개발 · 시연용)
-- 실행: schema.sql → data-init.sql 다음에 실행합니다.
-- 회원 비밀번호는 모두 ssafy1234 (관리자 admin / admin1234 는 data-init.sql)
-- 핫플레이스는 사진 파일이 서버 폴더(upload.dir)에 있어야 해서 더미 데이터에 넣지 않았습니다.
-- =====================================================================

SET NAMES utf8mb4;

USE enjoytrip;

-- 회원 (F107)
INSERT INTO members (member_id, member_name, member_password, email_id, email_domain, sido_code, gugun_code, role, join_date) VALUES
('ssafy',    '김싸피',     'pbkdf2$120000$XjoJ6In87N1Urq3V2Or5Nw==$fke+zpjXdGJfN1Hmf1crNOfP2TTSJTg3/keqevupeiY=', 'ssafy',    'naver.com', '11', '680', 'user', '2026-09-10 10:00:00'),
('travel01', '여행러',     'pbkdf2$120000$h9iR6eKCYO2zno79t1qPmQ==$HabVjXvWSq1HvgEg+VF4COmtKgGizE35qvNd24w2Qy4=', 'travel01', 'gmail.com', '26', '350', 'user', '2026-09-11 10:00:00'),
('gyeongju', '경주토박이', 'pbkdf2$120000$26RqwV9xPdf5CXxo2rwXiQ==$u0ckihPdr8NFvsInKIsPAArDZlT8xZjHOi919hto6Bk=', 'gyeongju', 'daum.net',  '47', '130', 'user', '2026-09-12 10:00:00'),
('seoulite', '서울러',     'pbkdf2$120000$h8TdoK9GzVOErpvva8M19A==$+fC5VLeKWOuE0cZXfYbrS8yDJiy4Zn1KAHpzEUzo/cw=', 'seoulite', 'kakao.com', '11', NULL,  'user', '2026-09-13 10:00:00');

-- 게시글 (F109 공지사항, F110 여행정보공유) - 글 번호를 직접 넣어 댓글이 정확히 참조하도록 함
INSERT INTO board (article_no, board_type, member_id, subject, content, hit, register_time, update_time) VALUES
(1, 'notice', 'admin', '[안내] EnjoyTrip 서비스를 오픈했습니다', '지역별 관광지 조회, 여행계획, 핫플 자랑하기, 여행정보공유 게시판을 이용해 보세요.', 120, '2026-09-14 09:00:00', '2026-09-14 09:00:00'),
(2, 'board', 'ssafy', '부산 해운대 근처 숨은 맛집 공유합니다', '해운대 시장 골목 안쪽에 있는 국밥집 추천해요.
아침 일찍 가면 웨이팅 없이 먹을 수 있습니다.', 42, '2026-09-15 09:12:00', '2026-09-15 09:12:00'),
(3, 'board', 'travel01', '제주 동쪽 해안도로 드라이브 코스 추천', '함덕 → 월정리 → 세화 → 성산 순서로 가면 바다를 계속 왼쪽에 두고 달릴 수 있어요.', 57, '2026-09-16 14:30:00', '2026-09-16 14:30:00'),
(4, 'board', 'ssafy', '강릉 커피거리 주차 팁', '주말에는 공영주차장이 금방 차니 오전 10시 전에 도착하는 걸 추천합니다.', 23, '2026-09-18 11:05:00', '2026-09-18 11:05:00'),
(5, 'board', 'gyeongju', '경주 야경 명소 정리 (동궁과 월지, 월정교)', '해 지기 30분 전에 도착해서 노을부터 보고 야경까지 이어서 보면 좋아요.', 88, '2026-09-19 20:41:00', '2026-09-19 20:41:00'),
(6, 'notice', 'admin', '[안내] 여행정보공유 게시판 이용 규칙', '광고, 욕설, 개인정보가 포함된 글은 예고 없이 삭제될 수 있습니다.', 76, '2026-09-20 10:00:00', '2026-09-20 10:00:00'),
(7, 'board', 'travel01', '전주 한옥마을 1박 2일 일정 후기', '첫날은 한옥마을과 경기전, 둘째 날은 남부시장 야시장 대신 아침 콩나물국밥으로 마무리했습니다.', 31, '2026-09-21 10:00:00', '2026-09-21 10:00:00'),
(8, 'board', 'ssafy', '여수 밤바다 유람선 예약 방법', '현장 발권도 되지만 주말은 매진이 잦아서 온라인 예약이 안전합니다.', 19, '2026-09-22 16:20:00', '2026-09-22 16:20:00'),
(9, 'board', 'seoulite', '서울 궁궐 야간 관람 다녀왔어요', '경복궁 야간 관람은 예매 오픈 시간에 맞춰 들어가야 표를 구할 수 있었어요.', 64, '2026-09-24 22:13:00', '2026-09-24 22:13:00'),
(10, 'board', 'travel01', '속초 중앙시장 닭강정 웨이팅 시간', '토요일 오후 2시 기준 20분 정도 기다렸습니다. 포장 줄과 매장 줄이 따로 있어요.', 12, '2026-09-25 13:47:00', '2026-09-25 13:47:00'),
(11, 'board', 'gyeongju', '남해 독일마을 가는 대중교통 정리', '남해터미널에서 군내버스로 갈아타야 합니다. 배차 간격이 길어서 시간표를 꼭 확인하세요.', 9, '2026-09-27 08:55:00', '2026-09-27 08:55:00'),
(12, 'board', 'ssafy', '안동 하회마을 탈춤 공연 보고 왔어요', '공연장 앞쪽 자리는 일찍 차니 시작 20분 전에는 도착하는 게 좋아요.', 27, '2026-09-28 15:02:00', '2026-09-28 15:02:00'),
(13, 'notice', 'admin', '[점검] 관광지 정보 조회 일시 중단 안내 (예시)', '공공데이터 API 점검 시간에는 관광지 조회가 되지 않을 수 있습니다.', 31, '2026-09-29 18:00:00', '2026-09-29 18:00:00'),
(14, 'board', 'seoulite', '통영 케이블카 vs 루지, 하나만 탄다면?', '아이와 함께라면 루지, 풍경이 목적이면 케이블카를 추천합니다. 여러분 생각은 어떠세요?', 35, '2026-09-30 19:18:00', '2026-09-30 19:18:00'),
(15, 'board', 'travel01', '단양 패러글라이딩 후기', '바람 때문에 한 번 미뤄졌지만 다음 날 탔습니다. 출발 전날 업체에 기상 확인 전화 꼭 하세요.', 7, '2026-10-01 18:40:00', '2026-10-01 18:40:00'),
(16, 'board', 'travel01', '순천만 갈대 지금 보러 가도 될까요?', '11월 초에 순천만습지랑 국가정원을 같이 보려고 하는데 갈대가 아직 괜찮은지 궁금해요.', 18, '2026-10-03 09:30:00', '2026-10-03 09:30:00'),
(17, 'board', 'seoulite', '지역 선택에 ''전남광주''가 생겼네요', '광주와 전남이 전남광주통합특별시로 합쳐지면서 지역 목록도 바뀌었어요. 순천·여수도 전남광주에서 찾으면 됩니다.', 44, '2026-10-05 21:10:00', '2026-10-05 21:10:00'),
(18, 'board', 'gyeongju', '불국사 단풍 시기 정리', '해마다 다르지만 보통 11월 첫째 주가 절정입니다. 오전 9시 전에 가면 사진 찍기 좋아요.', 39, '2026-10-08 07:45:00', '2026-10-08 07:45:00'),
(19, 'board', 'ssafy', '여행계획 기능으로 부산 1박 2일 짜봤어요', '해운대 → 블루라인파크 → 광안리 → 흰여울문화마을 → 태종대 순서로 담으니 동선이 한눈에 보여서 좋네요.', 52, '2026-10-10 20:00:00', '2026-10-10 20:00:00'),
(20, 'notice', 'admin', '[안내] 여행정보공유 게시판에 댓글 기능이 추가되었습니다', '여행정보공유 글에 로그인한 회원 누구나 댓글을 남길 수 있습니다. 공지사항에는 댓글을 달 수 없습니다.', 63, '2026-10-12 10:00:00', '2026-10-12 10:00:00'),
(21, 'board', 'travel01', '우도 전기자전거 대여 팁', '선착장 바로 앞보다 조금 걸어 들어간 곳이 더 저렴했어요. 배터리 잔량은 꼭 확인하세요.', 21, '2026-10-14 16:25:00', '2026-10-14 16:25:00'),
(22, 'board', 'seoulite', '전기차로 강릉 다녀왔어요 (충전 정보)', '여행계획의 충전소 탭에서 경포해수욕장 근처 급속충전기를 미리 보고 갔더니 기다리지 않고 충전했어요.', 47, '2026-10-17 19:05:00', '2026-10-17 19:05:00'),
(23, 'board', 'gyeongju', '황리단길 주차는 이렇게 하세요', '대릉원 공영주차장이 가장 가깝지만 주말엔 만차가 잦아요. 경주역 쪽에 대고 걸어오는 것도 방법입니다.', 26, '2026-10-19 11:40:00', '2026-10-19 11:40:00'),
(24, 'board', 'ssafy', '여수 오동도 산책 코스', '오동도 입구에서 동백열차를 타고 들어가서 등대까지 걸어 올라가면 한 시간 정도 걸립니다.', 15, '2026-10-21 14:10:00', '2026-10-21 14:10:00'),
(25, 'board', 'travel01', '서울 궁궐 통합관람권 후기', '경복궁, 창덕궁, 창경궁, 덕수궁, 종묘를 한 장으로 볼 수 있어서 이틀에 나눠 다녔어요.', 33, '2026-10-24 18:30:00', '2026-10-24 18:30:00'),
(26, 'board', 'seoulite', '흰여울문화마을 사진 스팟', '절영해안산책로 쪽 계단 위에서 바다를 내려다보는 구도가 제일 예뻤어요.', 29, '2026-10-26 13:55:00', '2026-10-26 13:55:00'),
(27, 'board', 'gyeongju', '안동 하회마을 근처 숙소 추천 부탁드려요', '한옥 스테이를 해보고 싶은데 마을 안 민박과 근처 리조트 중 어디가 나을까요?', 11, '2026-10-28 22:20:00', '2026-10-28 22:20:00'),
(28, 'notice', 'admin', '[안내] 날씨 · 일출일몰 정보 제공 방식 변경', '기상청·한국천문연구원 정보를 서버 DB 에 저장해 두고 보여주도록 바뀌어 더 빠르게 표시됩니다.', 40, '2026-11-02 09:00:00', '2026-11-02 09:00:00'),
(29, 'board', 'ssafy', '제주 날씨 보고 일정 바꾼 후기', '여행계획의 날씨 탭에서 둘째 날 비 예보를 보고 실내 일정(만장굴)을 앞으로 당겼어요.', 14, '2026-11-03 20:15:00', '2026-11-03 20:15:00'),
(30, 'notice', 'admin', '[안내] 지역 목록 변경 (전남광주통합특별시)', '광주광역시와 전라남도가 전남광주통합특별시로 통합되어 지역 선택 목록에 ''전남광주''로 표시됩니다.', 22, '2026-11-05 10:00:00', '2026-11-05 10:00:00');

-- 댓글 (board_comment) - 여행정보공유 글에만
INSERT INTO board_comment (article_no, member_id, content, register_time) VALUES
(2, 'travel01', '혹시 가게 이름 알 수 있을까요? 다음 주에 가요!', '2026-09-15 12:30:00'),
(2, 'ssafy', '시장 입구에서 두 번째 골목 왼쪽이에요. 간판이 작아서 잘 보셔야 해요.', '2026-09-15 13:02:00'),
(3, 'seoulite', '세화에서 잠깐 쉬었다 가는 것도 추천해요. 카페가 많아요.', '2026-09-16 18:11:00'),
(3, 'gyeongju', '렌터카 없이도 버스로 갈 수 있나요?', '2026-09-17 09:20:00'),
(3, 'travel01', '201번 버스가 해안도로를 따라가요. 배차는 20~30분 정도였어요.', '2026-09-17 10:05:00'),
(5, 'ssafy', '월정교 야경 정말 예쁘죠. 사진 공유해 주세요!', '2026-09-19 21:30:00'),
(5, 'seoulite', '주차는 어디에 하셨어요?', '2026-09-20 08:12:00'),
(5, 'gyeongju', '동궁과 월지 공영주차장에 대고 걸어서 이동했어요.', '2026-09-20 09:40:00'),
(9, 'travel01', '야간 관람 예매 꿀팁 감사합니다.', '2026-09-25 07:50:00'),
(9, 'ssafy', '한복 입으면 무료 입장인 것도 참고하세요!', '2026-09-25 12:13:00'),
(12, 'gyeongju', '하회마을 근처에 사는데 평일 공연도 좋아요.', '2026-09-28 18:22:00'),
(14, 'travel01', '저는 루지 3회권 추천합니다 ㅎㅎ', '2026-09-30 21:00:00'),
(14, 'ssafy', '케이블카 타고 올라가서 보는 한려수도 풍경이 최고였어요.', '2026-10-01 08:30:00'),
(16, 'gyeongju', '11월 초면 아직 괜찮아요. 해 질 무렵 용산전망대 꼭 가보세요.', '2026-10-03 12:00:00'),
(17, 'travel01', '처음에 광주가 안 보여서 당황했는데 이거였군요.', '2026-10-05 22:01:00'),
(18, 'seoulite', '올해는 조금 늦다고 하네요. 정보 감사합니다.', '2026-10-08 12:44:00'),
(19, 'travel01', '저도 이 동선 그대로 가봐야겠어요. 공유 링크 받을 수 있을까요?', '2026-10-10 21:15:00'),
(19, 'ssafy', '저장 목록에서 공유 버튼 누르면 링크가 복사돼요!', '2026-10-10 21:40:00'),
(19, 'gyeongju', '태종대는 다누비 열차 시간 확인하고 가세요.', '2026-10-11 09:05:00'),
(21, 'seoulite', '우도는 땅콩 아이스크림이 필수죠.', '2026-10-14 18:00:00'),
(22, 'ssafy', '충전 가능 대수가 바로 보여서 편하더라고요.', '2026-10-17 20:12:00'),
(22, 'travel01', '급속 몇 kW였나요?', '2026-10-18 08:47:00'),
(22, 'seoulite', '100kW 급속이었고 30분 정도 충전했어요.', '2026-10-18 09:30:00'),
(23, 'travel01', '경주역 쪽 주차 팁 좋네요.', '2026-10-19 15:22:00'),
(25, 'gyeongju', '창덕궁 후원은 따로 예약해야 하니 참고하세요.', '2026-10-24 20:01:00'),
(26, 'travel01', '노을 질 때 가면 더 예뻐요!', '2026-10-26 17:30:00'),
(27, 'ssafy', '마을 안 민박에서 하룻밤 자보는 것 추천해요. 아침 산책이 좋아요.', '2026-10-29 08:10:00'),
(29, 'travel01', '날씨 탭 유용하네요. 저도 써봐야겠어요.', '2026-11-03 21:00:00');

-- QnA (질문 + 관리자 답변) - 34번은 비밀글, 35번은 답변 대기
INSERT INTO board (article_no, board_type, member_id, subject, content, hit, secret, register_time, update_time) VALUES
(31, 'qna', 'travel01', '여행계획에 담은 관광지 순서를 바꿀 수 있나요?', '계획을 저장한 뒤에 방문 순서를 바꾸고 싶은데 방법이 있을까요?', 18, 0, '2026-11-06 09:30:00', '2026-11-06 09:30:00'),
(32, 'qna', 'seoulite', '관광지 사진이 안 나오는 곳이 있어요', '일부 관광지는 사진 대신 빈 칸이 보이는데 오류인가요?', 25, 0, '2026-11-07 14:10:00', '2026-11-07 14:10:00'),
(33, 'qna', 'gyeongju', '전기차 충전소 정보는 얼마나 자주 바뀌나요?', '충전 가능 여부가 실시간인지 궁금합니다.', 11, 0, '2026-11-09 19:45:00', '2026-11-09 19:45:00'),
(34, 'qna', 'ssafy', '회원 탈퇴하면 작성한 글은 어떻게 되나요?', '탈퇴 전에 확인하고 싶어서 비밀글로 문의드립니다.', 3, 1, '2026-11-12 11:00:00', '2026-11-12 11:00:00'),
(35, 'qna', 'travel01', '여행지 월드컵 결과를 저장할 수 있나요?', '리포트를 나중에 다시 보고 싶어요.', 6, 0, '2026-11-20 21:20:00', '2026-11-20 21:20:00');

INSERT INTO qna_answer (article_no, member_id, content, register_time, update_time) VALUES
(31, 'admin', '나의 여행계획에서 계획을 열고 왼쪽 여행지 목록을 끌어서 놓으면 순서를 바꿀 수 있습니다. 바꾼 뒤 저장을 눌러 주세요.', '2026-11-06 13:00:00', '2026-11-06 13:00:00'),
(32, 'admin', '한국관광공사에서 사진을 제공하지 않는 관광지는 사진 칸이 비어 보입니다. 오류가 아니니 안심하세요.', '2026-11-08 10:20:00', '2026-11-08 10:20:00'),
(33, 'admin', '한국환경공단 API 기준으로 충전기 상태는 약 5분 간격으로 갱신됩니다.', '2026-11-10 09:00:00', '2026-11-10 09:00:00'),
(34, 'admin', '탈퇴하면 작성하신 글과 댓글도 함께 삭제됩니다. 필요한 내용은 미리 옮겨 두세요.', '2026-11-12 15:30:00', '2026-11-12 15:30:00');

-- 관광지 뉴스 (F106) - Web Front PJT 에서 수집한 결과. 지역은 sido_code 로 저장 (전남 → 전남광주 12)
INSERT INTO news (title, summary, source, url, sido_code, publish_date, collected_at) VALUES
('맞춤형 건강 여행·스토리텔링 기반 축제 등 부산관광 스타기업 활약 주...', '제로웹은 어르신 일상 건강 데이터 활용해 ‘안전하고 즐거운 부산 건강 여행’ 추진하고 있다. 어르신이 머무는 공간에 설치된 자체 개발 센서(Carebell)로 활동량과 외출 빈도 등 일상생활 습관을 살핀 뒤, 개인의 건강...', 'seoul.co.kr', 'https://www.seoul.co.kr/news/society/2026/10/02/20261002500115?wlog_tag3=naver', '26', '2026-10-02', '2026-10-02 13:39:00'),
('여기어때, ''제주 그린키 숙박 페스타'' 연다', '강희경 여기어때 제휴전략마케팅팀장은 "이번 행사는 여행객이 제주 여행을 즐기면서 지속가능한 숙박 시설에도 자연스럽게 관심을 가질 수 있도록 제주특별자치도, 제주관광공사와 함께 마련했다"고 말했다.', 'zdnet.co.kr', 'https://zdnet.co.kr/view/?no=20261002101923', '50', '2026-10-02', '2026-10-02 13:39:00'),
('문체부·관광공사, 日 총리도 반한 ''하회선유줄불놀이'' 일본인 대상 여...', '해당 여행상품으로 300여 명의 일본인이 안동을 찾는다. 공사는 경북문화관광공사와 협력해 유네스코 세계유산인 안동 하회마을을 찾은 일본 관광객이 특별한 야경을 만끽할 수 있도록 전용 관람 구역을 조성하고 전통...', 'starnewskorea.com', 'https://www.starnewskorea.com/business-life/2026/10/02/2026100210101735507', '47', '2026-10-02', '2026-10-02 13:39:00'),
('완도 해변공원서 9~11일 ''가을 섬 여행'' 열린다', '청정 완도 가을 섬 여행 포스터=완도군 제공 전남 완도군이 오는 9~11일 해변공원에서 가을 바다를 배경으로 한 관광 행사 ''청정 완도 가을 섬 여행''을 연다고 2일 밝혔다. ''가을에 물들었섬, 완도에 반했섬''을 주제로 한...', 'daily.hankooki.com', 'https://daily.hankooki.com/news/articleView.html?idxno=1411655', '12', '2026-10-02', '2026-10-02 13:39:00'),
('옛 제주 극장가 칠성통으로 시간여행…''시네마 천국'' 특별전', '13일부터 내년 2월까지…가설극장·동양극장 등 제주 영화사 조명 일제강점기부터 1970년대까지 제주시 최대 번화가였던 칠성통의 옛 극장과 제주 영화의 역사를 돌아보는 전시가 열린다. 제주도 민속자연사박물관은...', 'yna.co.kr', 'https://www.yna.co.kr/view/AKR20261002054400056?input=1195m', '50', '2026-10-02', '2026-10-02 13:39:00'),
('서울관광 다음은 불꽃 여행…일본인 1800명 안동·함안 찾는다', '관광공사가 일본인 여행객에 집중하는 이유는 일본인 여행객의 재방문율이 타국 방문객에 비해 높기 때문이다. 서울관광재단의 서울관광실태조사에 따르면 지난해 일본인 관광객의 재방문율은 71%로 중국인(56%)과...', 'ddaily.co.kr', 'https://www.ddaily.co.kr/page/view/2026100209435898487', '11', '2026-10-02', '2026-10-02 13:39:00'),
('억새가 눕는 절벽 끝·형제섬 너머 한라산…‘바다를 걷는 길’제주 송...', '제주 서귀포 대정읍, 송악산 둘레길 2.8㎞ 송악산 해안 절벽 위로 탐방로가 이어진다. 바다 건너로 산방산이... 제주 남서쪽 끝 서귀포시 대정읍 상모리의 송악산 둘레길이 그런 걸음에 맞는 길이다. 2일 한국관광공사에...', 'segye.com', 'https://www.segye.com/newsView/20261002504235?OutUrl=naver', '50', '2026-10-02', '2026-10-02 13:39:00'),
('부산 소비자물가 두 달 연속 2.7% 상승…기름값이 끌어올려', '부산지역 소비자물가가 두 달 연속 2.7% 상승률을 기록했다. 통신비 기저효과가 사라지며 서비스 물가... 지출목적별로는 오락·문화가 해외단체여행비(19.3%)와 컴퓨터(27.4%) 값 상승에 6.8% 올라 가장 큰 오름폭을...', 'nocutnews.co.kr', 'https://www.nocutnews.co.kr/news/6586270?utm_source=naver&utm_medium=article&utm_campaign=20261002091721', '26', '2026-10-02', '2026-10-02 13:39:00'),
('​''1박 2일'' 광주 방문…기습 폭우에 ''자유여행''', '전남광주통합특별시 현지 미션과 여행 코스를 준비했던 제작진은 긴급 회의를 거쳐 야외 촬영 일정을 전면 취소한다. ​반면 멤버들은 제작진의 상황과 달리 "이번 여행 여기서 끝내나", "실내에서 전체 촬영을 진행하자...', 'enter.etoday.co.kr', 'https://enter.etoday.co.kr/news/view/303194', '12', '2026-10-02', '2026-10-02 13:39:00'),
('320만원 상품도 팔렸다…日여행객 ''우르르'' 몰린 韓 여행지', '문화체육관광부와 한국관광공사는 서울에 집중된 일본 관광객의 지방 분산을 위해 일본인 맞춤형 가을 여행상품을 선보인다고 2일 밝혔다. 경북 안동에서는 이달 말까지 5차례 ''하회선유줄불놀이'' 상품이 운영돼 일본인...', 'hankyung.com', 'https://www.hankyung.com/article/202610029148g', '11', '2026-10-02', '2026-10-02 13:39:00'),
('댕댕이·야옹이가 지역 살린다… “반려동물 함께오면 여행비 반값”', '전남광주 순천시는 반려동물 동반 관광객을 대상으로 여행경비의 절반을 돌려주는 ‘2026 댕댕 순천, 반값 여행’ 사업을 1일부터 다음 달 15일까지 진행한다. 타 지역 거주자가 반려동물과 함께 순천을 방문해 지정...', 'seoul.co.kr', 'https://www.seoul.co.kr/news/publicnews/local_govern/news_local/2026/10/02/20261002019009?wlog_tag3=naver', '12', '2026-10-02', '2026-10-02 13:39:00'),
('교촌 1호점부터 ''치막''까지 구미 치킨 여행', '교촌치킨 1호점이 있는 경북 구미가 ''치킨 여행'' 목적지로 변신한다. 수도권에서 출발해 교촌치킨 1호점과 지역 관광지를 둘러보고, 치킨무와 ''치막'' 하이볼 만들기까지 체험하는 상품이 운영된다. 노랑풍선이 구미시와...', 'traveltimes.co.kr', 'https://www.traveltimes.co.kr/news/articleView.html?idxno=500493', '47', '2026-10-02', '2026-10-02 13:39:00'),
('강원도 숙박여행 ''전국 1위'' 국민 관광지 입증', '같은 기간 강원도 여행 지출액은 5조8580억원, 이중 숙박여행 지출액은 4조9650억원으로 모두 제주(6조2780억원·6조2430억원)에 이어 2위를 차지했다. 신예림 기자 #강원도 #숙박여행 #전국 #관광지 #입증', 'kado.net', 'https://www.kado.net/news/articleView.html?idxno=2076118', '51', '2026-10-02', '2026-10-02 13:39:00'),
('[여담:旅談] “국물에 빠지다” 서울관광재단 떡볶이 원정대 떴다', '한 곳에서 먹고, 주변을 걷고, 다른 가게는 다음을 위해 남겨두면 서울을 다시 여행할 이유도 생긴다. 내 일정표에는 떡볶이와 산책, 커피가 차례로 들어갔다. 멀리 떠나지 않아도, 큰돈을 쓰지 않아도 가을 하루를 즐길...', 'sports.donga.com', 'https://sports.donga.com/life/article/all/20261001/134769167/1', '11', '2026-10-01', '2026-10-02 13:39:00'),
('화천산천어축제 외국인 유치 시동…여행사 인센티브·새 콘텐츠', '화천군과 재단법인 나라는 지난달 30일 서울에서 해외 인바운드 여행사 초청 간담회를 열었다고 1일 밝혔다. 간담회에는 대만과 홍콩, 베트남, 싱가포르, 말레이시아 등지의 관광객을 유치하는 여행사 대표와 임원 40여명이...', 'yna.co.kr', 'https://www.yna.co.kr/view/AKR20261001167300062?input=1195m', '11', '2026-10-01', '2026-10-02 13:39:00'),
('금강산도 식후경… 눈보다 입이 더 즐거운 미식여행', '제천시가 외국인들을 대상으로 한 서울의 미식여행을 벤치마킹했다. 아름다운 숲과 호수를 품고 있는 제천에다 맛있는 음식의 옷을 입힌 것이다. 가스트로 투어엔 문화해설사가 동행한다. 문화해설사와 함께 제천을 걷고...', 'busan.com', 'https://www.busan.com/view/busan/view.php?code=2026100116341591313', '11', '2026-10-01', '2026-10-02 13:39:00'),
('“해운대 너무 좋아” 부산병 앓는 외국인들 많다더니…정부가 꺼내든...', '부산병은 여행을 마친 뒤 다시 부산을 찾고 싶을 정도로 그리움과 여운이 남는 상태를 뜻하는 표현이다. 특히 직항편이 많고 거리가 가까운 대만, 중국, 일본 등에서 부산으로 향하는 외국인들이 많은 것으로 나타났다....', 'sedaily.com', 'https://www.sedaily.com/article/20097213?ref=naver', '26', '2026-10-01', '2026-10-02 13:39:00'),
('홍콩 관광객 34.4% 증가… 제주 미식상품 800명 육박·연말 연장', '1일 제주특별자치도와 제주관광공사에 따르면 두 기관은 지난 6월 홍콩 현지 EGL 여행사, 미식·여행 인플루언서 ''피오나 호와 호 아빠''와 제주 미식여행 상품을 공동 기획했다. 피오나 호와 호 아빠는 딸과 아버지가...', 'fnnews.com', 'https://www.fnnews.com/news/202610011551001183', '50', '2026-10-01', '2026-10-02 13:39:00'),
('손 쉬워진 방한 관광객의 지방여행…한국관광공사, ''K-투어 패스’ 시범...', '외국인 관광객이 부산을 여행할 때 교통비와 관광지 입장료를 할인받을 수 있는 통합 패스가 출시됐다. 올해 처음 선보이는 ''케이-투어 패스''는 외국 1일 문화체육관광부와 한국관광공사에 따르면 외국인 관광객 전용...', 'sportschosun.com', 'https://www.sportschosun.com/life/2026-10-01/202610010100009400000328', '26', '2026-10-01', '2026-10-02 13:39:00'),
('능이버섯 맛보고 숲길 걷고…영양 수비에서 즐기는 가을 여행', '아시아투데이 김정섭 기자 = 흰 줄기가 늘어선 자작나무숲을 걷고, 능이버섯의 진한 향을 맛보는 가을 여행이 경북 영양에서 기다린다. 오는 9~10일 수비면 죽파리 자작나무숲 일대에서 열리는 제5회 수비능이버섯축제는...', 'asiatoday.co.kr', 'https://www.asiatoday.co.kr/kn/view.php?key=20261001010000217', '47', '2026-10-01', '2026-10-02 13:39:00'),
('제주관광, 10월 한달 가을철 관광객 유치 총력', '이번 홍보활동을 통해 가을철 제주여행을 계획하는 잠재 관광객을 직접 만나 여행정보와 관광혜택을 제공하는 등 제주여행에 대한 관심을 실제 방문으로 연결하는 데 중점을 둔다. 지역축제와 박람회, 팝업행사 등 잠재...', 'sports.khan.co.kr', 'https://sports.khan.co.kr/article/202610011423003?pt=nv', '50', '2026-10-01', '2026-10-02 13:39:00'),
('관광객 발길이 지역경제로…강원 곳곳 ‘소비 연결’', '/제공=춘천시강원지역 지자체들이 관광객을 지역경제의 실질적인 소비로 연결하기 위한 다양한 사업을... 지난 30일 화천군이 해외 인바운드 여행사를 대상으로 2027 화천산천어축제 설명회를 연 후 기념촬영을 하고 있다....', 'news.mtn.co.kr', 'https://news.mtn.co.kr/news-detail/2026100113401313527', '51', '2026-10-01', '2026-10-02 13:39:00'),
('코레일, 삼척·태백 등 강원도 기차여행 특별 할인', '코레일이 오늘(1일)부터 다음 달(11월) 말까지 삼척과 태백, 정선 등 강원도 내 인구감소지역 5개 시군을 방문하는 기차여행 상품을 특별 할인합니다. 이용객이 해당 지역의 지정된 관광지 방문을 인증하면, 열차 운임...', 'news.kbs.co.kr', 'https://news.kbs.co.kr/news/pc/view/view.do?ncd=8675499&ref=A', '51', '2026-10-01', '2026-10-02 13:39:00'),
('“지친 몸 채우러 경북 영주로 갑니다”', '쿠키뉴스=최재용 기자 | 새벽이슬 머금은 소백산 자락에서 차가운 가을바람이 내려앉을 무렵, 경북 영주... 쾌적하게 여행할 수 있는 인프라를 완성했다. 축제 기간 일부 날짜에는 KTX-이음 열차가 풍기역에 임시 정차한다....', 'kukinews.com', 'https://www.kukinews.com/article/view/kuk202610010060', '47', '2026-10-01', '2026-10-02 13:39:00'),
('전남광주 온누리상품권 혜택↑…전통시장 최대 10%', '전남광주 지방 상권에서도 골목형상점가 지정 기준이 지자체 재정자립도에 따라 차등 적용되고 지역 관광과... 연결하는 여행상품 개발을 확대한다. 네이버·카카오 등 민간 플랫폼을 통한 가맹점 검색과 홍보·마케팅...', 'newsis.com', 'https://www.newsis.com/view/NISX20261001_0003810232', '12', '2026-10-01', '2026-10-02 13:39:00'),
('에어부산, 부산~치앙마이 신규 취항', '자연 체험 프로그램부터 카페 거리, 식도락 여행, 골프 라운딩 등 다채로운 콘텐츠로 다양한 연령층이 찾는다. 에어부산 관계자는 "치앙마이 노선 신규 취항과 함께 동계 시즌 고객 수요와 여행 트렌드에 맞는 다양한...', 'busan.com', 'https://www.busan.com/view/busan/view.php?code=2026100109502416340', '26', '2026-10-01', '2026-10-02 13:39:00'),
('밤이 되면 별자리처럼 반짝인다… ‘공무원 도시’의 반전[박경일기자...', '“넘치는 친절과 호의로 전원 무사 도착.” 학교는 용산경찰서와 자매결연을 맺고, 용산서는 앞으로 이 학교 아이들의 서울 수학여행을 안내하기로 했다. 마을기록관에 전시된 흑백사진이 걸작이다. 사건 뒤 학교를 찾은...', 'munhwa.com', 'https://www.munhwa.com/article/11620724?ref=naver', '11', '2026-10-01', '2026-10-02 13:39:00'),
('외국인 부산 여행, 교통·관광 할인 한번에…K-투어 패스 출시', '온라인여행사인 클룩과 웹투어(홉앤홉)의 앱과 웹에서 구매할 수 있으며, 구매 후 부산행 광역 교통수단을 예약할 때 40% 할인을 적용받을 수 있다. 관광지 무료입장과 할인 혜택은 구매 시 발급되는 입장 바코드를...', 'yna.co.kr', 'https://www.yna.co.kr/view/AKR20261001029500030?input=1195m', '26', '2026-10-01', '2026-10-02 13:39:00'),
('''반값 여행'' 예산 20억...강진군의회 삭감 논란', '이투데이=호남취재본부 한승하 기자 | 전남광주특별시 강진군의회가 ''반값 여행'' 사업비 20억 원을 삭감해 논란이 되고 있다. 제323회 제1차 강진군의회 정례회 제3차 본회의를 열고 반값여행지원금 20억 원 등 20억...', 'etoday.co.kr', 'https://www.etoday.co.kr/news/view/2631227', '12', '2026-10-01', '2026-10-02 13:39:00'),
('1인당 10만원 밥값 돌려주는 국내 여행지 13곳...기차표 100% 할인은 어디...', '강원 태백시는 관광시티투어 버스 탑승권을 최대 50% 할인한다. 일반인이 신청할 수 있는 여행 콘텐츠 기획도 풍성하다. 유명 인플루언서와 함께하는 ‘5인 5색 취향여행’이 그것이다. ‘가을맛’은 넷플릭스...', 'hani.co.kr', 'https://www.hani.co.kr/arti/specialsection/esc_section/1280326.html', '51', '2026-10-01', '2026-10-02 13:39:00'),
('"차 향기 따라 경북 여행"…경북문화관광公, 보문단지서 이색 마케팅', '(제공=경북문화관광공사) 경주세계차문화축제 홍보 포스터 공사는 축제 방문객을 대상으로 ''경북여행 MVTI''와 ''경북 미식여행 METI'' 등 자체 관광 콘텐츠를 홍보한다. ''경북여행 MVTI''는 매월 새로운 여행 주제를 통해 경북의...', 'gukjenews.com', 'https://www.gukjenews.com/news/articleView.html?idxno=3709924', '47', '2026-09-30', '2026-10-02 13:39:00'),
('횡성 가을 여행 파격 이벤트 ‘철도 공짜+기념품’', '쿠키뉴스=윤수용 기자 | 가을 강원 횡성 여행은 기찻값 공짜에 기념품도 덤으로 따라온다. 횡성군은 한국철도공사(코레일)와 가을 관광 성수기 철도운임 전액 할인과 기념품 증정 관광객 맞이 행사를 진행한다고 30일...', 'kukinews.com', 'https://www.kukinews.com/article/view/kuk202609300241', '51', '2026-09-30', '2026-10-02 13:39:00'),
('공정위, 대한항공 등 3사 ''청주-제주'' 좌석 감축 판단…제재 착수', '대한항공과 진에어, 아시아나항공이 대한항공·아시아나항공 기업결합 시정조치를 어기고 청주~제주... 인프라 악화와 여행 트렌드 변화로 괌 관광 수요가 감소했다는 이유다. 이들은 대체 항공사의 신청이 없더라도...', 'hankyung.com', 'https://www.hankyung.com/article/202609304672g', '50', '2026-09-30', '2026-10-02 13:39:00'),
('전남광주특별시, 10월 2일부터 광주미식주간 운영', '등이 참여하는 남도음식 토크쇼와 미식 워크숍, 3개 코스의 미식여행도 진행합니다. 전남광주특별시는 광주의 음식·역사·문화를 연계한 여행상품과 체험 프로그램을 통해 지역 체류와 소비로 이어지도록 할 방침입니다.', 'news.lghellovision.net', 'http://news.lghellovision.net/news/articleView.html?idxno=556707', '12', '2026-09-30', '2026-10-02 13:39:00'),
('‘여행가는 달’ 기차 타고 횡성 가자…운임 전액 쿠폰', '강원 횡성군이 가을철 기차여행을 겨냥해 열차운임 전액 상당의 할인쿠폰과 관광지 방문 인증 혜택을 마련했다. 횡성군은 한국철도공사(코레일)와 연계해 내달 1일부터 11월 30일까지 ''여행가는 달'' 철도여행 행사를...', 'newsis.com', 'https://www.newsis.com/view/NISX20260930_0003808279', '51', '2026-09-30', '2026-10-02 13:39:00'),
('경북문화관광공사, 청도군과 ''미식관광'' 맞손', '민관 협력을 확대해 지속 가능한 발전을 도하겠다는 것이다. 김남일 사장은 "지역의 고유한 맛과 이야기를 매력적인 관광 콘텐츠로 발전시켜 미식을 위해 경북을 찾는 여행이 되도록 다양한 노력을 펼쳐가겠다"고 말했다.', 'newsis.com', 'https://www.newsis.com/view/NISX20260929_0003807607', '47', '2026-09-29', '2026-10-02 13:39:00');

-- 관광지 - 아래 여행계획이 참조하는 22곳 (trip_plan_place.content_id → attraction FK)
-- 나머지 관광지는 서비스가 조회할 때 TourAPI 에서 받아 저장하거나, 전국 일괄 적재 도구(AttractionBulkLoader)로 넣습니다.
INSERT IGNORE INTO attraction (content_id, content_type_id, title, addr, zipcode, tel, first_image, latitude, longitude, sido_code, gugun_code, overview, homepage, source, member_id, detail_updated_at, created_at, updated_at) VALUES ('126078',12,'광안리해수욕장','부산광역시 수영구 광안해변로 219 (광안동)','48303','','https://tong.visitkorea.or.kr/cms/resource_photo/46/4140046_image2_1.JPG',35.1531932737,129.1189760936,'26','500',NULL,'','TOUR_API',NULL,NULL,'2026-11-06 09:00:00','2026-11-06 09:00:00');
INSERT IGNORE INTO attraction (content_id, content_type_id, title, addr, zipcode, tel, first_image, latitude, longitude, sido_code, gugun_code, overview, homepage, source, member_id, detail_updated_at, created_at, updated_at) VALUES ('126081',12,'해운대해수욕장','부산광역시 해운대구 해운대해변로 264','48100','','https://tong.visitkorea.or.kr/cms/resource/47/4105447_image2_1.jpg',35.1590840227,129.1602785648,'26','350',NULL,'','TOUR_API',NULL,NULL,'2026-11-06 09:00:00','2026-11-06 09:00:00');
INSERT IGNORE INTO attraction (content_id, content_type_id, title, addr, zipcode, tel, first_image, latitude, longitude, sido_code, gugun_code, overview, homepage, source, member_id, detail_updated_at, created_at, updated_at) VALUES ('126435',12,'성산일출봉 [유네스코 세계자연유산]','제주특별자치도 서귀포시 성산읍 일출로 284-12','63643','','https://tong.visitkorea.or.kr/cms/resource_photo/26/3052926_image2_1.jpg',33.4580801942,126.9415003865,'50','130',NULL,'','TOUR_API',NULL,NULL,'2026-11-06 09:00:00','2026-11-06 09:00:00');
INSERT IGNORE INTO attraction (content_id, content_type_id, title, addr, zipcode, tel, first_image, latitude, longitude, sido_code, gugun_code, overview, homepage, source, member_id, detail_updated_at, created_at, updated_at) VALUES ('126451',12,'함덕해수욕장 (함덕 서우봉 해변)','제주특별자치도 제주시 조천읍 조함해안로 519-10','63333','','https://tong.visitkorea.or.kr/cms/resource/00/3354600_image2_1.jpg',33.5439000013,126.6683567720,'50','110',NULL,'','TOUR_API',NULL,NULL,'2026-11-06 09:00:00','2026-11-06 09:00:00');
INSERT IGNORE INTO attraction (content_id, content_type_id, title, addr, zipcode, tel, first_image, latitude, longitude, sido_code, gugun_code, overview, homepage, source, member_id, detail_updated_at, created_at, updated_at) VALUES ('126452',12,'만장굴 (제주도 국가지질공원)','제주특별자치도 제주시 구좌읍 만장굴길 182 (구좌읍)','63348','','https://tong.visitkorea.or.kr/cms/resource/55/3354155_image2_1.jpg',33.5280164989,126.7706646226,'50','110',NULL,'','TOUR_API',NULL,NULL,'2026-11-06 09:00:00','2026-11-06 09:00:00');
INSERT IGNORE INTO attraction (content_id, content_type_id, title, addr, zipcode, tel, first_image, latitude, longitude, sido_code, gugun_code, overview, homepage, source, member_id, detail_updated_at, created_at, updated_at) VALUES ('126508',12,'경복궁','서울특별시 종로구 사직로 161 (세종로)','03045','','https://tong.visitkorea.or.kr/cms/resource/98/3487598_image2_1.jpg',37.5760307000,126.9767218661,'11','110',NULL,'','TOUR_API',NULL,NULL,'2026-11-06 09:00:00','2026-11-06 09:00:00');
INSERT IGNORE INTO attraction (content_id, content_type_id, title, addr, zipcode, tel, first_image, latitude, longitude, sido_code, gugun_code, overview, homepage, source, member_id, detail_updated_at, created_at, updated_at) VALUES ('126510',12,'종묘 [유네스코 세계유산]','서울특별시 종로구 종로 157 (훈정동)','03135','','https://tong.visitkorea.or.kr/cms/resource_photo/57/4063057_image2_1.jpg',37.5709802173,126.9951311023,'11','110',NULL,'','TOUR_API',NULL,NULL,'2026-11-06 09:00:00','2026-11-06 09:00:00');
INSERT IGNORE INTO attraction (content_id, content_type_id, title, addr, zipcode, tel, first_image, latitude, longitude, sido_code, gugun_code, overview, homepage, source, member_id, detail_updated_at, created_at, updated_at) VALUES ('126537',12,'북촌한옥마을','서울특별시 종로구 계동길 37 (계동)','03059','','https://tong.visitkorea.or.kr/cms/resource/04/3304404_image2_1.jpg',37.5789989927,126.9866898118,'11','110',NULL,'','TOUR_API',NULL,NULL,'2026-11-06 09:00:00','2026-11-06 09:00:00');
INSERT IGNORE INTO attraction (content_id, content_type_id, title, addr, zipcode, tel, first_image, latitude, longitude, sido_code, gugun_code, overview, homepage, source, member_id, detail_updated_at, created_at, updated_at) VALUES ('126658',12,'태종대','부산광역시 영도구 전망로 24 (동삼동)','49127','','https://tong.visitkorea.or.kr/cms/resource/83/3506383_image2_1.jpg',35.0596949190,129.0798056912,'26','200',NULL,'','TOUR_API',NULL,NULL,'2026-11-06 09:00:00','2026-11-06 09:00:00');
INSERT IGNORE INTO attraction (content_id, content_type_id, title, addr, zipcode, tel, first_image, latitude, longitude, sido_code, gugun_code, overview, homepage, source, member_id, detail_updated_at, created_at, updated_at) VALUES ('127336',12,'우도','제주특별자치도 제주시 삼양고수물길 1','63365','','https://tong.visitkorea.or.kr/cms/resource/71/3554771_image2_1.jpg',33.5194704331,126.9510147412,'50','110',NULL,'','TOUR_API',NULL,NULL,'2026-11-06 09:00:00','2026-11-06 09:00:00');
INSERT IGNORE INTO attraction (content_id, content_type_id, title, addr, zipcode, tel, first_image, latitude, longitude, sido_code, gugun_code, overview, homepage, source, member_id, detail_updated_at, created_at, updated_at) VALUES ('127642',12,'창덕궁과 후원 [유네스코 세계유산]','서울특별시 종로구 율곡로 99 (와룡동)','03072','','https://tong.visitkorea.or.kr/cms/resource_photo/09/3511909_image2_1.jpg',37.5776507425,126.9902306310,'11','110',NULL,'','TOUR_API',NULL,NULL,'2026-11-06 09:00:00','2026-11-06 09:00:00');
INSERT IGNORE INTO attraction (content_id, content_type_id, title, addr, zipcode, tel, first_image, latitude, longitude, sido_code, gugun_code, overview, homepage, source, member_id, detail_updated_at, created_at, updated_at) VALUES ('127722',12,'안목해변','강원특별자치도 강릉시 창해로14번길 20-1','25556','','https://tong.visitkorea.or.kr/cms/resource/39/4145139_image2_1.jpg',37.7722617595,128.9482754051,'51','150',NULL,'','TOUR_API',NULL,NULL,'2026-11-06 09:00:00','2026-11-06 09:00:00');
INSERT IGNORE INTO attraction (content_id, content_type_id, title, addr, zipcode, tel, first_image, latitude, longitude, sido_code, gugun_code, overview, homepage, source, member_id, detail_updated_at, created_at, updated_at) VALUES ('127813',12,'섭지코지','제주특별자치도 서귀포시 성산읍 섭지코지로 262','63642','','https://tong.visitkorea.or.kr/cms/resource/60/4109160_image2_1.JPG',33.4236334564,126.9297312423,'50','130',NULL,'','TOUR_API',NULL,NULL,'2026-11-06 09:00:00','2026-11-06 09:00:00');
INSERT IGNORE INTO attraction (content_id, content_type_id, title, addr, zipcode, tel, first_image, latitude, longitude, sido_code, gugun_code, overview, homepage, source, member_id, detail_updated_at, created_at, updated_at) VALUES ('128526',12,'경주 동궁과 월지','경상북도 경주시 원화로 102 (인왕동)','38163','','https://tong.visitkorea.or.kr/cms/resource_photo/88/3020488_image2_1.JPG',35.8351582100,129.2283447039,'47','130',NULL,'','TOUR_API',NULL,NULL,'2026-11-06 09:00:00','2026-11-06 09:00:00');
INSERT IGNORE INTO attraction (content_id, content_type_id, title, addr, zipcode, tel, first_image, latitude, longitude, sido_code, gugun_code, overview, homepage, source, member_id, detail_updated_at, created_at, updated_at) VALUES ('128758',12,'경포해수욕장','강원특별자치도 강릉시 창해로 514 (안현동)','25460','','https://tong.visitkorea.or.kr/cms/resource/89/4145189_image2_1.jpg',37.8034055083,128.9102102476,'51','150',NULL,'','TOUR_API',NULL,NULL,'2026-11-06 09:00:00','2026-11-06 09:00:00');
INSERT IGNORE INTO attraction (content_id, content_type_id, title, addr, zipcode, tel, first_image, latitude, longitude, sido_code, gugun_code, overview, homepage, source, member_id, detail_updated_at, created_at, updated_at) VALUES ('129778',14,'국립경주박물관','경상북도 경주시 일정로 186','38171','','https://tong.visitkorea.or.kr/cms/resource/06/4097506_image2_1.JPG',35.8304796952,129.2283703803,'47','130',NULL,'','TOUR_API',NULL,NULL,'2026-11-06 09:00:00','2026-11-06 09:00:00');
INSERT IGNORE INTO attraction (content_id, content_type_id, title, addr, zipcode, tel, first_image, latitude, longitude, sido_code, gugun_code, overview, homepage, source, member_id, detail_updated_at, created_at, updated_at) VALUES ('1918639',12,'월정리해변(월정리해수욕장)','제주특별자치도 제주시 구좌읍 해맞이해안로 485','63358','','https://tong.visitkorea.or.kr/cms/resource/93/4075293_image2_1.jpg',33.5550461413,126.7982299577,'50','110',NULL,'','TOUR_API',NULL,NULL,'2026-11-06 09:00:00','2026-11-06 09:00:00');
INSERT IGNORE INTO attraction (content_id, content_type_id, title, addr, zipcode, tel, first_image, latitude, longitude, sido_code, gugun_code, overview, homepage, source, member_id, detail_updated_at, created_at, updated_at) VALUES ('2414791',12,'강릉커피거리','강원특별자치도 강릉시 창해로14번길 20-1','25556','','https://tong.visitkorea.or.kr/cms/resource/93/3557693_image2_1.jpg',37.7725952414,128.9473214455,'51','150',NULL,'','TOUR_API',NULL,NULL,'2026-11-06 09:00:00','2026-11-06 09:00:00');
INSERT IGNORE INTO attraction (content_id, content_type_id, title, addr, zipcode, tel, first_image, latitude, longitude, sido_code, gugun_code, overview, homepage, source, member_id, detail_updated_at, created_at, updated_at) VALUES ('264353',12,'인사동','서울특별시 종로구 인사동길 62 (관훈동)','03146','','https://tong.visitkorea.or.kr/cms/resource/03/3412103_image2_1.JPG',37.5754616322,126.9835230884,'11','110',NULL,'','TOUR_API',NULL,NULL,'2026-11-06 09:00:00','2026-11-06 09:00:00');
INSERT IGNORE INTO attraction (content_id, content_type_id, title, addr, zipcode, tel, first_image, latitude, longitude, sido_code, gugun_code, overview, homepage, source, member_id, detail_updated_at, created_at, updated_at) VALUES ('2672393',12,'해운대 블루라인파크','부산광역시 해운대구 청사포로 116 (중동)','48116','','https://tong.visitkorea.or.kr/cms/resource/99/3546099_image2_1.jpg',35.1612480120,129.1914003120,'26','350',NULL,'','TOUR_API',NULL,NULL,'2026-11-06 09:00:00','2026-11-06 09:00:00');
INSERT IGNORE INTO attraction (content_id, content_type_id, title, addr, zipcode, tel, first_image, latitude, longitude, sido_code, gugun_code, overview, homepage, source, member_id, detail_updated_at, created_at, updated_at) VALUES ('2684712',12,'흰여울문화마을','부산광역시 영도구 절영로 194 (영선동4가)','49081','','https://tong.visitkorea.or.kr/cms/resource/23/4111423_image2_1.jpg',35.0798897489,129.0435396078,'26','200',NULL,'','TOUR_API',NULL,NULL,'2026-11-06 09:00:00','2026-11-06 09:00:00');
INSERT IGNORE INTO attraction (content_id, content_type_id, title, addr, zipcode, tel, first_image, latitude, longitude, sido_code, gugun_code, overview, homepage, source, member_id, detail_updated_at, created_at, updated_at) VALUES ('894027',12,'안동 하회마을 [유네스코 세계유산]','경상북도 안동시 풍천면 전서로 186-8','36760','','https://tong.visitkorea.or.kr/cms/resource/62/4059762_image2_1.jpg',36.5506148855,128.5282935032,'47','170',NULL,'','TOUR_API',NULL,NULL,'2026-11-06 09:00:00','2026-11-06 09:00:00');

-- 여행계획 (F104) - total_distance 는 아래 UPDATE 에서 여행지 좌표로 계산
INSERT INTO trip_plan (plan_id, member_id, title, start_date, end_date, budget, memo, total_distance, created_at, updated_at) VALUES
(1, 'ssafy', '부산 바다 1박 2일', '2026-11-20', '2026-11-21', 250000, '1일차: 해운대 → 블루라인파크 해변열차 → 광안리 야경
2일차: 흰여울문화마을 산책 후 태종대 다누비 열차', 0, '2026-10-10 19:40:00', '2026-10-10 19:40:00'),
(2, 'travel01', '제주 동쪽 2박 3일', '2026-12-05', '2026-12-07', 480000, '렌터카 전기차 예약 완료. 충전소 탭에서 숙소 근처 충전소 확인하기
우도는 3일차 오전 배', 0, '2026-10-14 15:00:00', '2026-10-14 15:00:00'),
(3, 'gyeongju', '경주·안동 역사 여행', '2026-11-14', '2026-11-15', 180000, '첫날 저녁 동궁과 월지 야경, 둘째 날 아침 일찍 하회마을', 0, '2026-10-20 21:00:00', '2026-10-20 21:00:00'),
(4, 'seoulite', '서울 궁궐 당일치기', '2026-11-08', '2026-11-08', 50000, '통합관람권 구매. 점심은 인사동에서', 0, '2026-10-24 18:40:00', '2026-10-24 18:40:00'),
(5, 'ssafy', '강릉 커피 여행', '2026-12-12', '2026-12-13', 150000, '안목해변 카페거리에서 일출 보기 (일출 시각 확인!)', 0, '2026-11-01 10:20:00', '2026-11-01 10:20:00');

INSERT INTO trip_plan_place (plan_id, seq, content_id, day) VALUES
(1, 1, '126081', 1),
(1, 2, '2672393', 1),
(1, 3, '126078', 1),
(1, 4, '2684712', 2),
(1, 5, '126658', 2),
(2, 1, '126451', 1),
(2, 2, '1918639', 1),
(2, 3, '126452', 1),
(2, 4, '126435', 2),
(2, 5, '127813', 2),
(2, 6, '127336', 3),
(3, 1, '128526', 1),
(3, 2, '129778', 1),
(3, 3, '894027', 2),
(4, 1, '126508', 1),
(4, 2, '127642', 1),
(4, 3, '126510', 1),
(4, 4, '264353', 1),
(4, 5, '126537', 1),
(5, 1, '2414791', 1),
(5, 2, '127722', 1),
(5, 3, '128758', 2);

-- 여행지 순서대로 직선거리 합 (LAG 로 이전 여행지 좌표를 가져와 ST_Distance_Sphere, 서비스의 GeoUtil 과 같은 방식)
UPDATE trip_plan p
JOIN (
  SELECT plan_id, ROUND(SUM(dist)) AS total
  FROM (
    SELECT plan_id,
           ST_Distance_Sphere(POINT(longitude, latitude),
                              POINT(LAG(longitude) OVER w, LAG(latitude) OVER w)) AS dist
    FROM v_trip_plan_place
    WINDOW w AS (PARTITION BY plan_id ORDER BY seq)
  ) d
  GROUP BY plan_id
) t ON t.plan_id = p.plan_id
SET p.total_distance = t.total;

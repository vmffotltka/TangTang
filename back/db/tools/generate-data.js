// data.sql 생성기 - node gen.js <out>
const fs = require('fs');
const bcrypt = require('bcryptjs');

const out = [];
const q = (s) => (s === null || s === undefined ? 'NULL' : "'" + String(s).replace(/\\/g, '\\\\').replace(/'/g, "''") + "'");
const J = (o) => q(JSON.stringify(o));
let seed = 20261209;
const rnd = () => ((seed = (seed * 1103515245 + 12345) % 2147483648) / 2147483648);
const pick = (a) => a[Math.floor(rnd() * a.length)];
const shuffle = (a) => { const b = a.slice(); for (let i = b.length - 1; i > 0; i--) { const j = Math.floor(rnd() * (i + 1)); [b[i], b[j]] = [b[j], b[i]]; } return b; };

out.push(`-- =====================================================================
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
`);

// ---------------------------------------------------------------- 회원
// 다시 생성해도 회원 행이 바뀌지 않게 고정 해시를 씁니다 (FRESH_HASH=1 이면 새로 만듭니다).
const adminHash = process.env.FRESH_HASH ? bcrypt.hashSync('admin1234', 10) : '$2a$10$Cj/fb0zHiEXF2C.M7RumCe7SV5IJpeXuk2RUCFa1yT9pjoq6GtuLi';
const userHash = process.env.FRESH_HASH ? bcrypt.hashSync('pass1234', 10) : '$2a$10$GGd4.1lgYng5tfVGwE.NROrf9JnnJOXLGITAdeCsICV0dsi8Ys3ly';
const nicks = ['깻잎논쟁러', '탕수육찍먹파', '민트초코수호자', '정시퇴근요정', '더치페이장인', '양말뒤집개', '카톡읽씹금지', '배달팁감별사',
  '층간소음연구가', '우산반납러', '냉장고정리왕', '주말늦잠러', '단톡방관찰자', '분리수거반장', '택배지킴이', '라면물조절사',
  '에어컨27도파', '엘리베이터매너', '생일챙김러', '소소한판사',
  '반반치킨러', '우유먼저파', '주차선수호', '조용한방청객', '공정한한표', '커피셔틀', '기차창가석', '답장빠른편',
  '회식불참러', '물티슈챙김', '신발정리왕', '휴지심교체', '장바구니파', '알람다섯개', '월요병환자', '동네고양이',
  '버스앞자리', '계란반숙파', '조별과제장', '평화주의자'];
out.push('-- 회원 (관리자 1 + 배심원 40)');
out.push(`INSERT INTO member (member_id, email, password, nickname, role, created_at) VALUES
  (1, 'admin@court.kr', ${q(adminHash)}, '재판소관리자', 'ADMIN', DATE_SUB(@lw, INTERVAL 40 DAY)),
` + nicks.map((n, i) => `  (${i + 2}, 'user${String(i + 1).padStart(2, '0')}@court.kr', ${q(userHash)}, ${q(n)}, 'USER', DATE_SUB(@lw, INTERVAL ${60 - i} DAY))`).join(',\n') + ';\n');
const users = nicks.map((_, i) => i + 2);

// ---------------------------------------------------------------- 사건
// d: 지난주 월요일 기준 선고일 오프셋(일). 음수면 그 이전 주.
const cases = [
  { t: '친구 생일 선물, 받은 만큼 돌려줘야 하나', c: '친구', d: 0,
    s: '원고는 피고 생일에 5만 원 상당의 향수를 선물했으나 피고는 원고 생일에 1만 원 기프티콘을 보냈다.',
    p: ['3월에 피고 생일 선물로 5만 원짜리 향수를 직접 골라 줬다.', '내 생일에는 카톡으로 1만 원 커피 기프티콘만 왔다.', '금액보다 성의 차이가 서운하다는 걸 인정받고 싶다.'],
    dd: ['선물은 주고 싶은 만큼 주는 것이지 거래가 아니다.', '그 달에 이사를 해서 형편이 어려웠다.', '생일 당일 0시에 제일 먼저 축하 메시지를 보냈다.'],
    r: 'D', o: '피고는 원고에게 다음 만남에서 진심을 담은 손편지를 건넨다. 선물 금액의 차액을 지급할 의무는 없다.',
    rs: [['선물에 반대급부 의무가 있는가', '선물은 증여의 성격을 가지며 같은 금액으로 답례할 법적 · 관습적 의무는 인정되지 않는다.'], ['성의 표시가 부족했는가', '피고가 당일 가장 먼저 축하했고 형편이 어려웠던 사정을 고려하면 성의가 없었다고 보기 어렵다.']],
    pen: '피고는 손편지 한 장을 쓴다', v: [9, 6, 3], up: 41, dn: 6 },
  { t: '탕수육 소스, 묻지도 않고 부어 버린 동기', c: '음식', d: 1,
    s: '회식 자리에서 피고가 원고에게 묻지 않고 탕수육 전체에 소스를 부어 원고가 먹지 못했다.',
    p: ['회식에서 탕수육이 나오자마자 피고가 소스를 전부 부었다.', '나는 찍먹파라 거의 먹지 못했다.', '공용 음식은 먼저 물어보는 게 기본 예절이다.'],
    dd: ['8명이 있었고 대부분 부먹을 원하는 분위기였다.', '소스가 식으면 맛이 없어 빨리 부은 것이다.', '나중에 원고 몫으로 군만두를 따로 시켜 줬다.'],
    r: 'P', o: '피고는 원고에게 탕수육 작은 접시 하나를 사되 소스는 따로 담아 제공한다.',
    rs: [['공용 음식에 소스를 부은 행위가 예절에 어긋나는가', '여러 사람이 먹는 음식의 조리 방식을 바꾸기 전에는 동석자의 의사를 묻는 것이 통상의 예절이다.'], ['군만두로 손해가 회복되었는가', '군만두는 탕수육과 다른 음식이므로 원고의 손해를 온전히 회복했다고 보기 어렵다.']],
    pen: '피고는 탕수육 소 한 접시를 사되 소스는 따로 낸다', v: [12, 4, 2], up: 77, dn: 9 },
  { t: '퇴근 10분 전 업무 지시, 받아야 하나', c: '직장', d: 1,
    s: '피고(팀장)가 퇴근 10분 전에 다음 날 오전까지의 보고서 수정을 지시해 원고가 1시간 늦게 퇴근했다.',
    p: ['오후 5시 50분에 다음 날 9시까지 보고서를 고치라는 메신저를 받았다.', '그 주에만 세 번째였다.', '급한 일이면 오후에 미리 알려 주었어야 한다.'],
    dd: ['임원 보고 일정이 그날 오후 5시 30분에 갑자기 앞당겨졌다.', '수정 범위는 표 두 개였다.', '다음 날 오전 늦게 출근해도 된다고 말했다.'],
    r: 'SETTLE', o: '원고와 피고는 급한 지시가 생기면 이유와 예상 소요 시간을 함께 알리기로 합의한다.',
    rs: [['퇴근 직전 지시가 부당한가', '피고에게 일정 변경이라는 사정이 있었으나 같은 주에 반복된 점은 원고의 부담을 키웠다.'], ['보상이 있었는가', '늦은 출근 허용은 일부 보상이 되지만 사전에 합의된 것은 아니었다.']],
    pen: '피고는 팀 회의에서 지시 규칙을 먼저 제안한다', v: [8, 3, 9], up: 63, dn: 5 },
  { t: '더치페이 계산, 술 안 마신 사람도 똑같이?', c: '돈', d: 2,
    s: '모임 회비를 1/N로 나누자 술을 마시지 않은 원고가 술값을 빼 달라고 요구했다.',
    p: ['총 24만 원 중 술값이 9만 원이었다.', '나는 운전 때문에 음료수만 마셨다.', '술값은 마신 사람끼리 나누는 게 공정하다.'],
    dd: ['처음부터 1/N로 하자고 정하고 모였다.', '원고도 안주는 똑같이 먹었다.', '계산이 끝난 뒤에 말을 꺼냈다.'],
    r: 'P', o: '피고 측 참석자들은 원고에게 술값 해당분 1만 5천 원을 돌려준다.',
    rs: [['사전 합의가 술값까지 포함하는가', '1/N 합의는 통상 함께 소비한 비용을 전제로 하며 한 사람이 전혀 소비하지 않은 품목까지 포함한다고 보기 어렵다.'], ['원고의 문제 제기가 늦었는가', '계산 직후 바로 이의를 제기했으므로 늦었다고 보기 어렵다.']],
    pen: '피고는 다음 모임에서 원고의 음료를 산다', v: [11, 5, 2], up: 58, dn: 7 },
  { t: '층간소음, 밤 10시 세탁기는 괜찮나', c: '이웃', d: 2,
    s: '아래층 원고가 위층 피고에게 밤 10시 이후 세탁기 사용을 자제해 달라고 요구했다.',
    p: ['일주일에 4~5번 밤 10시 반쯤 탈수 소리가 울린다.', '아이가 그 소리에 자주 깬다.', '관리규약에 밤 10시 이후 소음 자제가 있다.'],
    dd: ['맞벌이라 퇴근 후에만 빨래를 할 수 있다.', '방진 패드를 이미 깔았다.', '탈수는 10분 정도로 짧다.'],
    r: 'P', o: '피고는 평일 밤 10시 이후 세탁기 탈수를 하지 않는다. 다만 주말에는 밤 10시 30분까지 허용한다.',
    rs: [['관리규약 위반 여부', '공동주택 관리규약상 야간 소음 자제 조항이 있으므로 반복적 야간 사용은 규약 취지에 어긋난다.'], ['피고의 노력', '방진 패드 설치는 인정되나 소음이 여전히 전달되는 이상 시간 조정이 필요하다.']],
    pen: '피고는 아래층에 귤 한 봉지를 건넨다', v: [10, 6, 3], up: 49, dn: 8 },
  { t: '카톡 읽고 이틀 동안 답장 안 한 연인', c: '연애', d: 3,
    s: '원고가 보낸 메시지를 피고가 읽고도 이틀간 답하지 않아 다툼이 생겼다.',
    p: ['토요일 저녁 약속을 묻는 카톡을 금요일에 보냈다.', '읽음 표시는 떴는데 일요일까지 답이 없었다.', '바쁘면 바쁘다고 한마디는 할 수 있었다.'],
    dd: ['금요일부터 회사 워크숍이라 정신이 없었다.', '워크숍 간다고 미리 말해 두었다.', '돌아와서 바로 전화했다.'],
    r: 'D', o: '원고의 청구를 기각한다. 다만 피고는 앞으로 일정이 있을 때 짧은 답이라도 남기도록 노력한다.',
    rs: [['답장 지연이 무시에 해당하는가', '피고가 워크숍 일정을 미리 알렸으므로 연락이 어려운 사정을 원고도 알 수 있었다.'], ['사후 조치', '피고가 돌아와 곧바로 전화한 것은 관계를 소홀히 하지 않았다는 사정으로 볼 수 있다.']],
    pen: '피고는 다음 데이트 장소를 원고가 고르게 한다', v: [6, 10, 3], up: 88, dn: 12 },
  { t: '공용 냉장고 내 푸딩을 먹은 룸메이트', c: '생활', d: 3,
    s: '피고가 공용 냉장고에 있던 원고의 푸딩을 이름표가 없다는 이유로 먹었다.',
    p: ['편의점에서 산 푸딩 두 개를 냉장고에 넣어 뒀다.', '하루 만에 둘 다 사라졌다.', '공용 물건이 아니란 건 누가 봐도 알 수 있다.'],
    dd: ['이름표를 붙이기로 한 규칙이 있었다.', '전에 원고도 내 음료를 마신 적이 있다.', '사과하고 바로 같은 푸딩을 사 왔다.'],
    r: 'SETTLE', o: '원고와 피고는 이름표 규칙을 다시 확인하고 각자 칸을 나누어 쓴다. 푸딩 문제는 피고가 이미 사 온 것으로 갈음한다.',
    rs: [['이름표 규칙의 효력', '두 사람이 정한 규칙이 있으므로 이름표가 없는 물건에 대한 기대 보호는 약해진다.'], ['원상회복', '피고가 같은 푸딩을 사 와 손해는 이미 회복되었다.']],
    pen: '두 사람이 함께 냉장고 정리를 한다', v: [5, 4, 10], up: 35, dn: 3 },
  { t: '부모님 용돈, 형제끼리 똑같이 내야 하나', c: '가족', d: 4,
    s: '원고(형)는 매달 부모님 용돈을 똑같이 나누자고 하지만 피고(동생)는 소득 비율로 내자고 한다.',
    p: ['매달 부모님께 60만 원을 드리고 있다.', '지금까지 내가 40만 원, 동생이 20만 원을 냈다.', '이제 동생도 취업했으니 반반이 맞다.'],
    dd: ['내 월급은 형의 절반 수준이다.', '부모님 병원 동행은 주로 내가 한다.', '금액보다 사정에 맞추는 게 가족이다.'],
    r: 'SETTLE', o: '원고와 피고는 용돈을 소득 비율로 나누되 병원 동행 등 시간을 쓰는 일은 번갈아 맡는다.',
    rs: [['균등 분담 의무가 있는가', '형제 사이에 균등 분담을 정한 약정이 없어 어느 한쪽 기준을 강제하기 어렵다.'], ['비금전적 기여', '병원 동행 같은 시간 기여도 부양의 한 형태로 평가할 수 있다.']],
    pen: '두 사람이 다음 명절 장보기를 함께 한다', v: [6, 5, 9], up: 52, dn: 4 },
  { t: '빌려 간 우산, 비 그친 뒤 안 돌려준 동료', c: '직장', d: 4,
    s: '피고가 원고의 장우산을 빌려 간 뒤 2주째 돌려주지 않고 있다.',
    p: ['비 오는 날 퇴근하는 피고에게 장우산을 빌려줬다.', '두 번 말했는데 "내일 줄게"라고만 했다.', '그 사이 비가 와서 편의점 우산을 샀다.'],
    dd: ['집에 두고 계속 깜빡했다.', '고의는 전혀 없다.', '편의점 우산값은 줄 수 있다.'],
    r: 'P', o: '피고는 원고에게 우산을 내일 출근 시 반환하고 편의점 우산값 5천 원을 지급한다.',
    rs: [['반환 의무 지체', '빌린 물건은 약속한 때 돌려주어야 하며 두 번의 요청 뒤에도 반환하지 않은 것은 지체에 해당한다.'], ['손해 범위', '반환 지체로 원고가 산 편의점 우산값은 직접 손해로 볼 수 있다.']],
    pen: '피고는 우산에 고맙다는 포스트잇을 붙여 돌려준다', v: [15, 2, 1], up: 66, dn: 4 },
  { t: '에어컨 온도, 18도 vs 27도', c: '생활', d: 5,
    s: '사무실 에어컨 온도를 두고 더위를 타는 원고와 추위를 타는 피고가 다투었다.',
    p: ['오후에 사무실이 30도 가까이 올라간다.', '18도로 낮추면 피고가 바로 27도로 올린다.', '더위 때문에 업무 집중이 안 된다.'],
    dd: ['에어컨 바로 아래 자리라 너무 춥다.', '카디건을 입어도 손이 시리다.', '적정 실내 온도는 26도 안팎이라고 들었다.'],
    r: 'SETTLE', o: '원고와 피고는 설정 온도를 24도로 하고 피고 자리에 바람막이를 설치한다.',
    rs: [['어느 온도가 적정한가', '권장 냉방 온도와 두 사람의 체감 차이를 함께 고려하면 한쪽 기준을 그대로 받아들이기 어렵다.'], ['자리 배치', '피고 자리가 송풍구 바로 아래인 구조적 사정이 갈등을 키웠다.']],
    pen: '두 사람이 바람막이 설치 비용을 반씩 낸다', v: [9, 4, 7], up: 92, dn: 6 },
  { t: '단톡방 투표 없이 정한 여행지', c: '친구', d: 5,
    s: '피고가 단톡방에서 투표 없이 여행지를 정하고 숙소를 예약해 원고가 반발했다.',
    p: ['여행지를 투표로 정하자고 했다.', '피고가 하루 만에 강릉 숙소를 예약해 버렸다.', '나는 부산을 원했고 의견을 낼 기회가 없었다.'],
    dd: ['이틀 동안 아무도 의견을 안 냈다.', '숙소가 마감될 것 같아 급히 예약했다.', '예약 전에 단톡방에 "강릉 어때?"라고 물었다.'],
    r: 'D', o: '원고의 청구를 기각한다. 다음 여행지는 원고가 먼저 제안한다.',
    rs: [['절차상 문제', '피고가 예약 전 단톡방에 의견을 물었고 이틀간 반응이 없었던 점을 고려하면 일방적 결정으로 보기 어렵다.'], ['예약의 긴급성', '숙소 마감 우려는 합리적인 사정이다.']],
    pen: '피고는 여행 첫날 커피를 산다', v: [5, 11, 2], up: 44, dn: 7 },
  { t: '배달 음식 마지막 한 조각의 주인', c: '음식', d: 6,
    s: '함께 시킨 피자의 마지막 조각을 피고가 묻지 않고 먹어 다툼이 생겼다.',
    p: ['피자 8조각 중 나는 2조각밖에 못 먹었다.', '피고는 이미 4조각을 먹었다.', '마지막 조각은 덜 먹은 사람에게 묻는 게 예의다.'],
    dd: ['원고가 배부르다고 해서 먹었다.', '피자값은 내가 더 냈다.', '마지막 조각에 정해진 주인은 없다.'],
    r: 'P', o: '피고는 원고에게 다음 배달 때 원고가 고른 사이드 메뉴 하나를 산다.',
    rs: [['배부르다는 말의 의미', '원고가 배부르다고 한 시점과 마지막 조각을 먹은 시점 사이에 차이가 있어 포기 의사로 보기 어렵다.'], ['분배의 형평', '먹은 양의 차이가 커서 마지막 조각은 덜 먹은 쪽에 먼저 권하는 것이 형평에 맞다.']],
    pen: '피고는 다음 배달 때 사이드 메뉴를 산다', v: [9, 6, 3], up: 71, dn: 10 },
  { t: '중고 거래, 직거래 약속 30분 지각', c: '돈', d: -5,
    s: '중고 거래 직거래에 피고가 30분 늦게 나타나 원고가 택시비를 요구했다.',
    p: ['약속 시간에 맞춰 나갔는데 30분을 기다렸다.', '다음 일정 때문에 택시를 탔다.', '늦는다는 연락도 없었다.'],
    dd: ['지하철이 지연되었다.', '도착해서 사과했다.', '가격을 2천 원 깎아 줬다.'],
    r: 'P', o: '피고는 원고에게 택시비 중 기본요금 4,800원을 지급한다.',
    rs: [['지각에 대한 책임', '지하철 지연은 불가피한 사정이나 늦는다는 연락을 하지 않은 점은 피고의 책임이다.'], ['손해 범위', '가격 할인은 일부 보상이지만 택시비 전부를 갈음하지는 않는다.']],
    pen: '피고는 다음 거래에서 10분 먼저 도착한다', v: [10, 5, 3], up: 33, dn: 4 },
  { t: '엘리베이터 잡아 두기, 몇 초까지 괜찮나', c: '이웃', d: -6,
    s: '피고가 이삿짐을 옮기며 엘리베이터를 수시로 잡아 두어 원고가 출근에 늦었다.',
    p: ['아침 8시에 엘리베이터가 15분 동안 오지 않았다.', '안내문도 없이 이사를 했다.', '결국 계단으로 12층을 내려갔다.'],
    dd: ['관리사무소에 이사 신고를 했다.', '아침 시간을 피하려 했지만 업체 일정이 그랬다.', '중간중간 엘리베이터를 보내 주었다.'],
    r: 'SETTLE', o: '피고는 원고에게 사과하고, 관리사무소는 이사 시 출근 시간대 사용 제한 안내문을 붙인다.',
    rs: [['이사 신고의 효력', '관리사무소 신고는 했으나 주민 안내가 없어 다른 주민이 대비할 수 없었다.'], ['출근 시간대 이용', '출근 시간대 장시간 점유는 다른 주민의 불편이 크다.']],
    pen: '피고는 엘리베이터에 감사 인사문을 붙인다', v: [6, 4, 8], up: 27, dn: 3 },
  { t: '결혼식 축의금, 5만 원 vs 10만 원', c: '친구', d: -9,
    s: '원고는 피고 결혼식에 10만 원을 냈는데 피고는 원고 결혼식에 5만 원을 냈다.',
    p: ['3년 전 피고 결혼식에 10만 원을 냈다.', '이번 내 결혼식에 피고는 5만 원을 냈다.', '받은 만큼 돌려주는 게 상식이다.'],
    dd: ['육아휴직 중이라 수입이 줄었다.', '가족 셋이 와서 밥을 먹지 않고 갔다.', '축의금은 마음의 표시다.'],
    r: 'D', o: '원고의 청구를 기각한다.',
    rs: [['축의금의 성격', '축의금은 증여이며 같은 금액으로 답할 법적 의무는 없다.'], ['피고의 사정', '수입 감소와 식사를 하지 않은 점을 고려하면 성의가 없었다고 보기 어렵다.']],
    pen: '피고는 원고 부부를 집들이에 초대한다', v: [11, 6, 2], up: 95, dn: 14 },
  { t: '헬스장 기구 독점, 휴대폰 보며 20분', c: '생활', d: -12,
    s: '피고가 헬스장 벤치에서 휴대폰을 보며 오래 쉬어 원고가 기다렸다.',
    p: ['벤치프레스를 쓰려고 20분을 기다렸다.', '피고는 세트 사이에 계속 휴대폰을 봤다.', '같이 쓰자고 물어봤는데 거절했다.'],
    dd: ['세트 간 휴식 3분은 정상이다.', '헬스장에 사용 시간 규칙이 없다.', '원고가 너무 가까이서 기다려 불편했다.'],
    r: 'P', o: '피고는 붐비는 시간대에 기구를 번갈아 쓰자는 요청을 받아들인다.',
    rs: [['기구 사용 매너', '규칙이 없더라도 붐비는 시간대에는 번갈아 쓰는 것이 공동 시설 이용의 통상적 매너다.'], ['원고의 태도', '가까이서 기다린 점은 불편을 줄 수 있으나 피고의 장시간 사용을 정당화하지는 않는다.']],
    pen: '피고는 원고에게 단백질 음료 하나를 산다', v: [12, 5, 1], up: 46, dn: 5 },
];
const pending = [
  // 심리 중: 투표 마감 지남 → 판결 확정 Job 대상
  { t: '반려견 산책 중 다른 집 화단에 들어간 개', c: '이웃', status: 'DELIBERATING', deadline: 'DATE_SUB(NOW(), INTERVAL 1 HOUR)',
    s: '원고는 피고의 반려견이 화단 꽃을 밟았다며 보상을 요구했다.',
    p: ['피고의 강아지가 우리 집 화단에 들어가 튤립 세 송이를 꺾었다.', '목줄이 너무 길었다.', '꽃값 1만 5천 원을 받고 싶다.'],
    dd: ['화단 울타리가 없어서 경계를 몰랐다.', '바로 사과하고 흙을 정리했다.', '꽃은 이미 시들어 가던 상태였다.'], v: [7, 4, 3], up: 22, dn: 2 },
  { t: '조별 과제 무임승차, 이름 빼도 되나', c: '직장', status: 'DELIBERATING', deadline: 'DATE_SUB(NOW(), INTERVAL 30 MINUTE)',
    s: '원고는 과제에 거의 참여하지 않은 피고의 이름을 최종 보고서에서 빼려 한다.',
    p: ['피고는 회의에 4번 중 1번만 왔다.', '맡은 자료 조사도 기한을 넘겼다.', '이름을 빼는 게 공정하다.'],
    dd: ['그 기간에 가족이 입원해 있었다.', '발표 자료 디자인은 내가 다 했다.', '이름을 빼면 성적에 큰 불이익이 있다.'], v: [6, 3, 6], up: 31, dn: 3 },
  // 심리 중: 투표 진행 중
  { t: '전 애인에게 받은 선물, 돌려줘야 하나', c: '연애', status: 'DELIBERATING', deadline: 'DATE_ADD(NOW(), INTERVAL 20 HOUR)',
    s: '헤어진 뒤 원고가 피고에게 커플링을 돌려 달라고 요구했다.',
    p: ['커플링은 내가 40만 원을 주고 맞췄다.', '헤어지면 돌려주기로 농담처럼 말한 적이 있다.', '다른 선물은 괜찮지만 반지는 돌려받고 싶다.'],
    dd: ['선물로 받은 것이니 내 것이다.', '농담을 약속으로 볼 수는 없다.', '나도 원고에게 시계를 선물했다.'], v: [3, 4, 1], up: 54, dn: 6 },
];

const ROUND = ['', '모두진술', '반박', '최종변론'];
const opinions = {
  P: ['원고 쪽 사정이 더 구체적이다', '먼저 물어보는 게 기본이라고 본다', '반복된 행동이라 원고 편', '약속을 어긴 쪽 책임이 크다', '원고가 손해를 본 게 분명하다'],
  D: ['피고에게 납득할 사정이 있었다', '이 정도는 서로 이해할 일', '원고가 너무 예민한 것 같다', '사전 합의를 따랐으니 피고 편', '피고가 이미 사과했다'],
  SETTLE: ['둘 다 조금씩 양보하면 될 일', '규칙을 새로 정하는 게 답', '누가 이겨도 관계만 상한다', '서로 사정이 있으니 화해 권고', '반반 책임이라고 본다'],
};
const caseIds = [];
let caseId = 0, stmtId = 0, itemId = 0, voteId = 0;
const eloEvents = []; // 선고된 사건의 투표 - 선고 순서대로 Elo 를 미리 정산합니다
const caseRows = [], stmtRows = [], itemRows = [], argRows = [], voteRows = [], verdictRows = [], reactionRows = [], commentRows = [];

function addParties(cs, at, opts) {
  const [pl, df] = shuffle(users).slice(0, 2);
  cs.pl = pl; cs.df = df;
  return { pl, df };
}

function addStatements(id, cs, at) {
  for (const [side, facts] of [['P', cs.p], ['D', cs.dd]]) {
    stmtId++;
    stmtRows.push(`(${stmtId}, ${id}, '${side}', 0, 1, ${at}, NULL, 0)`);
    facts.forEach((f, i) => { itemId++; itemRows.push(`(${itemId}, ${stmtId}, 'FACT', ${q(['WHEN', 'WHAT', 'WANT'][i])}, ${q(f)}, ${i})`); });
  }
}

function addArguments(id, cs, at) {
  for (let r = 1; r <= 3; r++) {
    for (const side of ['P', 'D']) {
      const mine = side === 'P' ? cs.p : cs.dd, other = side === 'P' ? cs.dd : cs.p, who = side === 'P' ? '원고' : '피고', opp = side === 'P' ? '피고' : '원고';
      let content, summary;
      if (r === 1) {
        content = `재판장님, ${who} 측 변호인입니다. 이 사건의 핵심은 "${mine[0]}"라는 사실에서 출발합니다. 진술서에 적힌 대로 ${mine[1]} ${who}이 바라는 것은 분명합니다. ${mine[2]} 배심원 여러분께서는 이 세 가지 사실을 차례로 살펴 주시기 바랍니다.`;
        summary = [mine[0], mine[1], mine[2]];
      } else if (r === 2) {
        content = `${opp} 측은 "${other[0]}"라고 주장합니다. 그러나 그 사정이 있었다고 해서 ${who}의 입장이 사라지지는 않습니다. ${opp} 측이 말한 "${other[1]}" 역시 ${who}의 주장인 "${mine[1]}"을 반박하지 못합니다. 오히려 ${mine[2]}`;
        summary = [`${opp} 주장: ${other[0]}`, `그 사정만으로는 ${who} 입장을 뒤집지 못함`, mine[2]];
      } else {
        content = `마지막으로 정리하겠습니다. 첫째, ${mine[0]} 둘째, ${mine[1]} 셋째, ${opp} 측의 주장은 사정 설명일 뿐 책임을 덜어 주지 않습니다. 배심원 여러분께서 상식에 비추어 ${who}의 손을 들어 주시기를 요청드립니다.`;
        summary = [mine[0], mine[1], `${who} 승소 요청`];
      }
      argRows.push(`(${id}, '${side}', ${r}, ${q(content)}, ${q(summary.join("\n"))}, NULL, DATE_ADD(${at}, INTERVAL ${r * 10 + (side === 'D' ? 1 : 0)} MINUTE))`);
    }
  }
}

function addVotes(id, cs, at, counts) {
  const voters = shuffle(users.filter((u) => u !== cs.pl && u !== cs.df));
  const choices = [...Array(counts[0]).fill('P'), ...Array(counts[1]).fill('D'), ...Array(counts[2]).fill('SETTLE')];
  const ids = [];
  choices.forEach((ch, i) => {
    voteId++; ids.push(voteId);
    const like = Math.floor(rnd() * 12), dislike = Math.floor(rnd() * 4);
    voteRows.push(`(${voteId}, ${id}, ${voters[i]}, '${ch}', ${q(pick(opinions[ch]))}, ${like}, ${dislike}, 0, DATE_ADD(${at}, INTERVAL ${60 + i * 7} MINUTE))`);
  });
  return voters.slice(0, choices.length);
}

function addReactions(id, up, down) {
  // reaction 은 (사건, 회원) 당 1건이라 회원 수(20)까지만 실제 행으로 넣고, 집계값(up_count) 은 trial_case 에 그대로 둡니다.
  const rs = shuffle(users).slice(0, Math.min(users.length, 10 + Math.floor(rnd() * 15)));
  rs.forEach((m, i) => reactionRows.push(`('CASE', ${id}, ${m}, ${i < rs.length - 2 ? 1 : 0})`));
}

cases.forEach((cs) => {
  const id = ++caseId; caseIds.push(id);
  addParties(cs);
  const sent = `DATE_ADD(@lw, INTERVAL ${cs.d * 24 + 18} HOUR)`;
  const created = `DATE_SUB(${sent}, INTERVAL 50 HOUR)`;
  const argAt = `DATE_SUB(${sent}, INTERVAL 30 HOUR)`;
  const voteDeadline = `DATE_SUB(${sent}, INTERVAL 1 HOUR)`;
  caseRows.push(`(${id}, CONCAT(YEAR(${created}), '가소', ${id}), ${q(cs.t)}, ${q(cs.c)}, ${q(cs.s)}, 'PUBLIC', 'SENTENCED', ${cs.pl}, ${cs.df}, NULL, NULL, ${voteDeadline}, 3, ${cs.up}, ${cs.dn}, 0, ${cs.up * 4 + 37}, NULL, 0, 0, ${sent}, ${created})`);
  addStatements(id, cs, `DATE_ADD(${created}, INTERVAL 3 HOUR)`);
  addArguments(id, cs, argAt);
  const voted = addVotes(id, cs, argAt, cs.v);
  addReactions(id);
  const [P, D, S] = cs.v;
  const max = Math.max(P, D, S);
  const jury = P === max ? 'P' : D === max ? 'D' : 'SETTLE';
  const picks = [...Array(P).fill('P'), ...Array(D).fill('D'), ...Array(S).fill('SETTLE')];
  eloEvents.push({ at: cs.d * 24 + 18, sentExpr: sent, jury, caseId: id, votes: voted.map((m, i) => [m, picks[i]]) });
  const reasons = cs.rs.map(([issue, judgment]) => ({ issue, judgment }));
  // JudgePlanner 가 남기는 형식과 같게 (단계별 문자열)
  const trace = [
    '1. getCaseSummary, getStatement(A/B 익명), getArguments',
    `2. extractIssues → ${reasons.length}개 [TASTE, PROMISE]`,
    `3. searchPrecedents x${reasons.length} → 판례 0건`,
    '4. [TASTE] 취향 · 약속 쟁점 - webSearch, getPublicStats 건너뜀',
    '5. getCategoryStats(' + cs.c + ')',
    '6. judge → 판결문 작성',
  ];
  verdictRows.push(`(${id}, 1, '${cs.r}', ${q(cs.o)}, ${J(reasons)}, ${q(cs.pen)}, '[]', '[]', ${J(trace)}, '${jury}', ${P}, ${D}, ${S}, ${jury === cs.r ? 1 : 0}, ${sent})`);
  ['재밌는 사건이네요', '저도 비슷한 일 있었어요', '판결 납득됩니다', '민심이랑 판사가 갈렸네', '다음 사건도 기대됩니다'].slice(0, 2 + Math.floor(rnd() * 3))
    .forEach((t, i) => commentRows.push(`('CASE', ${id}, ${pick(users)}, ${q(t)}, 0, DATE_ADD(${sent}, INTERVAL ${i * 13 + 5} MINUTE))`));
});

pending.forEach((cs) => {
  const id = ++caseId;
  addParties(cs);
  const created = `DATE_SUB(NOW(), INTERVAL 30 HOUR)`;
  const argAt = `DATE_SUB(NOW(), INTERVAL 26 HOUR)`;
  caseRows.push(`(${id}, CONCAT(YEAR(${created}), '가소', ${id}), ${q(cs.t)}, ${q(cs.c)}, ${q(cs.s)}, 'PUBLIC', '${cs.status}', ${cs.pl}, ${cs.df}, NULL, NULL, ${cs.deadline}, 3, ${cs.up}, ${cs.dn}, 0, ${cs.up * 3 + 11}, NULL, 0, 0, NULL, ${created})`);
  addStatements(id, cs, `DATE_ADD(${created}, INTERVAL 2 HOUR)`);
  addArguments(id, cs, argAt);
  addVotes(id, cs, argAt, cs.v);
  addReactions(id);
});

// 변론 중 (1라운드만 진행, 10분 지남 → 국선변호인 Job 의 advanceDebate 대상)
{
  const id = ++caseId;
  const cs = { t: '회사 탕비실 커피, 혼자 다 마신 신입', c: '직장', s: '원고는 탕비실 캡슐 커피를 하루 여섯 개씩 마시는 피고에게 자제를 요구했다.',
    p: ['캡슐이 매주 화요일이면 바닥난다.', '피고가 하루 여섯 개씩 가져가는 걸 봤다.', '1인 하루 두 개 정도로 정하자.'],
    dd: ['회사 복지라 개수 제한 공지가 없었다.', '야근이 많아 커피가 필요했다.', '규칙이 생기면 따르겠다.'] };
  addParties(cs);
  const created = `DATE_SUB(NOW(), INTERVAL 5 HOUR)`;
  caseRows.push(`(${id}, CONCAT(YEAR(${created}), '가소', ${id}), ${q(cs.t)}, ${q(cs.c)}, ${q(cs.s)}, 'PRIVATE', 'ARGUING', ${cs.pl}, ${cs.df}, NULL, NULL, NULL, 1, 12, 1, 0, 40, NULL, 0, 0, NULL, ${created})`);
  addStatements(id, cs, `DATE_ADD(${created}, INTERVAL 1 HOUR)`);
  ['P', 'D'].forEach((side, k) => {
    const mine = side === 'P' ? cs.p : cs.dd, who = side === 'P' ? '원고' : '피고';
    argRows.push(`(${id}, '${side}', 1, ${q(`재판장님, ${who} 측 변호인입니다. ${mine.join(' ')}`)}, ${q(mine.join("\n"))}, NULL, DATE_SUB(NOW(), INTERVAL ${60 - k} MINUTE))`);
  });
}
// 피고 무응답 (응답 기한 지남, 원고 진술서만 확정 → 국선변호인 배정 대상)
{
  const id = ++caseId;
  const cs = { t: '빌려준 게임기, 석 달째 감감무소식', c: '친구', s: '원고는 피고에게 빌려준 게임기를 석 달째 돌려받지 못했다.',
    p: ['여름휴가 때 피고에게 게임기를 빌려줬다.', '세 번 연락했지만 답이 없다.', '게임기와 함께 사과를 받고 싶다.'], dd: [] };
  const [pl, df] = shuffle(users).slice(0, 2);
  const created = `DATE_SUB(NOW(), INTERVAL 30 HOUR)`;
  caseRows.push(`(${id}, CONCAT(YEAR(${created}), '가소', ${id}), ${q(cs.t)}, ${q(cs.c)}, ${q(cs.s)}, 'PRIVATE', 'CONSULTING', ${pl}, ${df}, 'GAME0DEMO01', DATE_SUB(NOW(), INTERVAL 6 HOUR), NULL, 0, 5, 0, 0, 9, NULL, 0, 0, NULL, ${created})`);
  stmtId++;
  stmtRows.push(`(${stmtId}, ${id}, 'P', 0, 1, DATE_ADD(${created}, INTERVAL 1 HOUR), NULL, 0)`);
  cs.p.forEach((f, i) => { itemId++; itemRows.push(`(${itemId}, ${stmtId}, 'FACT', ${q(['WHEN', 'WHAT', 'WANT'][i])}, ${q(f)}, ${i})`); });
}
// 접수만 된 사건 (피고 초대 대기)
{
  const id = ++caseId;
  const pl = users[0];
  caseRows.push(`(${id}, CONCAT(YEAR(NOW()), '가소', ${id}), '아침마다 내 자리에 앉아 있는 옆 팀 동료', '직장', '원고 출근 전 피고가 원고 자리의 듀얼 모니터를 쓰고 있다.', 'PRIVATE', 'FILED', ${pl}, NULL, 'DESKDEMO002', DATE_ADD(NOW(), INTERVAL 20 HOUR), NULL, 0, 2, 0, 0, 3, NULL, 0, 0, NULL, DATE_SUB(NOW(), INTERVAL 4 HOUR))`);
}

// 시연 재판 (실제 재판처럼 쓴 24건) - demo-trials.js. 기존 사건의 난수 순서는 건드리지 않습니다.
const demo = require('./demo-trials')({ q, J, users, start: { caseId, stmtId, itemId, voteId }, eloEvents });
({ caseId, stmtId, itemId, voteId } = demo.next);
caseRows.push(...demo.caseRows); stmtRows.push(...demo.stmtRows); itemRows.push(...demo.itemRows);
voteRows.push(...demo.voteRows); reactionRows.push(...demo.reactionRows); commentRows.push(...demo.commentRows);

out.push(`-- 사건 (선고 16 · 심리 중 3 · 변론 중 1 · 상담 중 1 · 접수 1 + 시연 재판 ${demo.count}건)`);
out.push(`INSERT INTO trial_case (case_id, case_no, title, category, summary, type, status, plaintiff_id, defendant_id, invite_code, response_deadline, vote_deadline,
  current_round, up_count, down_count, wilson_score, view_count, source_news_id, recess_count, blinded, sentenced_at, created_at) VALUES
  ${caseRows.join(',\n  ')};\n`);
out.push(`INSERT INTO statement (statement_id, case_id, side, is_public_defender, confirmed, confirmed_at, instruction, instruction_used) VALUES\n  ${stmtRows.join(',\n  ')};\n`);
out.push(`-- 배심원 투표가 있는 사건(1~19)과 변론 중인 20번은 양측이 공개에 동의한 사건입니다.\nUPDATE statement SET open_to_jury = 1 WHERE case_id BETWEEN 1 AND 20;\n`);
out.push(`INSERT INTO statement_item (item_id, statement_id, item_type, slot, content, order_no) VALUES\n  ${itemRows.join(',\n  ')};\n`);
out.push(`INSERT INTO argument (case_id, side, round, content, summary, instruction, created_at) VALUES\n  ${argRows.join(',\n  ')};\n`);
out.push(`INSERT INTO jury_vote (vote_id, case_id, member_id, choice, opinion, like_count, dislike_count, wilson_score, created_at) VALUES\n  ${voteRows.join(',\n  ')};\n`);
out.push(`INSERT INTO verdict (case_id, instance, ruling, order_text, reason, penalty, cited_precedents, public_stats, planner_trace, jury_result, jury_p, jury_d, jury_settle, is_matched, created_at) VALUES\n  ${verdictRows.join(',\n  ')};\n`);
out.push(`INSERT INTO reaction (target_type, target_id, member_id, up) VALUES\n  ${reactionRows.join(',\n  ')};\n`);
out.push(demo.sql.join('\n'));
out.push(`-- AI 판사 vs 배심원 일치율 - 원래 랭킹 정산 Job(04:00)이 채우는 집계를 미리 채워 둡니다.
INSERT INTO match_stats (category, total, matched, rate)
  SELECT c.category, COUNT(*), COALESCE(SUM(vd.is_matched = 1), 0), COALESCE(SUM(vd.is_matched = 1), 0) / COUNT(*)
  FROM verdict vd JOIN trial_case c ON c.case_id = vd.case_id
  WHERE vd.is_matched IS NOT NULL AND vd.instance = 1 GROUP BY c.category;
`);

// ---------------------------------------------------------------- 커뮤니티
out.push(`-- 공지 · 자유게시판 · 댓글 · QnA · 신고
INSERT INTO notice (member_id, title, content, pinned, view_count, created_at) VALUES
  (1, '탕탕 이용 안내', '사건을 접수하면 상대방에게 초대 링크가 발송됩니다. 상대가 24시간 안에 응답하지 않으면 AI 국선변호인이 대신 변론합니다.\\n\\n판결은 재미를 위한 시뮬레이션이며 법적 효력이 없습니다.', 1, 312, DATE_SUB(@lw, INTERVAL 20 DAY)),
  (1, '배심원 논리력 점수(Elo) 안내', '내 투표가 배심원 다수 의견과 같으면 점수가 오르고 다르면 내려갑니다. 의견이 팽팽하게 갈린 사건일수록 점수 변화가 큽니다. 점수는 선고되면 바로 정산되고, 판결 화면에서 내 성적표를 볼 수 있습니다.', 1, 201, DATE_SUB(@lw, INTERVAL 10 DAY)),
  (1, '매주 월요일 주간 판례집 PDF 발행', '지난주 선고된 사건 중 화제의 판결 5건을 골라 매주 월요일 아침 6시에 판례집 PDF를 발행합니다. 판례 메뉴에서 내려받을 수 있습니다.', 0, 98, DATE_SUB(@lw, INTERVAL 3 DAY));
INSERT INTO board (board_id, member_id, title, content, view_count, created_at) VALUES
  (1, ${users[3]}, '탕수육 판결 보고 왔습니다', '찍먹파 승리라니 감격입니다. 다들 회식 때 꼭 물어보고 부으세요.', 57, DATE_ADD(@lw, INTERVAL 2 DAY)),
  (2, ${users[8]}, '층간소음 사건 판결 현실적이네요', '주말엔 10시 반까지 허용하는 절충안이 마음에 들었습니다.', 34, DATE_ADD(@lw, INTERVAL 3 DAY)),
  (3, ${users[12]}, '배심원 점수 올리는 팁 있나요?', '다수 의견 따라가면 오르나요, 아니면 판사 성향을 봐야 하나요?', 41, DATE_ADD(@lw, INTERVAL 5 DAY));
INSERT INTO comment (target_type, target_id, member_id, content, blinded, created_at) VALUES
  ${commentRows.join(',\n  ')},
  ('BOARD', 1, ${users[5]}, '부먹파는 웁니다', 0, DATE_ADD(@lw, INTERVAL 50 HOUR)),
  ('BOARD', 3, ${users[19]}, '판사는 진술서의 구체적인 사실을 중요하게 보는 것 같아요', 0, DATE_ADD(@lw, INTERVAL 125 HOUR));
INSERT INTO qna (member_id, title, content, answer, answered_by, status, created_at, answered_at) VALUES
  (${users[2]}, '피고가 초대 링크를 못 받았대요', '카톡으로 보냈는데 만료됐다고 나옵니다.', '초대 링크는 접수 후 24시간 동안 유효합니다. 만료되면 AI 국선변호인이 배정되어 재판이 이어집니다.', 1, 'DONE', DATE_SUB(@lw, INTERVAL 2 DAY), DATE_SUB(@lw, INTERVAL 1 DAY)),
  (${users[7]}, '판결에 이의가 있으면 어떻게 하나요?', '항소 기능이 있다고 들었는데 어디서 하나요?', NULL, NULL, 'WAITING', DATE_ADD(@lw, INTERVAL 4 DAY), NULL);
INSERT INTO report (reporter_id, target_type, target_id, reason, status, created_at) VALUES
  (${users[10]}, 'BOARD', 2, '사건과 무관한 홍보 링크가 있었습니다', 'PENDING', DATE_ADD(@lw, INTERVAL 4 DAY));
`);

fs.writeFileSync(process.argv[2], out.join('\n'), 'utf8');
console.log('cases', caseId, 'votes', voteId, 'args', argRows.length);

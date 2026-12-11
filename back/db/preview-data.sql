-- Fictional UI preview data. Only load into an isolated, newly initialized development DB.
-- No real legal citations or real AI outputs are represented here.
START TRANSACTION;
INSERT INTO trial_case (case_id,case_no,title,category,summary,type,status,current_round,vote_deadline,sentenced_at) VALUES (900001,'예시2026-001','공동 구매한 가전제품, 이사할 때 누구의 것일까?','생활','룸메이트 두 사람이 비용을 나눠 산 세탁기의 소유권과 정산 금액을 두고 의견이 갈렸습니다.','PUBLIC','SENTENCED',3,DATE_ADD(NOW(), INTERVAL 7 DAY),NOW());
INSERT INTO statement (case_id,side,confirmed,confirmed_at) VALUES (900001,'P',1,NOW());
INSERT INTO statement_item (statement_id,item_type,content,order_no) VALUES (LAST_INSERT_ID(),'CLAIM','구매 비용의 60%를 부담했으므로 그 비율에 맞는 정산을 원합니다.',0);
INSERT INTO argument (case_id,side,round,content,summary) VALUES (900001,'P',1,'제출된 진술의 핵심은 다음과 같습니다. 구매 비용의 60%를 부담했으므로 그 비율에 맞는 정산을 원합니다.

양측이 합의한 내용과 실제로 발생한 상황을 구분하여 살펴볼 필요가 있습니다.','구매 비용의 60%를 부담했으므로 그 비율에 맞는 정산을 원합니다.');
INSERT INTO argument (case_id,side,round,content,summary) VALUES (900001,'P',2,'상대방이 제시한 사정은 이해하지만, 사전에 공유된 기준과 그 이후의 행동을 함께 확인해야 합니다. 구매 비용의 60%를 부담했으므로 그 비율에 맞는 정산을 원합니다.','구매 비용의 60%를 부담했으므로 그 비율에 맞는 정산을 원합니다.');
INSERT INTO argument (case_id,side,round,content,summary) VALUES (900001,'P',3,'최종적으로 양측이 제출한 자료와 인정한 사실의 범위 안에서 판단해주시길 요청합니다. 추가 확인이 필요한 부분은 단정하지 않고 합의 가능한 기준을 정할 것을 제안합니다.','구매 비용의 60%를 부담했으므로 그 비율에 맞는 정산을 원합니다.');
INSERT INTO statement (case_id,side,confirmed,confirmed_at) VALUES (900001,'D',1,NOW());
INSERT INTO statement_item (statement_id,item_type,content,order_no) VALUES (LAST_INSERT_ID(),'CLAIM','2년 동안 함께 사용했으므로 구매가가 아닌 현재 가치를 기준으로 정산해야 합니다.',0);
INSERT INTO argument (case_id,side,round,content,summary) VALUES (900001,'D',1,'제출된 진술의 핵심은 다음과 같습니다. 2년 동안 함께 사용했으므로 구매가가 아닌 현재 가치를 기준으로 정산해야 합니다.

양측이 합의한 내용과 실제로 발생한 상황을 구분하여 살펴볼 필요가 있습니다.','2년 동안 함께 사용했으므로 구매가가 아닌 현재 가치를 기준으로 정산해야 합니다.');
INSERT INTO argument (case_id,side,round,content,summary) VALUES (900001,'D',2,'상대방의 부담을 인정합니다. 다만 당시 서로 확인한 범위와 실제 발생한 손해를 바탕으로 조정해야 합니다. 2년 동안 함께 사용했으므로 구매가가 아닌 현재 가치를 기준으로 정산해야 합니다.','2년 동안 함께 사용했으므로 구매가가 아닌 현재 가치를 기준으로 정산해야 합니다.');
INSERT INTO argument (case_id,side,round,content,summary) VALUES (900001,'D',3,'최종적으로 양측이 제출한 자료와 인정한 사실의 범위 안에서 판단해주시길 요청합니다. 추가 확인이 필요한 부분은 단정하지 않고 합의 가능한 기준을 정할 것을 제안합니다.','2년 동안 함께 사용했으므로 구매가가 아닌 현재 가치를 기준으로 정산해야 합니다.');
INSERT INTO verdict (case_id,ruling,order_text,reason,penalty,cited_precedents,public_stats,is_matched) VALUES (900001,'SETTLE','양측이 물품의 현재 가치와 비용 분담 비율을 확인하여 정산할 것을 권고합니다.','[{"issue": "정산 기준", "judgment": "양측이 사용 기간과 구매 비용을 확인한 뒤, 현재 가치에 비용 분담 비율을 적용하여 협의할 것을 제안합니다. 이 내용은 화면 미리보기를 위한 예시 판단입니다."}, {"issue": "추가 확인 사항", "judgment": "구매 영수증과 양측의 합의 기록을 함께 확인해야 합니다. 실제 법률 자료를 인용한 판결이 아닙니다."}]','구매 내역을 함께 확인하고 합의한 정산 기준을 기록하세요.','[]','[]',NULL);
INSERT INTO trial_case (case_id,case_no,title,category,summary,type,status,current_round,vote_deadline,sentenced_at) VALUES (900002,'예시2026-002','밤 11시의 피아노 연습, 어디까지 허용될까?','이웃','늦은 시간 반복되는 피아노 소음에 대해 생활의 자유와 이웃의 휴식 사이에서 기준을 정합니다.','PUBLIC','JUDGING',3,DATE_ADD(NOW(), INTERVAL 7 DAY),NULL);
INSERT INTO statement (case_id,side,confirmed,confirmed_at) VALUES (900002,'P',1,NOW());
INSERT INTO statement_item (statement_id,item_type,content,order_no) VALUES (LAST_INSERT_ID(),'CLAIM','늦은 밤 연습 소음이 반복되어 잠들기 어렵습니다. 오후 9시 이후에는 연습을 중단해주길 요청했습니다.',0);
INSERT INTO argument (case_id,side,round,content,summary) VALUES (900002,'P',1,'제출된 진술의 핵심은 다음과 같습니다. 늦은 밤 연습 소음이 반복되어 잠들기 어렵습니다. 오후 9시 이후에는 연습을 중단해주길 요청했습니다.

양측이 합의한 내용과 실제로 발생한 상황을 구분하여 살펴볼 필요가 있습니다.','늦은 밤 연습 소음이 반복되어 잠들기 어렵습니다. 오후 9시 이후에는 연습을 중단해주길 요청했습니다.');
INSERT INTO argument (case_id,side,round,content,summary) VALUES (900002,'P',2,'상대방이 제시한 사정은 이해하지만, 사전에 공유된 기준과 그 이후의 행동을 함께 확인해야 합니다. 늦은 밤 연습 소음이 반복되어 잠들기 어렵습니다. 오후 9시 이후에는 연습을 중단해주길 요청했습니다.','늦은 밤 연습 소음이 반복되어 잠들기 어렵습니다. 오후 9시 이후에는 연습을 중단해주길 요청했습니다.');
INSERT INTO argument (case_id,side,round,content,summary) VALUES (900002,'P',3,'최종적으로 양측이 제출한 자료와 인정한 사실의 범위 안에서 판단해주시길 요청합니다. 추가 확인이 필요한 부분은 단정하지 않고 합의 가능한 기준을 정할 것을 제안합니다.','늦은 밤 연습 소음이 반복되어 잠들기 어렵습니다. 오후 9시 이후에는 연습을 중단해주길 요청했습니다.');
INSERT INTO statement (case_id,side,confirmed,confirmed_at) VALUES (900002,'D',1,NOW());
INSERT INTO statement_item (statement_id,item_type,content,order_no) VALUES (LAST_INSERT_ID(),'CLAIM','방음 매트를 설치했고 연습은 하루 30분 정도였습니다. 시간대를 조정하는 방안을 제안합니다.',0);
INSERT INTO argument (case_id,side,round,content,summary) VALUES (900002,'D',1,'제출된 진술의 핵심은 다음과 같습니다. 방음 매트를 설치했고 연습은 하루 30분 정도였습니다. 시간대를 조정하는 방안을 제안합니다.

양측이 합의한 내용과 실제로 발생한 상황을 구분하여 살펴볼 필요가 있습니다.','방음 매트를 설치했고 연습은 하루 30분 정도였습니다. 시간대를 조정하는 방안을 제안합니다.');
INSERT INTO argument (case_id,side,round,content,summary) VALUES (900002,'D',2,'상대방의 부담을 인정합니다. 다만 당시 서로 확인한 범위와 실제 발생한 손해를 바탕으로 조정해야 합니다. 방음 매트를 설치했고 연습은 하루 30분 정도였습니다. 시간대를 조정하는 방안을 제안합니다.','방음 매트를 설치했고 연습은 하루 30분 정도였습니다. 시간대를 조정하는 방안을 제안합니다.');
INSERT INTO argument (case_id,side,round,content,summary) VALUES (900002,'D',3,'최종적으로 양측이 제출한 자료와 인정한 사실의 범위 안에서 판단해주시길 요청합니다. 추가 확인이 필요한 부분은 단정하지 않고 합의 가능한 기준을 정할 것을 제안합니다.','방음 매트를 설치했고 연습은 하루 30분 정도였습니다. 시간대를 조정하는 방안을 제안합니다.');
INSERT INTO trial_case (case_id,case_no,title,category,summary,type,status,current_round,vote_deadline,sentenced_at) VALUES (900003,'예시2026-003','취소된 공동 여행, 예약금은 누가 부담할까?','돈','여행을 일주일 앞두고 한 사람이 참여를 취소했습니다. 환불되지 않는 숙박 예약금의 분담이 쟁점입니다.','PUBLIC','DELIBERATING',3,DATE_ADD(NOW(), INTERVAL 7 DAY),NULL);
INSERT INTO statement (case_id,side,confirmed,confirmed_at) VALUES (900003,'P',1,NOW());
INSERT INTO statement_item (statement_id,item_type,content,order_no) VALUES (LAST_INSERT_ID(),'CLAIM','모두의 동의를 받고 예약했으며 갑작스러운 취소로 비용이 발생했습니다. 취소한 사람이 부담해야 합니다.',0);
INSERT INTO argument (case_id,side,round,content,summary) VALUES (900003,'P',1,'제출된 진술의 핵심은 다음과 같습니다. 모두의 동의를 받고 예약했으며 갑작스러운 취소로 비용이 발생했습니다. 취소한 사람이 부담해야 합니다.

양측이 합의한 내용과 실제로 발생한 상황을 구분하여 살펴볼 필요가 있습니다.','모두의 동의를 받고 예약했으며 갑작스러운 취소로 비용이 발생했습니다. 취소한 사람이 부담해야 합니다.');
INSERT INTO argument (case_id,side,round,content,summary) VALUES (900003,'P',2,'상대방이 제시한 사정은 이해하지만, 사전에 공유된 기준과 그 이후의 행동을 함께 확인해야 합니다. 모두의 동의를 받고 예약했으며 갑작스러운 취소로 비용이 발생했습니다. 취소한 사람이 부담해야 합니다.','모두의 동의를 받고 예약했으며 갑작스러운 취소로 비용이 발생했습니다. 취소한 사람이 부담해야 합니다.');
INSERT INTO argument (case_id,side,round,content,summary) VALUES (900003,'P',3,'최종적으로 양측이 제출한 자료와 인정한 사실의 범위 안에서 판단해주시길 요청합니다. 추가 확인이 필요한 부분은 단정하지 않고 합의 가능한 기준을 정할 것을 제안합니다.','모두의 동의를 받고 예약했으며 갑작스러운 취소로 비용이 발생했습니다. 취소한 사람이 부담해야 합니다.');
INSERT INTO statement (case_id,side,confirmed,confirmed_at) VALUES (900003,'D',1,NOW());
INSERT INTO statement_item (statement_id,item_type,content,order_no) VALUES (LAST_INSERT_ID(),'CLAIM','예약 당시 취소 규정에 대한 설명을 듣지 못했습니다. 대체 참가자를 찾는 노력도 필요했다고 생각합니다.',0);
INSERT INTO argument (case_id,side,round,content,summary) VALUES (900003,'D',1,'제출된 진술의 핵심은 다음과 같습니다. 예약 당시 취소 규정에 대한 설명을 듣지 못했습니다. 대체 참가자를 찾는 노력도 필요했다고 생각합니다.

양측이 합의한 내용과 실제로 발생한 상황을 구분하여 살펴볼 필요가 있습니다.','예약 당시 취소 규정에 대한 설명을 듣지 못했습니다. 대체 참가자를 찾는 노력도 필요했다고 생각합니다.');
INSERT INTO argument (case_id,side,round,content,summary) VALUES (900003,'D',2,'상대방의 부담을 인정합니다. 다만 당시 서로 확인한 범위와 실제 발생한 손해를 바탕으로 조정해야 합니다. 예약 당시 취소 규정에 대한 설명을 듣지 못했습니다. 대체 참가자를 찾는 노력도 필요했다고 생각합니다.','예약 당시 취소 규정에 대한 설명을 듣지 못했습니다. 대체 참가자를 찾는 노력도 필요했다고 생각합니다.');
INSERT INTO argument (case_id,side,round,content,summary) VALUES (900003,'D',3,'최종적으로 양측이 제출한 자료와 인정한 사실의 범위 안에서 판단해주시길 요청합니다. 추가 확인이 필요한 부분은 단정하지 않고 합의 가능한 기준을 정할 것을 제안합니다.','예약 당시 취소 규정에 대한 설명을 듣지 못했습니다. 대체 참가자를 찾는 노력도 필요했다고 생각합니다.');
INSERT INTO trial_case (case_id,case_no,title,category,summary,type,status,current_round,vote_deadline,sentenced_at) VALUES (900004,'예시2026-004','퇴근 후 업무 연락, 답변은 의무일까?','직장','업무 시간 이후 이어진 메시지에 답하지 않은 직원과 긴급한 확인이 필요했다는 동료의 입장이 맞섭니다.','PUBLIC','ARGUING',2,DATE_ADD(NOW(), INTERVAL 7 DAY),NULL);
INSERT INTO statement (case_id,side,confirmed,confirmed_at) VALUES (900004,'P',1,NOW());
INSERT INTO statement_item (statement_id,item_type,content,order_no) VALUES (LAST_INSERT_ID(),'CLAIM','퇴근 이후에는 다음 근무 시간에 답하겠다는 기준을 사전에 공유했습니다. 반복된 연락으로 휴식이 어려웠습니다.',0);
INSERT INTO argument (case_id,side,round,content,summary) VALUES (900004,'P',1,'제출된 진술의 핵심은 다음과 같습니다. 퇴근 이후에는 다음 근무 시간에 답하겠다는 기준을 사전에 공유했습니다. 반복된 연락으로 휴식이 어려웠습니다.

양측이 합의한 내용과 실제로 발생한 상황을 구분하여 살펴볼 필요가 있습니다.','퇴근 이후에는 다음 근무 시간에 답하겠다는 기준을 사전에 공유했습니다. 반복된 연락으로 휴식이 어려웠습니다.');
INSERT INTO argument (case_id,side,round,content,summary) VALUES (900004,'P',2,'상대방이 제시한 사정은 이해하지만, 사전에 공유된 기준과 그 이후의 행동을 함께 확인해야 합니다. 퇴근 이후에는 다음 근무 시간에 답하겠다는 기준을 사전에 공유했습니다. 반복된 연락으로 휴식이 어려웠습니다.','퇴근 이후에는 다음 근무 시간에 답하겠다는 기준을 사전에 공유했습니다. 반복된 연락으로 휴식이 어려웠습니다.');
INSERT INTO statement (case_id,side,confirmed,confirmed_at) VALUES (900004,'D',1,NOW());
INSERT INTO statement_item (statement_id,item_type,content,order_no) VALUES (LAST_INSERT_ID(),'CLAIM','다음 날 오전 고객 회의를 위해 파일 위치만 확인하려 했습니다. 긴급한 상황을 알렸다고 생각했습니다.',0);
INSERT INTO argument (case_id,side,round,content,summary) VALUES (900004,'D',1,'제출된 진술의 핵심은 다음과 같습니다. 다음 날 오전 고객 회의를 위해 파일 위치만 확인하려 했습니다. 긴급한 상황을 알렸다고 생각했습니다.

양측이 합의한 내용과 실제로 발생한 상황을 구분하여 살펴볼 필요가 있습니다.','다음 날 오전 고객 회의를 위해 파일 위치만 확인하려 했습니다. 긴급한 상황을 알렸다고 생각했습니다.');
INSERT INTO argument (case_id,side,round,content,summary) VALUES (900004,'D',2,'상대방의 부담을 인정합니다. 다만 당시 서로 확인한 범위와 실제 발생한 손해를 바탕으로 조정해야 합니다. 다음 날 오전 고객 회의를 위해 파일 위치만 확인하려 했습니다. 긴급한 상황을 알렸다고 생각했습니다.','다음 날 오전 고객 회의를 위해 파일 위치만 확인하려 했습니다. 긴급한 상황을 알렸다고 생각했습니다.');
COMMIT;

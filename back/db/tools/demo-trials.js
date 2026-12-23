// 시연 재판 40건 - 실제 재판 흐름(진술서 → 3라운드 변론 → 배심원 투표 · 토론 → AI 판결)을 그대로 따릅니다.
// 사건 내용은 demo-cases-*.js, 인용 조문은 demo-laws.json (국가법령정보센터 수집본에서 옮긴 원문) 입니다.
// 변론 · 판결문에 쓴 조문은 실제 서비스처럼 근거 카드(grounds) · 근거 법령(cited_laws)으로 자동 연결합니다.
const LAWS = require('./demo-laws.json');
// 사건 번호가 접수 순서를 따르도록 접수 시각 순으로 정렬합니다 (심리 중 사건이 가장 최근).
const CASES = [...require('./demo-cases-1'), ...require('./demo-cases-2'), ...require('./demo-cases-3'),
  ...require('./demo-cases-4'), ...require('./demo-cases-5')]
  .sort((a, b) => (a.live ? 1e6 - a.live.ago : a.at) - (b.live ? 1e6 - b.live.ago : b.at));

const ROUND = ['', '모두진술', '반박', '최종변론'];
const TYPE = { F: 'FACT', C: 'CLAIM', E: 'EVIDENCE' };
// 투표 의견이 사건별 문장보다 많을 때 쓰는 말 (같은 사건 안에서는 겹치지 않게 뽑습니다)
const GENERIC = {
  P: ['원고 측 진술이 더 구체적이었어요', '저라도 원고처럼 서운했을 것 같아요', '피고 측 반박이 핵심을 비껴갔다고 봅니다', '원고가 먼저 배려를 받았어야 하는 상황',
    '최종변론에서 원고 쪽이 확실히 앞섰어요', '피고 사정은 알겠는데 그래도 선은 넘었음', '원고 말에 한 표', '상식적으로 원고 편입니다'],
  D: ['피고에게 납득할 만한 사정이 있었어요', '원고가 조금 예민하게 받아들인 듯', '피고 쪽 반박이 설득력 있었습니다', '저도 피고처럼 했을 것 같아요',
    '이 정도는 서로 이해하고 넘어갈 일', '원고 주장은 결과론 같아요', '피고 편입니다', '최종변론 듣고 피고로 마음 굳힘'],
  SETTLE: ['둘 다 조금씩 양보하면 끝날 일', '누가 이겨도 관계만 상할 듯', '규칙을 새로 정하는 게 답이에요', '반반 책임이라고 봅니다',
    '서로 사정이 있으니 화해 권고', '이건 승패보다 대화가 먼저', '양쪽 다 일리가 있어요', '다음부터 미리 말하기로 하면 될 듯'],
};

module.exports = function buildDemo({ q, J, users, start, eloEvents }) {
  let seed = 20261222;
  const rnd = () => ((seed = (seed * 1103515245 + 12345) % 2147483648) / 2147483648);
  const shuffle = (a) => { const b = a.slice(); for (let i = b.length - 1; i > 0; i--) { const j = Math.floor(rnd() * (i + 1)); [b[i], b[j]] = [b[j], b[i]]; } return b; };
  let { caseId, stmtId, itemId, voteId } = start;
  const caseRows = [], stmtRows = [], itemRows = [], voteRows = [], reactionRows = [], commentRows = [];
  const argRows = [], verdictRows = [], extra = [];
  const DEMO_USER = users[0]; // user01 - 시연 계정. 심리 중 사건에는 투표하지 않은 상태로 둡니다.

  // 배심원마다 "감" - 높을수록 다수 의견 쪽에 설 확률이 큽니다 (랭킹이 자연스럽게 벌어지게)
  const skill = {};
  users.forEach((u) => (skill[u] = 0.3 + rnd() * 0.5));
  // 시연 계정이 배심원장 등급 · 랭킹 2위권에 오도록 맞춘 값입니다 (사건을 더하면 다시 맞춥니다).
  skill[DEMO_USER] = Number(process.env.DEMO_SKILL || 0.55);
  [users[5], users[17], users[29]].forEach((u) => (skill[u] = 0.12)); // 소신파

  const wilson = (up, n) => {
    if (!n) return 0;
    const z = 1.96, p = up / n;
    return (p + (z * z) / (2 * n) - z * Math.sqrt((p * (1 - p) + (z * z) / (4 * n)) / n)) / (1 + (z * z) / n);
  };
  const majority = ([P, D, S]) => {
    const max = Math.max(P, D, S);
    if (!max) return null;
    const top = [['P', P], ['D', D], ['SETTLE', S]].filter(([, n]) => n === max);
    return top.length === 1 ? top[0][0] : 'SETTLE';
  };
  const lawsIn = (text) => Object.values(LAWS).filter((l) => text.includes(l.ref))
    // "민법 제2조" 가 "민법 제217조" 안에서 잡히지 않게
    .filter((l) => new RegExp(l.ref.replace(/[.*+?^${}()|[\]\\]/g, '\\$&') + '(?![0-9의])').test(text));
  const ground = (l) => ({ type: 'LAW', ref: l.ref, title: l.title, plain: l.plain, text: l.content.slice(0, 300), url: l.url });
  const lawView = (l) => ({ ref: l.ref, title: l.title, excerpt: l.content.length <= 200 ? l.content : l.content.slice(0, 200) + '…', url: l.url });
  // 말풍선: 문단마다 첫 문장 (법정에서 하는 말), 본문은 기록으로 남는 변론
  const speech = (content) => content.split('\n').map((p) => p.trim()).filter(Boolean)
    .map((p) => (p.match(/^.+?[.!?](?=\s|$)/) || [p])[0]).join('\n');
  const time = (base, minutes) => `DATE_ADD(${base}, INTERVAL ${Math.round(minutes)} MINUTE)`;

  const keyToId = {};
  const events = [];

  CASES.forEach((cs, n) => {
    const id = ++caseId;
    keyToId[cs.key] = id;
    const live = !!cs.live;
    const [pl, df] = shuffle(users.filter((u) => u !== DEMO_USER)).slice(0, 2);
    // 시각: 선고 사건은 지난주 월요일(@lw) 기준, 심리 중 사건은 지금 기준
    const sent = live ? null : `DATE_ADD(@lw, INTERVAL ${cs.at * 60} MINUTE)`;
    const created = live ? `DATE_SUB(NOW(), INTERVAL ${cs.live.ago * 60} MINUTE)` : `DATE_SUB(${sent}, INTERVAL ${50 * 60 + (n % 5) * 37} MINUTE)`;
    const argAt = live ? `DATE_SUB(NOW(), INTERVAL ${(cs.live.ago - 4) * 60} MINUTE)` : `DATE_SUB(${sent}, INTERVAL ${30 * 60} MINUTE)`;
    const deadline = live ? `DATE_ADD(NOW(), INTERVAL ${cs.live.left * 60} MINUTE)` : `DATE_SUB(${sent}, INTERVAL 40 MINUTE)`;
    const juryOpen = time(argAt, 75); // 3라운드가 끝난 뒤
    const juryMinutes = live ? (cs.live.ago - 4) * 60 - 80 : 30 * 60 - 120; // 투표 · 토론이 오간 시간 (분)
    const [up, dn] = cs.react;
    caseRows.push(`(${id}, CONCAT(YEAR(${created}), '가소', ${id}), ${q(cs.t)}, ${q(cs.c)}, ${q(cs.s)}, 'PUBLIC', '${live ? 'DELIBERATING' : 'SENTENCED'}', ${pl}, ${df}, NULL, NULL, ${deadline}, 3, ${up}, ${dn}, ${wilson(up, up + dn).toFixed(6)}, ${up * 5 + 40 + n * 7}, NULL, 0, 0, ${sent || 'NULL'}, ${created})`);
    extra.push(`UPDATE trial_case SET relation = ${q(cs.rel)} WHERE case_id = ${id};`);

    // 진술서 - 상담을 마치고 양측이 확정한 것
    [['P', cs.p, 3 * 60], ['D', cs.d, 6 * 60 + 20]].forEach(([side, items, after]) => {
      stmtId++;
      stmtRows.push(`(${stmtId}, ${id}, '${side}', 0, 1, ${time(created, after)}, NULL, 0)`);
      items.forEach((line, i) => {
        const [t, slot, content] = line.split('|');
        itemId++;
        itemRows.push(`(${itemId}, ${stmtId}, '${TYPE[t]}', ${slot ? q(slot) : 'NULL'}, ${q(content)}, ${i})`);
      });
    });

    // 변론 3라운드 (원고 → 피고). 2 · 3라운드 사이에는 작전 회의 시간이 있습니다.
    cs.a.forEach((content, i) => {
      const round = Math.floor(i / 2) + 1, side = i % 2 ? 'D' : 'P';
      const grounds = lawsIn(content).map(ground);
      argRows.push(`(${id}, '${side}', ${round}, ${q(content)}, ${q(speech(content))}, ${grounds.length ? J(grounds) : 'NULL'}, ${cs.huddle?.[i] ? q(cs.huddle[i]) : 'NULL'}, ${time(argAt, (round - 1) * 24 + (side === 'D' ? 6 : 0))})`);
    });

    // 배심원 투표 - 감이 좋은 배심원일수록 다수 의견 쪽에 섭니다
    const counts = cs.v;
    const jury = majority(counts);
    const total = counts[0] + counts[1] + counts[2];
    const pool = shuffle(users.filter((u) => u !== pl && u !== df && !(live && u === DEMO_USER))).slice(0, total);
    if (!live && cs.demoVotes !== false && !pool.includes(DEMO_USER) && (n % 3 !== 2)) pool[pool.length - 1] = DEMO_USER; // 시연 계정은 선고 사건 대부분에 참여
    const order = pool.map((u) => [u, skill[u] + rnd() * 1.1]).sort((a, b) => b[1] - a[1]).map(([u]) => u);
    const choiceOf = {};
    const rest = [];
    ['P', 'D', 'SETTLE'].forEach((ch, k) => { if (ch !== jury) for (let j = 0; j < counts[k]; j++) rest.push(ch); });
    const majorityVoters = order.slice(0, jury ? counts[['P', 'D', 'SETTLE'].indexOf(jury)] : 0);
    majorityVoters.forEach((u) => (choiceOf[u] = jury));
    const others = shuffle(rest);
    order.slice(majorityVoters.length).forEach((u, j) => (choiceOf[u] = others[j]));
    const used = { P: 0, D: 0, SETTLE: 0 };
    const generic = { P: shuffle(GENERIC.P), D: shuffle(GENERIC.D), SETTLE: shuffle(GENERIC.SETTLE) };
    const opinions = { P: cs.op.P || [], D: cs.op.D || [], SETTLE: cs.op.S || [] };
    const votesForElo = [];
    shuffle(pool).forEach((u, j) => {
      const ch = choiceOf[u];
      const own = opinions[ch][used[ch]];
      const text = own || generic[ch][(used[ch] - opinions[ch].length) % generic[ch].length];
      used[ch]++;
      const like = own ? 3 + Math.floor(rnd() * 14) : Math.floor(rnd() * 5), dislike = Math.floor(rnd() * (own ? 5 : 3));
      voteId++;
      const at = live ? Math.min(juryMinutes - 3, (j + 1) * (juryMinutes / (total + 1)) + rnd() * 20) : (j + 1) * (juryMinutes / (total + 1));
      voteRows.push(`(${voteId}, ${id}, ${u}, '${ch}', ${q(text)}, ${like}, ${dislike}, ${wilson(like, like + dislike).toFixed(6)}, ${time(juryOpen, at)})`);
      votesForElo.push([u, ch]);
    });

    // 배심원 토론 (투표가 열려 있는 동안) · 선고 뒤 방청석
    const talkers = shuffle(users.filter((u) => u !== pl && u !== df && u !== DEMO_USER));
    cs.talk.forEach((text, j) => {
      const at = live ? juryMinutes - (cs.talk.length - j) * (juryMinutes / (cs.talk.length + 2)) * 0.9 : (j + 1) * (juryMinutes / (cs.talk.length + 1));
      const m = live && j === cs.talk.length - 1 ? `DATE_SUB(NOW(), INTERVAL ${3 + (n % 4)} MINUTE)` : time(juryOpen, at);
      commentRows.push(`('CASE', ${id}, ${talkers[j % talkers.length]}, ${q(text)}, 0, ${m})`);
    });
    (cs.after || []).forEach((text, j) =>
      commentRows.push(`('CASE', ${id}, ${talkers[(cs.talk.length + j) % talkers.length]}, ${q(text)}, 0, ${time(sent, 9 + j * 26)})`));

    // 흥미로움 추천 (회원당 1건 - 집계값은 trial_case 에 그대로)
    shuffle(users).slice(0, 12 + (n % 9)).forEach((m, i) => reactionRows.push(`('CASE', ${id}, ${m}, ${i % 9 === 8 ? 0 : 1})`));

    if (live) return;
    // AI 판결 - 판사는 양측을 A/B 로만 보고 판단합니다 (판결문에서는 원고/피고로 되돌림)
    const verdict = (inst, r, order, reasons, penalty, tally, at, prec = []) => {
      const text = order + '\n' + reasons.map(([i, j]) => i + ' ' + j).join('\n');
      const laws = lawsIn(text);
      const jr = majority(tally);
      const types = cs.issues || reasons.map(() => 'PROMISE');
      const trace = [
        '1. getCaseSummary, getStatement(A/B 익명), getArguments',
        `2. extractIssues → ${reasons.length}개 [${types.join(', ')}]`,
        `3. searchPrecedents x${reasons.length} → 판례 ${prec.length}건`,
        ...(laws.length ? [`3-1. searchLaws x${laws.length} → 조문 ${laws.length}건 [${laws.map((l) => l.ref).join(', ')}]`] : []),
        ...reasons.map(([issue], k) => `4. [${types[k] || 'PROMISE'}] "${issue.length > 30 ? issue.slice(0, 30) + '…' : issue}" - webSearch, getPublicStats 건너뜀`),
        `5. getCategoryStats(${cs.c})`,
        `6. judge${inst === 2 ? ' (1심 판결문 참고)' : ''} → 판결문 작성`,
      ];
      prec.forEach((k) => { if (!keyToId[k]) throw new Error(`${cs.key}: 판례 ${k} 는 이 사건보다 먼저 선고된 사건이어야 합니다`); });
      const precSql = prec.length ? `(SELECT JSON_ARRAYAGG(case_no) FROM trial_case WHERE case_id IN (${prec.map((k) => keyToId[k]).join(', ')}))` : `'[]'`;
      verdictRows.push(`(${id}, ${inst}, '${r}', ${q(order)}, ${J(reasons.map(([issue, judgment]) => ({ issue, judgment })))}, ${q(penalty)}, ${precSql}, '[]', ${laws.length ? J(laws.map(lawView)) : 'NULL'}, ${J({ trace, aiUsed: true })}, ${jr ? `'${jr}'` : 'NULL'}, ${tally[0]}, ${tally[1]}, ${tally[2]}, ${jr ? (jr === r ? 1 : 0) : 'NULL'}, ${at})`);
      return jr;
    };
    const jr = verdict(1, cs.r, cs.o, cs.rs, cs.pen, counts, sent, cs.prec);
    events.push({ at: cs.at, sentExpr: sent, caseId: id, jury: jr, votes: votesForElo });
    if (cs.appeal) {
      // 항소: 진 쪽이 한 번. 공개 사건이라 배심원 투표가 다시 열리고 2심이 선고됩니다.
      const ap = cs.appeal;
      const appealAt = time(sent, 180), sent2 = time(sent, 60 * 26);
      extra.push(`INSERT INTO appeal (case_id, appellant_id, reason, created_at) VALUES (${id}, ${ap.by === 'P' ? pl : df}, ${q(ap.reason)}, ${appealAt});`);
      const more = shuffle(users.filter((u) => u !== pl && u !== df && !pool.includes(u))).slice(0, ap.more.reduce((a, b) => a + b, 0));
      const picks = shuffle([...Array(ap.more[0]).fill('P'), ...Array(ap.more[1]).fill('D'), ...Array(ap.more[2]).fill('SETTLE')]);
      const apUsed = { P: 0, D: 0, SETTLE: 0 };
      more.forEach((u, j) => {
        const ch = picks[j];
        const text = (ap.op?.[ch] || [])[apUsed[ch]++] || generic[ch][(used[ch]++) % generic[ch].length];
        voteId++;
        voteRows.push(`(${voteId}, ${id}, ${u}, '${ch}', ${q(text)}, ${Math.floor(rnd() * 6)}, ${Math.floor(rnd() * 3)}, 0, ${time(appealAt, 30 + j * 40)})`);
      });
      (ap.talk || []).forEach((text, j) => commentRows.push(`('CASE', ${id}, ${talkers[(j + 5) % talkers.length]}, ${q(text)}, 0, ${time(appealAt, 50 + j * 120)})`));
      const tally2 = counts.map((c, k) => c + ap.more[k]);
      verdict(2, ap.r, ap.o, ap.rs, ap.pen, tally2, sent2, ap.prec);
      extra.push(`UPDATE trial_case SET sentenced_at = ${sent2} WHERE case_id = ${id};`);
    }
  });

  // ------------------------------------------------------------ 배심원 Elo - 선고 순서대로 정산 (RankingService.settleElo 와 같은 식)
  const elo = {};
  const history = [];
  [...eloEvents, ...events].sort((a, b) => a.at - b.at).forEach((e) => {
    if (!e.jury) return;
    const pv = e.votes.filter(([, c]) => c === 'P').length, dv = e.votes.filter(([, c]) => c === 'D').length;
    const p = pv + dv === 0 ? 0.5 : pv / (pv + dv);
    const difficulty = 1500 + 400 * (1 - Math.abs(2 * p - 1));
    e.votes.forEach(([m, c]) => {
      const before = elo[m] ?? 1500;
      const expected = 1 / (1 + Math.pow(10, (difficulty - before) / 400));
      const after = Math.round(before + 32 * ((c === e.jury ? 1 : 0) - expected));
      elo[m] = after;
      history.push(`(${m}, ${e.caseId}, ${before}, ${after}, ${e.sentExpr})`);
    });
  });

  const sql = [];
  sql.push(`-- 시연 재판 ${CASES.length}건 (${caseId - CASES.length + 1}~${caseId}) - 관계 · 변론(근거 조문 포함) · 판결문(근거 법령 포함) · 항소`);
  sql.push(`UPDATE statement SET open_to_jury = 1 WHERE case_id BETWEEN ${caseId - CASES.length + 1} AND ${caseId};`);
  sql.push(...extra);
  sql.push(`INSERT INTO argument (case_id, side, round, content, summary, grounds, instruction, created_at) VALUES\n  ${argRows.join(',\n  ')};\n`);
  sql.push(`INSERT INTO verdict (case_id, instance, ruling, order_text, reason, penalty, cited_precedents, public_stats, cited_laws, planner_trace, jury_result, jury_p, jury_d, jury_settle, is_matched, created_at) VALUES\n  ${verdictRows.join(',\n  ')};\n`);
  sql.push(`-- 배심원 논리력 (Elo) - 선고된 사건 순서대로 정산한 결과`);
  sql.push(`INSERT INTO elo_history (member_id, case_id, before_elo, after_elo, created_at) VALUES\n  ${history.join(',\n  ')};`);
  sql.push(Object.entries(elo).map(([m, e]) => `UPDATE member SET elo = ${e} WHERE member_id = ${m};`).join('\n') + '\n');

  const mine = history.filter((h) => h.startsWith(`(${DEMO_USER}, `));
  console.log('user01 last', mine.slice(-2).map((h) => h.split(', ').slice(1, 4).join(' ')).join(' | '));
  const ranked = Object.entries(elo).sort((a, b) => b[1] - a[1]);
  console.log('demo cases', CASES.length, 'top jurors', ranked.slice(0, 5).map(([m, e]) => `${m}:${e}`).join(' '),
    '| user01', elo[DEMO_USER], 'rank', ranked.findIndex(([m]) => Number(m) === DEMO_USER) + 1);
  return { count: CASES.length, next: { caseId, stmtId, itemId, voteId }, caseRows, stmtRows, itemRows, voteRows, reactionRows, commentRows, sql };
};

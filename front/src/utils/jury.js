/**
 * 배심원 논리력(Elo) 등급과 점수 계산 - 백엔드 EloRating 과 같은 식을 씁니다.
 *   D = 1500 + 400 · (1 − |2p − 1|)   p = 원고 득표율 (박빙일수록 D 가 높음)
 *   E = 1 / (1 + 10^((D − R) / 400)),  R' = R + 32 · (S − E)
 */
export const K = 32;
export const EASY = 1500; // 한쪽으로 쏠린 사건
export const CLOSE = 1900; // 반반으로 갈린 사건

export const TIERS = [
  { min: -Infinity, key: "trainee", name: "견습 배심원", short: "견습" },
  { min: 1550, key: "juror", name: "배심원", short: "배심원" },
  { min: 1620, key: "senior", name: "선임 배심원", short: "선임" },
  { min: 1700, key: "chief", name: "수석 배심원", short: "수석" },
  { min: 1785, key: "foreman", name: "배심원장", short: "배심원장" },
];

export function tierOf(elo) {
  const score = Number(elo) || 1500;
  let index = 0;
  TIERS.forEach((t, i) => {
    if (score >= t.min) index = i;
  });
  const tier = TIERS[index];
  const next = TIERS[index + 1] || null;
  const floor = Number.isFinite(tier.min) ? tier.min : TIERS[1].min - 50;
  const progress = next
    ? Math.max(0, Math.min(1, (score - floor) / (next.min - floor)))
    : 1;
  return {
    ...tier,
    index,
    next,
    progress,
    toNext: next ? next.min - score : 0,
  };
}

export const expected = (rating, difficulty) =>
  1 / (1 + Math.pow(10, (difficulty - rating) / 400));

/** 지금 점수로 이 사건을 맞히면 / 틀리면 움직이는 폭 (쏠린 사건 ~ 박빙 사건) */
export function stakes(elo) {
  const r = Number(elo) || 1500;
  return {
    winMin: Math.round(K * (1 - expected(r, EASY))),
    winMax: Math.round(K * (1 - expected(r, CLOSE))),
    loseMax: Math.round(K * expected(r, EASY)),
  };
}

export const signed = (n) => (n > 0 ? `+${n}` : `${n}`);

/** 투표가 얼마나 팽팽했는지 (D → 말) */
export function closeness(difficulty) {
  if (difficulty >= 1800) return "배심원 의견이 팽팽했던 사건";
  if (difficulty >= 1650) return "의견이 꽤 갈렸던 사건";
  return "의견이 한쪽으로 모인 사건";
}

/** 배심원 표가 동점인지 - 서버는 동점을 "화해 권고"로 정리하지만, 화면에는 의견이 갈렸다고 보여줍니다. */
export function juryTied(jury) {
  const counts = [jury?.P || 0, jury?.D || 0, jury?.SETTLE || 0];
  const top = Math.max(...counts);
  return top > 0 && counts.filter((n) => n === top).length > 1;
}

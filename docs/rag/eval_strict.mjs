/**
 * 상담 패널 엄격 검색(strict) 평가 - 백엔드를 띄운 뒤: node eval_strict.mjs [http://localhost:8080]
 * 기존 하이브리드와 strict=true 를 같은 질의로 비교합니다. 질의마다 hybrid · sparse 를 부르므로 임베딩 호출이 질의 수만큼 생깁니다.
 * - 개발 · 보류 세트: queries_dev.py · queries_holdout.py (정답 조문이 상위 3개 안에 있는지)
 * - 무관 질의: 보류 세트의 음성 4개 + 상담형 무관 질의 7개(2026-12-18, "커리어 고민" 문제를 본 뒤에 씀) - 조문이 하나라도 뜨면 실패
 */
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";
const here = path.dirname(fileURLToPath(import.meta.url));
const base = (process.argv[2] || "http://localhost:8080") + "/api/legal/search";
function parsePy(file) {
  const src = fs.readFileSync(path.join(here, file), "utf8");
  const Q = [...src.matchAll(/\("([^"]+)",\s*\[([^\]]*)\]\)/g)].map(m => [m[1], [...m[2].matchAll(/"([^"]+)"/g)].map(x => x[1])]);
  const neg = src.match(/NEG = \[(.*)\]/);
  return { Q, NEG: neg ? [...neg[1].matchAll(/"([^"]+)"/g)].map(x => x[1]) : [] };
}
const dev = parsePy("queries_dev.py"), hold = parsePy("queries_holdout.py");
const consultPos = [
  ["우산 내놔라 룸메가 우산을 안 돌려주네요", ["민법 제609조", "민법 제613조", "민법 제603조", "민법 제615조"]],
  ["층간소음 상담 윗집에서 밤마다 쿵쿵 걷는 소리가 납니다", ["공동주택관리법 제20조", "공동주택 층간소음"]],
];
const consultNeg = [
  "커리어 고민 앞으로 커리어를 어떻게 정해야 할 지 고민이에요.", "인사 좀 해라 인사를 안 하는 동기가 있어요",
  "진로 고민 대학원에 갈지 취업할지 모르겠어요", "연애 상담 남자친구가 연락을 잘 안 해요",
  "다이어트가 너무 힘들어요 어떻게 해야 할까요", "이직 고민 지금 회사를 계속 다녀야 할지 고민이에요",
  "친구 생일 선물로 뭘 사야 할지 고민이에요",
];
const negs = [...hold.NEG, ...consultNeg];
async function get(q, mode, strict) {
  const r = await (await fetch(`${base}?k=3&mode=${mode}&strict=${strict}&q=${encodeURIComponent(q)}`)).json();
  return { used: r.mode, items: r.items };
}
const fmt = l => l.map(i => `${i.ref}(${i.semanticScore ?? "-"},${i.keywordScore ?? "-"})`).join(" / ") || "(없음)";
console.log("정답이 상위 3개 안에 든 질의 수 · 무관 질의에 조문이 뜬 수\n");
for (const mode of ["hybrid", "sparse"]) for (const strict of [false, true]) {
  let line = `${mode.padEnd(6)} ${strict ? "엄격" : "기존"}`, used = "";
  for (const [n, Q] of [["개발", dev.Q], ["보류", hold.Q], ["상담형", consultPos]]) {
    let h = 0;
    for (const [q, exp] of Q) { const r = await get(q, mode, strict); used = r.used; if (r.items.some(i => exp.some(e => i.ref.includes(e)))) h++; }
    line += ` | ${n} ${h}/${Q.length}`;
  }
  let shown = 0, detail = [];
  for (const q of negs) { const r = await get(q, mode, strict); if (r.items.length) shown++; detail.push(`    ${q.slice(0, 22)} → ${fmt(r.items)}`); }
  console.log(`${line} | 무관 질의에 표시 ${shown}/${negs.length}   [${used}]`);
  if (strict) console.log(detail.join("\n"));
}

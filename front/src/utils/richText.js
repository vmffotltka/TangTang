/**
 * AI 답변에 섞여 오는 마크다운(굵게 · 번호 목록 · 글머리표 · 제목)을 다루는 도우미.
 * HTML 문자열을 만들지 않고 블록 · 조각 배열로만 돌려줘, 화면은 Vue 노드로 그립니다 (v-html 을 쓰지 않음).
 */

const BOLD = /\*\*([^*\n]+?)\*\*|__([^_\n]+?)__/g;
const HEADING = /^\s{0,3}#{1,6}\s+(.*)$/;
const ORDERED = /^\s{0,3}(\d{1,2})[.)]\s+(.*)$/;
const BULLET = /^\s{0,3}[-*•·]\s+(.*)$/;
const RULE = /^\s{0,3}(?:[-*_]\s*){3,}$/;

/** 한 줄 → [{ text, bold }]. 아직 닫히지 않은 ** (스트리밍 중) 와 짝 없는 ` 는 보이지 않게 뺍니다. */
export function inlineParts(line) {
  const parts = [];
  let last = 0;
  const push = (text, bold) => {
    const t = text.replace(/\*\*|__|`/g, "");
    if (t) parts.push({ text: t, bold });
  };
  for (const m of String(line).matchAll(BOLD)) {
    push(line.slice(last, m.index), false);
    push(m[1] ?? m[2], true);
    last = m.index + m[0].length;
  }
  push(String(line).slice(last), false);
  return parts;
}

/**
 * 글 → 블록 목록
 * { type: "p", lines: [parts…] } · { type: "h", parts } · { type: "ol", start, items: [[parts…]…] } · { type: "ul", items }
 * 번호 목록 사이에 빈 줄이 있어도("1. …\n\n2. …") 한 목록으로 묶습니다.
 */
export function richBlocks(text) {
  const blocks = [];
  let para = null,
    list = null,
    blank = false;
  const close = () => {
    para = null;
  };
  for (const raw of String(text || "")
    .replace(/\r/g, "")
    .split("\n")) {
    const line = raw.trimEnd();
    if (!line.trim()) {
      close();
      blank = true;
      continue;
    }
    if (RULE.test(line)) {
      close();
      list = null;
      continue;
    }
    let m;
    if ((m = line.match(HEADING))) {
      close();
      list = null;
      blocks.push({ type: "h", parts: inlineParts(m[1]) });
    } else if ((m = line.match(ORDERED)) || (m = line.match(BULLET))) {
      const type = m.length === 3 ? "ol" : "ul";
      const body = type === "ol" ? m[2] : m[1];
      close();
      if (!list || list.type !== type) {
        list = { type, items: [] };
        if (type === "ol") list.start = Number(m[1]);
        blocks.push(list);
      }
      list.items.push([inlineParts(body)]);
    } else if (list && !blank && list.items.length) {
      // 목록 항목 바로 아래 줄(빈 줄 없이)은 그 항목에 이어 붙임
      list.items[list.items.length - 1].push(inlineParts(line.trim()));
    } else {
      list = null;
      if (!para) {
        para = { type: "p", lines: [] };
        blocks.push(para);
      }
      para.lines.push(inlineParts(line.trim()));
    }
    blank = false;
  }
  return blocks;
}

/** 말풍선 · 판결문처럼 글자만 보여 줄 곳 - 굵게 · 제목 표시를 빼고 글머리표는 "·" 로 */
export function stripMarkdown(text) {
  return String(text || "")
    .replace(/\r/g, "")
    .split("\n")
    .filter((l) => !RULE.test(l) || !l.trim())
    .map((l) =>
      l
        .replace(HEADING, "$1")
        .replace(/^(\s{0,3})[-*•]\s+/, "$1· ")
        .replace(BOLD, (_, a, b) => a ?? b)
        .replace(/\*\*|__|`/g, ""),
    )
    .join("\n")
    .replace(/\n{3,}/g, "\n\n");
}

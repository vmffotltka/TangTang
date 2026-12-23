import { ROUND } from "./format";
import { stripMarkdown } from "./richText";

/** 변론에 남는 기록용 표시 - [사실1], [추가 진술], [의뢰인 진술서] 같은 것은 화면에서 뺍니다. */
const MARKS =
  /\s*\[(?:(?:사실|주장|증거)\s*\d*(?:\s*,\s*(?:사실|주장|증거)?\s*\d+)*|추가 진술|(?:의뢰인|상대) 진술서)\]\s*/g;
export const plainText = (text) =>
  stripMarkdown(text)
    .replace(MARKS, (m) => (/^\s|\s$/.test(m) ? " " : ""))
    .replace(/ +([.,])/g, "$1");

/** 말 속에 나온 조문 · 사건번호와 맞는 근거 카드 */
export function groundFor(line, grounds = []) {
  return grounds.find((g) => {
    if (g.type === "CASE" || g.type === "COURT") return line.includes(g.ref);
    const article = String(g.ref).match(/제\s*\d+\s*조(?:의\s*\d+)?/)?.[0];
    return (
      article && line.replace(/\s/g, "").includes(article.replace(/\s/g, ""))
    );
  });
}

/**
 * 법정에서 변호사가 하는 말은 "~합니다"체로 맞춥니다. 진술서 항목("본인이 50만 원을 보냈다")이나
 * 모델이 가끔 쓰는 "~했다 / ~한다"로 끝나는 문장의 끝만 바꿉니다.
 *  보냈다 → 보냈습니다 · 주장한다 → 주장합니다 · 먹는다 → 먹습니다 · 사이이다 → 사이입니다 · 있다 → 있습니다
 */
const HANGUL = 0xac00;
const withFinal = (ch, jong) => {
  const code = ch.charCodeAt(0) - HANGUL;
  return String.fromCharCode(HANGUL + code - (code % 28) + jong);
};
const finalOf = (ch) => {
  const code = ch.charCodeAt(0) - HANGUL;
  return code >= 0 && code < 11172 ? code % 28 : -1;
};
const PLAIN_END = /([가-힣])다(?=[.!?]?["'”’)\]]*\s*$)/;
export function polite(sentence) {
  return sentence.replace(PLAIN_END, (whole, last, at) => {
    const before = sentence.slice(0, at);
    if (/(습니|입니|합니|ㅂ니)$/.test(before + last)) return whole;
    if (last === "니") return before.endsWith("아") ? "닙니다" : whole; // 아니다 → 아닙니다 / 이미 "~니다"
    if (last === "는" && before) return "습니다"; // 먹는다 → 먹습니다
    const jong = finalOf(last);
    if (jong < 0) return whole;
    if (jong === 4) return `${withFinal(last, 17)}니다`; // ㄴ: 한다 → 합니다
    if (jong === 0) return `${withFinal(last, 17)}니다`; // 받침 없음: 이다 → 입니다
    return `${last}습니다`; // 보냈다 → 보냈습니다 · 있다 → 있습니다
  });
}
/**
 * 진술서의 "본인 · 상대방"을 법정에서 부르는 이름으로 - 원고 측 변호사에게 본인은 원고, 상대방은 피고입니다.
 * 원고 · 피고는 받침이 없어 조사를 바꿉니다 (본인이 → 원고가).
 */
const JOSA = { 이: "가", 은: "는", 을: "를", 과: "와" };
export function named(text, side) {
  const me = side === "D" ? "피고" : "원고";
  const other = side === "D" ? "원고" : "피고";
  return String(text || "").replace(
    /(?<![가-힣])(본인|상대방)(이|은|을|과)?/g,
    (m, who, josa) => (who === "본인" ? me : other) + (josa ? JOSA[josa] : ""),
  );
}

/** 문단 안의 문장마다 끝을 "~합니다"체로 */
export const politeText = (text) =>
  String(text || "")
    .split(/(?<=[.!?])(\s+)/)
    .map((part) => (/^\s+$/.test(part) ? part : polite(part)))
    .join("");

/** 긴 문단을 말풍선 하나에 담기 좋은 길이로 나눕니다. */
export function toLines(text, limit = 56) {
  const lines = [];
  for (const paragraph of stripMarkdown(text).split("\n")) {
    const sentences = paragraph
      .replace(MARKS, " ")
      .replace(/ +([.,!?])/g, "$1")
      .replace(/^\s*(?:[-•·*]|\d{1,2}[.)](?=\s))\s*/, "")
      .split(/(?<=[.!?])\s+/)
      .filter((s) => s.trim());
    let line = "";
    for (const s of sentences) {
      if (line && line.length + s.length > limit) {
        lines.push(line);
        line = "";
      }
      line = line ? `${line} ${s.trim()}` : s.trim();
    }
    if (line) lines.push(line);
  }
  return lines;
}

/**
 * 재판 기록을 순서대로 재생할 장면으로 바꿉니다.
 * 기록에 있는 문장만 말하게 하고, 판사의 말은 진행 안내뿐입니다 (판단을 미리 흘리지 않습니다).
 */
export function buildScript(trial, { lean = false, party = false } = {}) {
  const c = trial?.case;
  if (!c) return [];
  const beats = [];
  const add = (key, who, text, extra = {}) =>
    beats.push({ key, who, text, kind: "line", ...extra });
  const speak = (key, who, lines, extra, grounds) =>
    lines.forEach((text, i) =>
      add(`${key}-${i}`, who, text, {
        ...extra,
        step: i + 1,
        steps: lines.length,
        ground: groundFor(text, grounds),
      }),
    );

  add("open", "J", `지금부터 ‘${c.title}’ 재판을 시작하겠습니다.`, {
    chapter: "open",
    gavel: true,
  });
  const statements = ["P", "D"].map((side) =>
    trial.statements?.find((s) => s.side === side && s.confirmed),
  );
  if (statements.some(Boolean))
    add("statement", "J", "먼저 양측이 어떤 입장인지 들어보겠습니다.", {
      chapter: "open",
    });
  for (const s of statements.filter(Boolean))
    speak(
      `s${s.side}`,
      s.side,
      (s.lines || [])
        .slice(0, 3)
        .flatMap((line) => toLines(named(line, s.side)).map(polite)),
      {
        chapter: "open",
        label: "진술",
      },
    );

  for (const round of [1, 2, 3]) {
    const of = (side) =>
      trial.arguments?.find((a) => a.round === round && a.side === side);
    if (!of("P") && !of("D")) continue;
    beats.push({
      key: `r${round}`,
      kind: "title",
      who: "J",
      round,
      chapter: round,
      text: ROUND[round],
      gavel: true,
    });
    for (const side of ["P", "D"]) {
      const a = of(side);
      if (a)
        speak(
          `r${round}${side}`,
          side,
          toLines(named(a.summary || a.content, side)).map(politeText),
          {
            chapter: round,
            label: ROUND[round],
            pose: round === 2 ? "point" : "idle",
            instructed: !!(a.instruction || a.instructed),
          },
          a.grounds,
        );
    }
    if (lean && of("P") && of("D"))
      beats.push({
        key: `lean${round}`,
        kind: "lean",
        who: "J",
        round,
        chapter: round,
        text: "여기까지 들어보니, 누구 말에 더 끌리나요?",
      });
  }
  beats.push({
    key: "now",
    kind: "now",
    chapter: "now",
    ...closing(trial, party),
  });
  return beats;
}

/** 지금까지의 기록을 다 본 뒤 보여줄 현재 상황 */
function closing(trial, party) {
  const c = trial.case;
  const ready = (n) =>
    ["P", "D"].every((side) =>
      trial.arguments?.some((a) => a.round === n && a.side === side),
    );
  switch (c.status) {
    case "FILED":
    case "CONSULTING":
      return {
        who: "J",
        text: "양측이 AI 변호사와 준비하고 있습니다. 진술서가 모두 제출되면 변론이 시작됩니다.",
      };
    case "ARGUING":
      if (!c.currentRound || !ready(c.currentRound))
        return {
          who: "J",
          preparing: true,
          text: `변호사들이 ${ROUND[c.currentRound || 1]}을 준비하고 있습니다. 잠시만 기다려주세요.`,
        };
      return c.currentRound >= 3
        ? {
            who: "J",
            text: "변론이 모두 끝났습니다. 잠시만 기다려주세요.",
          }
        : {
            who: "J",
            text: party
              ? `잠시 휴정합니다. ${ROUND[c.currentRound + 1]} 전에 변호사와 작전을 짜 주세요.`
              : `잠시 휴정합니다. 다음은 ${ROUND[c.currentRound + 1]}입니다.`,
          };
    case "DELIBERATING":
      return {
        who: "J",
        text:
          c.type === "PUBLIC"
            ? "이것으로 변론을 마칩니다. 이제 배심원 여러분의 차례입니다."
            : "이것으로 변론을 마칩니다. 곧 판결하겠습니다.",
      };
    case "SENTENCED":
      return { who: "J", text: "판결이 선고되었습니다.", gavel: true };
    case "CLOSED":
      return { who: "J", text: "이 재판은 판결 없이 종료되었습니다." };
    case "RECESS":
      return { who: "J", text: "잠시 휴정합니다. 곧 다시 열겠습니다." };
    default:
      return {
        who: "J",
        preparing: true,
        text: "양측의 이야기를 모두 들었습니다. 판결문을 쓰고 있습니다.",
      };
  }
}

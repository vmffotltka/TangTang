// 판결 공유 (F16) - 판결문 카드 이미지(PNG)를 캔버스로 그리고, 공유 링크를 보냅니다.

const W = 1080;
const H = 1080;
const COLOR = {
  paper: "#f4f5f4",
  ink: "#1c3029",
  muted: "#69766f",
  line: "#d7dedb",
  brown: "#23493b",
  seal: "#23493b",
  green: "#315b49",
  gold: "#b9c5bf",
};

// 띄어쓰기 단위로 줄을 나누고, 한 낱말이 너무 길 때만 글자 단위로 자릅니다.
function wrap(ctx, text, maxWidth, maxLines) {
  const lines = [];
  let line = "";
  const push = (l) => lines.length < maxLines && lines.push(l);
  for (const word of String(text || "")
    .replace(/\s+/g, " ")
    .trim()
    .split(" ")) {
    const next = line ? `${line} ${word}` : word;
    if (ctx.measureText(next).width <= maxWidth) {
      line = next;
      continue;
    }
    if (line) push(line);
    line = "";
    for (const ch of word) {
      if (ctx.measureText(line + ch).width > maxWidth) {
        push(line);
        line = "";
      }
      line += ch;
    }
  }
  if (line) push(line);
  if (
    lines.length === maxLines &&
    ctx.measureText(lines[maxLines - 1]).width > maxWidth - 30
  )
    lines[maxLines - 1] = lines[maxLines - 1].slice(0, -2) + "…";
  return lines;
}

/** 카드 캔버스를 만듭니다. card = { caseNo, category, title, aiRuling, juryRuling, matched, penalty, instance, url } */
export async function drawVerdictCard(card) {
  if (document.fonts?.ready) await document.fonts.ready;
  const canvas = document.createElement("canvas");
  canvas.width = W;
  canvas.height = H;
  const ctx = canvas.getContext("2d");
  const serif = 'Pretendard, "Malgun Gothic", sans-serif';
  const sans = 'Pretendard, "Malgun Gothic", sans-serif';

  ctx.fillStyle = COLOR.paper;
  ctx.fillRect(0, 0, W, H);
  ctx.strokeStyle = COLOR.brown;
  ctx.lineWidth = 6;
  ctx.strokeRect(40, 40, W - 80, H - 80);
  ctx.lineWidth = 1.5;
  ctx.strokeRect(56, 56, W - 112, H - 112);

  ctx.textAlign = "center";
  ctx.fillStyle = COLOR.brown;
  ctx.font = `700 34px ${serif}`;
  ctx.fillText("탕탕 재판소", W / 2, 140);
  ctx.fillStyle = COLOR.muted;
  ctx.font = `500 26px ${sans}`;
  ctx.fillText(
    `${card.caseNo || ""} · ${card.category || ""} · ${card.instance || 1}심 판결`,
    W / 2,
    186,
  );

  ctx.fillStyle = COLOR.ink;
  ctx.font = `900 56px ${serif}`;
  const titleLines = wrap(ctx, card.title, W - 220, 2);
  titleLines.forEach((l, i) => ctx.fillText(l, W / 2, 290 + i * 72));

  // AI 판사 vs 배심원 민심
  const top = 470;
  ctx.fillStyle = "#ffffff";
  ctx.fillRect(110, top, W - 220, 230);
  ctx.strokeStyle = COLOR.line;
  ctx.strokeRect(110, top, W - 220, 230);
  ctx.fillStyle = COLOR.muted;
  ctx.font = `500 28px ${sans}`;
  ctx.fillText("AI 판사", 300, top + 70);
  ctx.fillText("배심원 민심", W - 300, top + 70);
  ctx.fillStyle = COLOR.ink;
  ctx.font = `900 52px ${serif}`;
  ctx.fillText(card.aiRuling || "-", 300, top + 150);
  ctx.fillText(card.juryRuling || "-", W - 300, top + 150);

  // 도장
  const stamp = card.matched ? COLOR.green : COLOR.seal;
  ctx.save();
  ctx.translate(W / 2, top + 115);
  ctx.rotate(-0.18);
  ctx.strokeStyle = stamp;
  ctx.lineWidth = 6;
  ctx.beginPath();
  ctx.arc(0, 0, 70, 0, Math.PI * 2);
  ctx.stroke();
  ctx.fillStyle = stamp;
  ctx.font = `900 40px ${serif}`;
  ctx.textBaseline = "middle";
  ctx.fillText(card.matched ? "일치" : "엇갈림", 0, 2);
  ctx.restore();

  // 형량
  if (card.penalty) {
    ctx.fillStyle = COLOR.brown;
    ctx.font = `700 28px ${sans}`;
    ctx.fillText("탕탕 미션", W / 2, 790);
    ctx.fillStyle = COLOR.ink;
    ctx.font = `500 32px ${sans}`;
    wrap(ctx, card.penalty, W - 260, 2).forEach((l, i) =>
      ctx.fillText(l, W / 2, 842 + i * 46),
    );
  }

  ctx.fillStyle = COLOR.muted;
  ctx.font = `500 22px ${sans}`;
  ctx.fillText(
    "재미를 위한 시뮬레이션이며 법적 효력이 없습니다",
    W / 2,
    H - 120,
  );
  ctx.fillStyle = COLOR.gold;
  ctx.font = `700 24px ${sans}`;
  ctx.fillText(card.url || "", W / 2, H - 84);
  return canvas;
}

export async function downloadVerdictCard(card, filename) {
  const canvas = await drawVerdictCard(card);
  const a = document.createElement("a");
  a.href = canvas.toDataURL("image/png");
  a.download = filename;
  a.click();
}

/** 공유 링크: 휴대폰은 기본 공유 창, PC 는 클립보드 복사. 복사했으면 'copied' */
export async function shareVerdictLink({ title, text, url }) {
  if (navigator.share) {
    try {
      await navigator.share({ title, text, url });
      return "shared";
    } catch (e) {
      if (e.name === "AbortError") return "cancelled";
    }
  }
  await navigator.clipboard.writeText(url);
  return "copied";
}

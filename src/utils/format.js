export function formatMeters(meters) {
  return meters < 1000 ? `${Math.round(meters)}m` : `${(meters / 1000).toFixed(1)}km`
}

// 로컬 기준 YYYY-MM-DD (toISOString 은 UTC 라 오전 9시 전엔 하루 밀림)
export function toDateString(date = new Date()) {
  const pad = (n) => String(n).padStart(2, '0')
  return `${date.getFullYear()}-${pad(date.getMonth() + 1)}-${pad(date.getDate())}`
}

/**
 * 관광지 소개 글을 읽기 좋게 문단으로 나눔 → [{ note, text }]
 * - 원문 줄바꿈으로 나누고, 한 문단이 너무 길면 문장 2~3개(약 170자)씩 끊음
 * - '◎', '※', '*' 로 시작하는 줄은 참고 정보 상자(note)로
 */
export function toOverviewBlocks(text) {
  const MAX_PARAGRAPH = 170
  return String(text ?? '')
    .split(/\n+/)
    .map((line) => line.trim())
    .filter(Boolean)
    .flatMap((block) => {
      if (/^[◎※*]/.test(block)) return [{ note: true, text: block.replace(/^[◎※*]\s*/, '') }]
      const paragraphs = []
      let current = ''
      block.split(/(?<=[.!?])\s+/).forEach((sentence) => {
        if (current && current.length + sentence.length > MAX_PARAGRAPH) {
          paragraphs.push(current)
          current = ''
        }
        current = current ? `${current} ${sentence}` : sentence
      })
      if (current) paragraphs.push(current)
      return paragraphs.map((paragraph) => ({ note: false, text: paragraph }))
    })
}

/** 카드에 넣을 소개 첫 문단 */
export function overviewLead(text) {
  return toOverviewBlocks(text).find((block) => !block.note)?.text ?? ''
}

/** 홈페이지 주소의 도메인 (주소가 이상하면 원문) */
export function hostOf(url) {
  try {
    return new URL(url).hostname
  } catch {
    return url
  }
}

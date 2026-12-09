import heroImage from '@/assets/images/worldcup-journey.png'

/** 사진이 없거나 깨졌을 때 보여 줄 그림 */
export const HERO_IMAGE = heroImage

/** 취향 선택지 → 그림 문자 */
export const SYMBOLS = {
  mountain: '⛰️', sea: '🌊', cycling: '🚲', walking: '👟', public: '🚆', car: '🚙', nature: '🌿', city: '🏙️',
  experience: '🎨', sightseeing: '🔭', shopping: '🛍️', rest: '☕', indoor: '🏛️', outdoor: '☀️', quiet: '🍃', lively: '🎈',
  heritage: '🏯', modern: '🖼️', photo: '📷', learning: '📚', gentle: '🌱', adventure: '🧗', architecture: '🏘️', garden: '🌷',
}
export const symbolOf = (value) => SYMBOLS[value] || '✦'

/** 여행 코스 일차별 색 */
export const DAY_COLORS = ['#176958', '#d3784b', '#3b6fb6']
export const dayColor = (day) => DAY_COLORS[(day - 1) % DAY_COLORS.length]

export const roundName = (size) => (size === 2 ? '결승' : `${size}강`)
export const validImage = (url) => (/^https?:\/\/[^\s]+$/.test(url || '') ? url : '')
export const km = (meters) => (meters >= 1000 ? `${(meters / 1000).toFixed(1)}km` : `${meters}m`)

/** 관광지 소개 글에서 찾은 근거 중 내가 고른 취향과 이어진 것 (최대 4개) */
export function matchedEvidence(candidate, preferences) {
  const values = new Set((preferences || []).map((p) => p.value))
  return (candidate.evidence || []).filter((e) => values.has(e.value)).slice(0, 4)
}

/** 문장을 근거 표현 기준으로 나눔 → [{ text, mark }] (v-html 없이 강조) */
export function highlightParts(quote, keyword) {
  if (!keyword) return [{ text: quote, mark: false }]
  return quote.split(keyword).flatMap((text, i) => (i ? [{ text: keyword, mark: true }, { text, mark: false }] : [{ text, mark: false }]))
}

/* ---------- 지난 리포트 (이 브라우저에 최근 5개) · 진행 중인 대진 id ---------- */

const REPORT_KEY = 'enjoytrip.worldcup.reports.v1'
const CURRENT_KEY = 'enjoytrip.worldcup.current'

const isReport = (r) =>
  r && typeof r.id === 'string' && [16, 32].includes(r.size) && r.winner && Array.isArray(r.standings) && r.standings.length === r.size &&
  Array.isArray(r.preferences) && Array.isArray(r.matches) && Array.isArray(r.traits) && Array.isArray(r.alternatives)

export function loadReports() {
  try {
    const stored = JSON.parse(localStorage.getItem(REPORT_KEY))
    return Array.isArray(stored) ? stored.filter(isReport).slice(0, 5) : []
  } catch {
    return []
  }
}

/** 저장하지 못하면 false */
export function storeReport(report) {
  try {
    localStorage.setItem(REPORT_KEY, JSON.stringify([report, ...loadReports().filter((r) => r.id !== report.id)].slice(0, 5)))
    return true
  } catch {
    return false
  }
}

export function removeReport(id) {
  try {
    localStorage.setItem(REPORT_KEY, JSON.stringify(loadReports().filter((r) => r.id !== id)))
    return true
  } catch {
    return false
  }
}

export const currentTournamentId = () => localStorage.getItem(CURRENT_KEY) || ''
export function rememberTournament(id) {
  try {
    if (id) localStorage.setItem(CURRENT_KEY, id)
    else localStorage.removeItem(CURRENT_KEY)
  } catch {
    /* 저장 공간을 쓸 수 없으면 새로고침했을 때 이어서 하기만 안 됨 */
  }
}

export function dateLabel(value) {
  const date = new Date(value)
  return Number.isNaN(date.getTime()) ? '' : date.toLocaleDateString('ko-KR')
}

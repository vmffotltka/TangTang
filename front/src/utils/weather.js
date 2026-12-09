import { toDateString } from './format'

const SKY_TYPES = { 1: ['맑음', '☀️'], 3: ['구름많음', '⛅'], 4: ['흐림', '☁️'] }
const PTY_TYPES = {
  1: ['비', '🌧️'], 2: ['비/눈', '🌨️'], 3: ['눈', '❄️'], 4: ['소나기', '🌦️'],
  5: ['빗방울', '🌦️'], 6: ['빗방울/눈날림', '🌨️'], 7: ['눈날림', '❄️'],
}

/** 하늘상태 · 강수형태 → [설명, 아이콘] */
export const describeWeather = ({ sky, pty }) => PTY_TYPES[pty] ?? SKY_TYPES[sky] ?? ['정보 없음', '❔']

export const formatTemp = (value) => (Number.isFinite(value) ? `${Math.round(value)}°` : '-')

// 'YYYY-MM-DD' → '10/2(금)'
export function formatDayLabel(date) {
  const [y, m, d] = date.split('-').map(Number)
  return `${m}/${d}(${'일월화수목금토'[new Date(y, m - 1, d).getDay()]})`
}

/** 오늘 기준 '오늘', '내일', '모레', '글피' (그 외는 날짜) */
export function formatRelativeDay(date) {
  const diff = Math.round((new Date(date) - new Date(toDateString())) / 86400000)
  return ['오늘', '내일', '모레', '글피'][diff] ?? formatDayLabel(date)
}

import http from './http'

/**
 * 날씨(기상청 단기예보) + 일출 · 일몰(한국천문연구원) - 서버가 공공데이터를 받아 정리한 결과
 * 단기예보는 오늘부터 3일 뒤까지만 제공됩니다.
 */
const cache = new Map()
function cached(key, loader) {
  if (!cache.has(key)) {
    const request = loader()
    cache.set(key, request)
    request.catch(() => cache.delete(key))
  }
  return cache.get(key)
}

// 소수 넷째 자리 ≈ 10m 면 충분 (같은 관광지 요청을 하나로 묶기 쉬움)
const coord = (value) => Number(value).toFixed(4)
const get = (url, params) => http.get(url, { params }).then((r) => r.data)

/** 현재 날씨 { temp, humidity, wind, pty, sky } */
export const fetchCurrentWeather = (lat, lng) =>
  cached(`now.${coord(lat)}.${coord(lng)}`, () => get('/api/weather/current', { lat: coord(lat), lng: coord(lng) }))

/** 날짜별 예보 { daily: { 'YYYY-MM-DD': { min, max, sky, pty, pop } } } */
export const fetchForecast = (lat, lng) =>
  cached(`fcst.${coord(lat)}.${coord(lng)}`, () => get('/api/weather/forecast', { lat: coord(lat), lng: coord(lng) }))

/** 일출 · 일몰 { location, sunrise, sunset } */
export const fetchSunTimes = (lat, lng, date) =>
  cached(`sun.${Number(lat).toFixed(2)}.${Number(lng).toFixed(2)}.${date}`, () =>
    get('/api/weather/sun', { lat: coord(lat), lng: coord(lng), date }))

import http from './http'

/**
 * 여행 동선 - 방문 순서대로 실제 도로를 따라가는 경로 (서버가 카카오 길찾기로 찾음)
 * points: [{ lat, lng }, ...] → { distance(m), duration(초, 자동차), road, legs: [{ distance, duration, road, path: [[위도, 경도]] }] }
 * 길찾기를 못 한 구간은 road=false 인 직선. 지도 뒤에서 조용히 불러오므로 진행 표시줄은 띄우지 않음
 */
const MAX_CACHED = 100
const cache = new Map()

export function fetchRoute(points) {
  const key = points.map((p) => `${Number(p.lat).toFixed(5)},${Number(p.lng).toFixed(5)}`).join(';')
  if (!cache.has(key)) {
    const request = http.get('/api/routes', { params: { points: key }, progress: false }).then((r) => r.data)
    request.catch(() => cache.delete(key)) // 실패하면 다음에 다시
    cache.set(key, request)
    if (cache.size > MAX_CACHED) cache.delete(cache.keys().next().value) // 가장 오래된 것부터
  }
  return cache.get(key)
}

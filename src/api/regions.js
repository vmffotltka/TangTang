import http from './http'

// 시도 · 구군 목록은 자주 바뀌지 않으므로 화면을 오가는 동안 한 번만 받아 둠
const cache = new Map()

function cached(key, loader) {
  if (!cache.has(key)) {
    const request = loader()
    cache.set(key, request)
    request.catch(() => cache.delete(key))
  }
  return cache.get(key)
}

/** [{ code, name }] */
export const getSidoList = () => cached('sido', () => http.get('/api/regions').then((r) => r.data))
export const getGugunList = (sidoCode) =>
  sidoCode
    ? cached(`gugun.${sidoCode}`, () => http.get(`/api/regions/${encodeURIComponent(sidoCode)}/guguns`).then((r) => r.data))
    : Promise.resolve([])

import http from './http'

/**
 * 관광지 API - 목록은 모두 { items, totalCount, isTruncated, skipped }
 * TourAPI 인증키는 서버에만 있고, 서버가 DB · TourAPI 에서 조회해 정리한 결과를 받음
 */
export const PAGE_SIZE = 100
export const MAX_ITEMS = 300 // 서버가 한 번에 돌려주는 최대 건수

const get = (url, params) => http.get(url, { params }).then((r) => r.data)

// 같은 요청은 한 번만 (지도 · 카드 · 상세보기가 같은 관광지를 물어볼 때)
const cache = new Map()
function cached(key, loader) {
  if (!cache.has(key)) {
    const request = loader()
    cache.set(key, request)
    request.catch(() => cache.delete(key)) // 실패하면 다음에 다시
  }
  return cache.get(key)
}

/** 지역별 (F101 ~ F103) */
export const fetchByRegion = ({ sidoCode, gugunCode, contentTypeId }, max) =>
  cached(`region.${sidoCode}.${gugunCode}.${contentTypeId}.${max}`, () =>
    get('/api/attractions', { sido: sidoCode, gugun: gugunCode, type: contentTypeId, max }))

/** 지도 중심 반경 radius(m) 안, 가까운 순 */
export const fetchNearby = ({ lat, lng, radius, contentTypeId }, max) =>
  get('/api/attractions/nearby', { lat: lat.toFixed(6), lng: lng.toFixed(6), radius: Math.round(radius), type: contentTypeId, max })

/** 지도 화면에 고르게 퍼진 대표 관광지 (칸 cell(m) 마다 한 곳) - 지도를 움직일 때마다 조용히 불러옴 */
export const fetchSpread = ({ swLat, swLng, neLat, neLng, cell, contentTypeId = '' }) => {
  const f = (v) => v.toFixed(5)
  return http
    .get('/api/attractions/spread', {
      params: { swLat: f(swLat), swLng: f(swLng), neLat: f(neLat), neLng: f(neLng), cell, type: contentTypeId },
      progress: false,
    })
    .then((r) => r.data)
}

/** 반경 안 여행코스 (여행코스는 대부분 지역 코드가 없어 좌표로 찾음) */
export const fetchCoursesNear = ({ lat, lng, radius }, max = PAGE_SIZE) =>
  get('/api/attractions/courses', { lat: lat.toFixed(6), lng: lng.toFixed(6), radius: Math.round(radius), max })

/** 이름 검색 - 같은 이름 → 검색어로 시작 → 나머지 순 */
export const searchAttractions = (keyword) => get('/api/attractions/search', { keyword })

/** 상세 (소개 · 홈페이지 · 사진들) */
export const fetchDetail = (contentId) =>
  cached(`detail.${contentId}`, () => get(`/api/attractions/${encodeURIComponent(contentId)}`))

/** 후기 (F119) - { blogs: [{ title, contents, url, blogName, thumbnail, datetime }], placeUrl, mapSearchUrl, moreUrl }
 *  상세 창이 뜬 뒤 따로 불러오므로 화면 위 진행 표시줄은 띄우지 않음 */
export const fetchReviews = (contentId) =>
  cached(`reviews.${contentId}`, () =>
    http.get(`/api/attractions/${encodeURIComponent(contentId)}/reviews`, { progress: false }).then((r) => r.data))

/** 한국관광공사 추천 사진 (F112) - keyword 예: '부산 해운대구' */
export const fetchGallery = (keyword, limit = 12) =>
  cached(`gallery.${keyword}.${limit}`, () => get('/api/attractions/gallery', { keyword, limit }))

/* ---------- 관리자 관광지 등록 (F115) ---------- */

/** 관리자가 등록한 관광지 목록 */
export const fetchAdminAttractions = () => http.get('/api/attractions/admin').then((r) => r.data)
/** 등록 → { contentId, message } */
export const registAttraction = (form) => http.post('/api/attractions', form).then((r) => r.data)
export const deleteAttraction = (contentId) => http.delete(`/api/attractions/${encodeURIComponent(contentId)}`)

import http from './http'

/**
 * 나의 여행계획 (F104) - 로그인한 회원의 계획만
 * 계획: { id, title, startDate, endDate, budget, memo, places: [{ contentId, title, addr, image, lat, lng, day }], totalDistance, createdAt, updatedAt }
 */
export const fetchPlans = () => http.get('/api/plans').then((r) => r.data)
/** 저장 → { plan, created } (id 가 있으면 수정) */
export const savePlan = (plan) =>
  (plan.id ? http.put(`/api/plans/${plan.id}`, plan) : http.post('/api/plans', plan)).then((r) => r.data)
export const deletePlan = (id) => http.delete(`/api/plans/${id}`)
/** 여행지마다 반경 2km 안 충전소 (가까운 순 3곳) [{ seq, statId, statNm, busiNm, lat, lng, distance, maxOutput, available, total }] */
export const fetchRouteChargers = (id) => http.get(`/api/plans/${id}/chargers`).then((r) => r.data)

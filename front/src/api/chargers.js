import http from './http'

/** 구군의 충전소 목록 (한국환경공단 실시간 정보를 서버가 충전소 단위로 묶음) */
export const fetchChargers = (sido, gugun, { progress = true } = {}) =>
  http.get('/api/chargers', { params: { sido, gugun }, progress }).then((r) => r.data)

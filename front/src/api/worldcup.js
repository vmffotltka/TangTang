import http from './http'

/**
 * 여행지 월드컵 (AI 취향 분석) - 대진과 순위는 서버가 관리하고, 브라우저는 대진 id 만 기억함
 */
/** 취향 질문 [{ key, label, left: { value, label, description }, right }] */
export const fetchQuestions = () => http.get('/api/worldcup/options').then((r) => r.data)
/** 진행 중인 대진 (없거나 만료됐으면 null) */
export const fetchCurrent = (id) =>
  id ? http.get('/api/worldcup/current', { params: { id } }).then((r) => r.data || null) : Promise.resolve(null)
/** 시작 { preferences, sidoCode, size } → 대진 상태 (AI 가 후보를 고르므로 오래 걸릴 수 있어 시간 제한 없음) */
export const startWorldcup = (body) => http.post('/api/worldcup', body).then((r) => r.data)
export const vote = (body) => http.post('/api/worldcup/votes', body).then((r) => r.data)
export const undoVote = (id) => http.post('/api/worldcup/undo', { id }).then((r) => r.data)
/** 결승까지 고른 뒤 취향 리포트 (AI 해석) */
export const fetchReport = (id) => http.post('/api/worldcup/report', null, { params: { id } }).then((r) => r.data)
/** 리포트의 관광지로 일차별 여행 코스 { contentIds, days, transport } */
export const makeCourse = (body) => http.post('/api/worldcup/course', body).then((r) => r.data)

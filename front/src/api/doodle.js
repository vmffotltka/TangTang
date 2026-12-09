import http from './http'

/**
 * 낙서로 코스 만들기 - 그린 선(path: [[위도, 경도], ...])을 따라 들를 곳 count 곳 (theme: all | sights | food)
 * → { length, width, candidates, stops: [{ contentId, contentTypeId, title, addr, image, lat, lng, progress, offset }] }
 * 화면에 따로 '찾는 중' 연출이 있어 진행 표시줄은 띄우지 않음
 */
export const makeDoodleCourse = ({ path, count, theme }) =>
  http.post('/api/doodle/course', { path, count, theme }, { progress: false }).then((r) => r.data)

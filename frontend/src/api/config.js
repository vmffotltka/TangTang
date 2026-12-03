import http from './http'

let request = null

/** 화면에 필요한 공개 설정 { kakaoJsKey } */
export function getAppConfig() {
  request ??= http.get('/api/config').then((r) => r.data)
  request.catch(() => (request = null))
  return request
}

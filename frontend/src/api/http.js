import axios from 'axios'
import { useAuthStore } from '@/stores/auth'

/**
 * 서버 API 호출 (axios)
 * - Access Token 이 있으면 Authorization: Bearer 헤더를 붙임
 * - 401 이면 Refresh Token(HttpOnly 쿠키)으로 한 번 재발급 받고 같은 요청을 다시 보냄
 * - 실패하면 서버가 보낸 { message } 를 error.message 로 (화면에서 그대로 보여 줌)
 */
export const API_ROOT = '/enjoytrip'

const http = axios.create({
  baseURL: API_ROOT,
  withCredentials: true,
  headers: { Accept: 'application/json' },
  // ?a=&b=1 처럼 빈 값은 보내지 않음
  paramsSerializer: {
    serialize: (params) =>
      new URLSearchParams(
        Object.entries(params).filter(([, v]) => v !== undefined && v !== null && v !== ''),
      ).toString(),
  },
})

http.interceptors.request.use((config) => {
  const token = useAuthStore().accessToken
  if (token) config.headers.Authorization = `Bearer ${token}`
  return config
})

http.interceptors.response.use(
  (response) => response,
  async (error) => {
    const { config, response } = error
    const isAuthCall = config?.url?.startsWith('/api/auth/')
    if (response?.status === 401 && config && !config._retried && !isAuthCall) {
      const auth = useAuthStore()
      if (auth.accessToken && (await auth.refresh())) {
        config._retried = true
        return http(config)
      }
    }
    return Promise.reject(toApiError(error))
  },
)

/** 서버 메시지를 담은 Error (status, data 포함) */
export function toApiError(error) {
  if (!error.response) {
    return Object.assign(new Error('서버에 연결하지 못했습니다. 잠시 후 다시 시도해주세요.'), { status: 0 })
  }
  const { status, data } = error.response
  const message = data?.message ?? `요청을 처리하지 못했습니다. (${status})`
  return Object.assign(new Error(message), { status, data })
}

export default http

import { defineStore } from 'pinia'
import { computed, ref } from 'vue'
import { jwtDecode } from 'jwt-decode'
import * as authApi from '@/api/auth'

/**
 * 로그인 상태 (JWT)
 * - Access Token 은 메모리(이 store)에만 둠 → XSS 로 localStorage 를 읽어 가는 위험을 줄임
 * - 로그인 사용자(아이디 · 이름 · 권한)와 만료 시각은 jwt-decode 로 토큰에서 읽음
 *   (서명 검증은 서버가 함. 화면은 표시와 재발급 시점 계산에만 씀)
 * - 새로고침하면 HttpOnly 쿠키의 Refresh Token 으로 다시 받음 (restore)
 * - 만료 1분 전에 미리 재발급
 */
export const useAuthStore = defineStore('auth', () => {
  const accessToken = ref(null)
  const claims = computed(() => {
    if (!accessToken.value) return null
    try {
      return jwtDecode(accessToken.value) // { sub, name, role, iat, exp }
    } catch {
      return null
    }
  })
  const user = computed(() => (claims.value ? { id: claims.value.sub, name: claims.value.name, role: claims.value.role } : null))

  const isLoggedIn = computed(() => user.value !== null)
  const isAdmin = computed(() => user.value?.role === 'admin')

  let refreshTimer = null
  let refreshing = null

  function apply({ accessToken: token }) {
    accessToken.value = token
    clearTimeout(refreshTimer)
    const exp = claims.value?.exp
    if (exp) {
      const secondsLeft = exp - Date.now() / 1000
      refreshTimer = setTimeout(() => refresh(), Math.max(10, secondsLeft - 60) * 1000)
    }
  }

  function clear() {
    clearTimeout(refreshTimer)
    accessToken.value = null
  }

  async function login(id, password) {
    apply(await authApi.login(id, password))
  }

  /** Refresh Token 으로 새 Access Token (동시에 여러 요청이 실패해도 한 번만 요청). 성공 여부 반환 */
  function refresh() {
    refreshing ??= authApi
      .refresh()
      .then((data) => {
        apply(data)
        return true
      })
      .catch(() => {
        clear()
        return false
      })
      .finally(() => {
        refreshing = null
      })
    return refreshing
  }

  /** 앱 시작 시 로그인 복원 (쿠키가 없으면 비로그인) */
  async function restore() {
    await refresh()
  }

  async function logout() {
    try {
      await authApi.logout()
    } finally {
      clear()
    }
  }

  /** 회원정보 수정으로 이름이 바뀌면 서버가 새 토큰을 줌 */
  function updateUser({ accessToken: token }) {
    apply({ accessToken: token })
  }

  return { user, accessToken, isLoggedIn, isAdmin, login, refresh, restore, logout, clear, updateUser }
})

import { defineStore } from 'pinia'
import { computed, ref } from 'vue'
import * as authApi from '@/api/auth'

/**
 * 로그인 상태 (JWT)
 * - Access Token 은 메모리(이 store)에만 둠 → XSS 로 localStorage 를 읽어 가는 위험을 줄임
 * - 새로고침하면 HttpOnly 쿠키의 Refresh Token 으로 다시 받음 (restore)
 * - 만료 1분 전에 미리 재발급
 */
export const useAuthStore = defineStore('auth', () => {
  const user = ref(null) // { id, name, role }
  const accessToken = ref(null)

  const isLoggedIn = computed(() => user.value !== null)
  const isAdmin = computed(() => user.value?.role === 'admin')

  let refreshTimer = null
  let refreshing = null

  function apply({ accessToken: token, expiresIn, user: info }) {
    accessToken.value = token
    if (info) user.value = info
    clearTimeout(refreshTimer)
    if (expiresIn) {
      refreshTimer = setTimeout(() => refresh(), Math.max(10, expiresIn - 60) * 1000)
    }
  }

  function clear() {
    clearTimeout(refreshTimer)
    user.value = null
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

  /** 회원정보 수정으로 이름이 바뀌었을 때 */
  function updateUser({ accessToken: token, member }) {
    accessToken.value = token
    user.value = { ...user.value, name: member.memberName }
  }

  return { user, accessToken, isLoggedIn, isAdmin, login, refresh, restore, logout, clear, updateUser }
})

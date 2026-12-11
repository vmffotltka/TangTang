import { defineStore } from 'pinia'
import http, { TOKEN_KEY } from '@/api/http'
import { useCasesStore } from '@/stores/cases'

const MEMBER_KEY = 'court.member'

export const useAuthStore = defineStore('auth', {
  state: () => ({
    token: localStorage.getItem(TOKEN_KEY),
    member: JSON.parse(localStorage.getItem(MEMBER_KEY) || 'null'),
  }),
  getters: {
    loggedIn: (s) => !!s.token,
    isAdmin: (s) => s.member?.role === 'ADMIN',
  },
  actions: {
    async login(email, password) {
      const res = await http.post('/auth/login', { email, password })
      this.save(res.accessToken, res.member)
    },
    async signup(form) {
      await http.post('/members', form)
      await this.login(form.email, form.password)
    },
    async logout() {
      try {
        if (this.token) await http.post('/auth/logout')
      } finally {
        this.clear()
      }
    },
    save(token, member) {
      this.token = token
      this.member = member
      localStorage.setItem(TOKEN_KEY, token)
      localStorage.setItem(MEMBER_KEY, JSON.stringify(member))
    },
    setMember(member) {
      this.member = member
      localStorage.setItem(MEMBER_KEY, JSON.stringify(member))
    },
    clear() {
      this.token = null
      this.member = null
      localStorage.removeItem(TOKEN_KEY)
      localStorage.removeItem(MEMBER_KEY)
      useCasesStore().$reset() // 사건 상세의 mySide(내 편)는 사용자마다 다르므로 비웁니다
    },
  },
})

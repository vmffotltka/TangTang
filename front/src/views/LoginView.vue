<script setup>
import { ref } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import http from '@/api/http'
import { useAuthStore } from '@/stores/auth'

const auth = useAuthStore()
const route = useRoute()
const router = useRouter()
const mode = ref('login')
const form = ref({ email: '', password: '', nickname: '' })
const error = ref('')
const message = ref('')
const busy = ref(false)

async function submit() {
  error.value = ''
  message.value = ''
  busy.value = true
  try {
    if (mode.value === 'login') {
      await auth.login(form.value.email, form.value.password)
      router.replace(route.query.redirect || '/')
    } else {
      const res = await http.post('/auth/password-reset', { email: form.value.email, nickname: form.value.nickname })
      message.value = `임시 비밀번호: ${res.temporaryPassword} - 로그인 후 마이페이지에서 바꿔 주세요.`
    }
  } catch (e) {
    error.value = e.message
  } finally {
    busy.value = false
  }
}
</script>

<template>
  <div class="narrow auth">
    <div class="card">
      <div class="tabs">
        <button :class="{ active: mode === 'login' }" @click="mode = 'login'">로그인</button>
        <button :class="{ active: mode === 'reset' }" @click="mode = 'reset'">비밀번호 찾기</button>
      </div>
      <form class="stack" @submit.prevent="submit">
        <label class="field"><span>이메일</span><input v-model="form.email" class="input" type="email" autocomplete="email" required /></label>
        <label v-if="mode === 'login'" class="field"><span>비밀번호</span><input v-model="form.password" class="input" type="password" autocomplete="current-password" required /></label>
        <label v-else class="field"><span>닉네임</span><input v-model="form.nickname" class="input" required /><small>가입할 때 쓴 닉네임이 맞으면 임시 비밀번호를 발급합니다.</small></label>
        <p v-if="error" class="error">{{ error }}</p>
        <p v-if="message" class="info-box">{{ message }}</p>
        <button class="btn primary block" :disabled="busy">{{ mode === 'login' ? '로그인' : '임시 비밀번호 받기' }}</button>
      </form>
      <p class="center small muted" style="margin-top: 16px">처음이신가요? <RouterLink :to="{ name: 'signup', query: route.query }" class="side-p">회원가입</RouterLink></p>
      <p class="center small muted">시연 계정: user01@court.kr / pass1234 · 관리자 admin@court.kr / admin1234</p>
    </div>
  </div>
</template>

<style scoped>
.auth { max-width: 440px; }
</style>

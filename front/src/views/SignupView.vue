<script setup>
import { ref } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import { useAuthStore } from '@/stores/auth'

const auth = useAuthStore()
const route = useRoute()
const router = useRouter()
const form = ref({ email: '', password: '', password2: '', nickname: '' })
const error = ref('')
const busy = ref(false)

async function submit() {
  error.value = ''
  if (form.value.password !== form.value.password2) {
    error.value = '비밀번호 확인이 일치하지 않습니다.'
    return
  }
  busy.value = true
  try {
    await auth.signup({ email: form.value.email, password: form.value.password, nickname: form.value.nickname })
    router.replace(route.query.redirect || '/')
  } catch (e) {
    error.value = e.message
  } finally {
    busy.value = false
  }
}
</script>

<template>
  <div class="narrow" style="max-width: 440px">
    <div class="card">
      <div class="page-head"><h1>회원가입</h1><p>배심원으로 투표하고, 내 사건을 접수할 수 있습니다.</p></div>
      <form class="stack" @submit.prevent="submit">
        <label class="field"><span>이메일</span><input v-model="form.email" class="input" type="email" autocomplete="email" required /></label>
        <label class="field"><span>닉네임</span><input v-model="form.nickname" class="input" minlength="2" maxlength="12" required /><small>2~12자. 재판에서는 원고 · 피고로만 표시됩니다.</small></label>
        <label class="field"><span>비밀번호</span><input v-model="form.password" class="input" type="password" minlength="8" autocomplete="new-password" required /><small>8자 이상</small></label>
        <label class="field"><span>비밀번호 확인</span><input v-model="form.password2" class="input" type="password" autocomplete="new-password" required /></label>
        <p v-if="error" class="error">{{ error }}</p>
        <button class="btn primary block" :disabled="busy">가입하기</button>
      </form>
    </div>
  </div>
</template>

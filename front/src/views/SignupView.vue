<script setup>
import { ref } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import { useAuthStore } from '@/stores/auth'

const auth = useAuthStore()
const route = useRoute()
const router = useRouter()
const form = ref({ email: '', password: '', password2: '', nickname: '', bio: '' })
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
    await auth.signup({ email: form.value.email, password: form.value.password, nickname: form.value.nickname, bio: form.value.bio || null })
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
        <label class="field"><span>이메일 <b class="req">*</b></span><input v-model="form.email" class="input" type="email" autocomplete="email" required /></label>
        <label class="field"><span>닉네임 <b class="req">*</b></span><input v-model="form.nickname" class="input" minlength="2" maxlength="12" required /><small>2~12자. 재판에서는 원고 · 피고로만 표시됩니다.</small></label>
        <label class="field"><span>비밀번호 <b class="req">*</b></span><input v-model="form.password" class="input" type="password" minlength="8" autocomplete="new-password" required /><small>8자 이상</small></label>
        <label class="field"><span>비밀번호 확인 <b class="req">*</b></span><input v-model="form.password2" class="input" type="password" autocomplete="new-password" required /></label>
        <label class="field"><span>한 줄 소개 <span class="opt">선택</span></span><input v-model="form.bio" class="input" maxlength="60" placeholder="예) 탕수육은 찍먹파입니다" /><small>마이페이지에 보입니다. 나중에 바꿀 수 있습니다.</small></label>
        <p class="muted small"><b class="req">*</b> 필수 · <span class="opt">선택</span> 항목은 비워 두어도 됩니다.</p>
        <p v-if="error" class="error">{{ error }}</p>
        <button class="btn primary block" :disabled="busy">가입하기</button>
      </form>
    </div>
  </div>
</template>

<style scoped>
.req { color: var(--seal); }
.opt { font-size: 0.75rem; font-weight: 500; color: var(--muted); border: 1px solid var(--line); border-radius: 999px; padding: 0 6px; margin-left: 4px; }
</style>

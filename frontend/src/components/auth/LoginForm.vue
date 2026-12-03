<script setup>
import { onMounted, reactive, ref } from 'vue'
import { useAuthStore } from '@/stores/auth'
import { useUiStore } from '@/stores/ui'

const emit = defineEmits(['switch', 'done'])
const auth = useAuthStore()
const ui = useUiStore()

// 아이디 저장: 이 브라우저에만 보관 (비밀번호는 저장하지 않음)
const SAVE_ID_KEY = 'enjoytrip.savedId'
const form = reactive({ id: localStorage.getItem(SAVE_ID_KEY) ?? '', password: '', saveId: Boolean(localStorage.getItem(SAVE_ID_KEY)) })
const error = ref('')
const submitting = ref(false)
const idInput = ref(null)
const passwordInput = ref(null)

onMounted(() => (form.id ? passwordInput : idInput).value?.focus())

async function submit() {
  error.value = ''
  if (!form.id.trim() || !form.password) {
    error.value = '아이디와 비밀번호를 입력하세요.'
    return
  }
  submitting.value = true
  try {
    await auth.login(form.id.trim(), form.password)
    if (form.saveId) localStorage.setItem(SAVE_ID_KEY, form.id.trim())
    else localStorage.removeItem(SAVE_ID_KEY)
    ui.notify(`${auth.user.name}님, 반가워요!`, { type: 'success' })
    emit('done')
  } catch (e) {
    error.value = e.message
    form.password = ''
  } finally {
    submitting.value = false
  }
}
</script>

<template>
  <form novalidate @submit.prevent="submit">
    <div class="modal-body">
      <div class="mb-3">
        <label for="login-id" class="form-label">아이디</label>
        <input id="login-id" ref="idInput" v-model="form.id" type="text" class="form-control" autocomplete="username" />
      </div>
      <div class="mb-3">
        <label for="login-password" class="form-label">비밀번호</label>
        <input id="login-password" ref="passwordInput" v-model="form.password" type="password" class="form-control" autocomplete="current-password" />
      </div>
      <div class="form-check">
        <input id="login-save-id" v-model="form.saveId" class="form-check-input" type="checkbox" />
        <label class="form-check-label" for="login-save-id">아이디 저장</label>
      </div>
      <div v-if="error" class="alert alert-danger py-2 mt-3 mb-0" role="alert">{{ error }}</div>
    </div>
    <div class="modal-footer justify-content-between">
      <button type="button" class="btn btn-link px-0" @click="emit('switch', 'find')">비밀번호 찾기</button>
      <div class="d-flex gap-2">
        <button type="button" class="btn btn-outline-secondary" @click="emit('switch', 'signup')">회원가입</button>
        <button type="submit" class="btn btn-primary" :disabled="submitting">{{ submitting ? '로그인 중...' : '로그인' }}</button>
      </div>
    </div>
  </form>
</template>

<script setup>
import { reactive, ref } from 'vue'
import { resetPassword } from '@/api/auth'

const emit = defineEmits(['switch'])
const form = reactive({ id: '', email: '' })
const result = ref(null) // { ok, message, tempPassword }
const submitting = ref(false)

async function submit() {
  if (!form.id.trim() || !form.email.trim()) {
    result.value = { ok: false, message: '아이디와 이메일을 입력하세요.' }
    return
  }
  submitting.value = true
  try {
    const { tempPassword } = await resetPassword(form.id.trim(), form.email.trim())
    result.value = { ok: true, tempPassword }
  } catch (e) {
    result.value = { ok: false, message: e.message }
  } finally {
    submitting.value = false
  }
}
</script>

<template>
  <form novalidate @submit.prevent="submit">
    <div class="modal-body">
      <p class="small text-secondary">가입할 때 입력한 아이디와 이메일을 입력하면 임시 비밀번호를 발급합니다.</p>
      <div class="mb-3">
        <label for="find-id" class="form-label">아이디</label>
        <input id="find-id" v-model="form.id" type="text" class="form-control" autocomplete="username" />
      </div>
      <div class="mb-3">
        <label for="find-email" class="form-label">이메일</label>
        <input id="find-email" v-model="form.email" type="email" class="form-control" placeholder="example@naver.com" />
      </div>
      <div v-if="result" class="alert py-2 mb-0" :class="result.ok ? 'alert-success' : 'alert-danger'" role="status">
        <template v-if="result.ok">
          임시 비밀번호: <strong class="user-select-all">{{ result.tempPassword }}</strong><br />
          로그인한 뒤 마이페이지에서 비밀번호를 바꿔 주세요.
        </template>
        <template v-else>{{ result.message }}</template>
      </div>
    </div>
    <div class="modal-footer">
      <button type="button" class="btn btn-outline-secondary" @click="emit('switch', 'login')">로그인으로</button>
      <button type="submit" class="btn btn-primary" :disabled="submitting">임시 비밀번호 발급</button>
    </div>
  </form>
</template>

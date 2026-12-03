<script setup>
import { reactive, ref } from 'vue'
import { checkIdAvailable, join } from '@/api/members'
import { useUiStore } from '@/stores/ui'
import MemberFields from '@/components/member/MemberFields.vue'
import { ID_PATTERN, validateMember } from '@/utils/memberRules'

const emit = defineEmits(['switch'])
const ui = useUiStore()

const empty = () => ({ id: '', name: '', password: '', passwordConfirm: '', emailId: '', emailDomain: '', sido: '', gugun: '' })
const form = reactive(empty())
const errors = ref({})
const idMessage = ref('') // 사용 가능한 아이디 안내
const submitting = ref(false)
const formKey = ref(0) // 초기화할 때 지역 선택까지 새로 그림

// 아이디 칸을 벗어나면 중복 확인
async function checkId() {
  idMessage.value = ''
  const id = form.id.trim()
  if (!id) return
  if (!ID_PATTERN.test(id)) {
    errors.value = { ...errors.value, id: '아이디는 영문 소문자·숫자 4~12자입니다.' }
    return
  }
  try {
    const available = await checkIdAvailable(id)
    const { id: _removed, ...rest } = errors.value
    errors.value = available ? rest : { ...rest, id: '이미 사용 중인 아이디입니다.' }
    if (available) idMessage.value = '사용할 수 있는 아이디입니다.'
  } catch {
    // 확인 실패는 가입할 때 서버가 다시 검사
  }
}

function reset() {
  Object.assign(form, empty())
  errors.value = {}
  idMessage.value = ''
  formKey.value++
}

async function submit() {
  form.id = form.id.trim()
  errors.value = validateMember(form, { isNew: true })
  if (Object.keys(errors.value).length > 0) return

  submitting.value = true
  try {
    const result = await join(form)
    ui.notify(`${result.name}님, 가입을 환영해요! 로그인해 주세요.`, { type: 'success' })
    reset()
    emit('switch', 'login')
  } catch (e) {
    if (e.data?.errors) errors.value = e.data.errors
    else ui.notify(e.message, { type: 'danger' })
  } finally {
    submitting.value = false
  }
}
</script>

<template>
  <form novalidate @submit.prevent="submit">
    <div class="modal-body">
      <div class="mb-3">
        <label for="signup-id" class="form-label">아이디</label>
        <input id="signup-id" v-model="form.id" type="text" class="form-control"
          :class="{ 'is-invalid': errors.id, 'is-valid': idMessage && !errors.id }" autocomplete="username"
          aria-describedby="signup-id-help" @blur="checkId" @input="idMessage = ''" />
        <div id="signup-id-help" class="form-text">영문 소문자·숫자 4~12자</div>
        <div class="invalid-feedback">{{ errors.id }}</div>
        <div class="valid-feedback">{{ idMessage }}</div>
      </div>
      <MemberFields :key="formKey" v-model="form" id-prefix="signup" :errors="errors" is-new
        @error="ui.notify($event, { type: 'danger' })" />
    </div>
    <div class="modal-footer">
      <button type="button" class="btn btn-link me-auto px-0" @click="emit('switch', 'login')">이미 회원이신가요? 로그인</button>
      <button type="button" class="btn btn-outline-secondary" @click="reset">초기화</button>
      <button type="submit" class="btn btn-primary" :disabled="submitting">회원가입</button>
    </div>
  </form>
</template>

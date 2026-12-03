<script setup>
import { computed, onMounted, ref, watch } from 'vue'
import { useRouter } from 'vue-router'
import { Modal } from 'bootstrap'
import { useUiStore } from '@/stores/ui'
import LoginForm from './LoginForm.vue'
import SignupForm from './SignupForm.vue'
import FindPasswordForm from './FindPasswordForm.vue'

// 로그인 · 회원가입 · 비밀번호 찾기 - 모달 하나에서 내용만 바꿔 보여 줌 (모달끼리 겹치지 않도록)
const ui = useUiStore()
const router = useRouter()
const el = ref(null)
let modal = null

const TITLES = { login: '로그인', signup: '회원가입', find: '비밀번호 찾기' }
const kind = ref('login') // 닫히는 동안에도 내용을 유지하려고 따로 둠
const title = computed(() => TITLES[kind.value])

onMounted(() => {
  modal = new Modal(el.value)
  el.value.addEventListener('hidden.bs.modal', () => {
    ui.closeAuth()
    ui.afterLogin = null
  })
})

watch(
  () => ui.authModal,
  (value) => {
    if (value) {
      kind.value = value
      modal.show()
    } else {
      modal.hide()
    }
  },
)

function onLoggedIn() {
  const target = ui.afterLogin
  ui.afterLogin = null
  ui.closeAuth()
  if (target) router.push(target)
}
</script>

<template>
  <div ref="el" class="modal fade" tabindex="-1" aria-labelledby="authModalLabel" aria-hidden="true">
    <div class="modal-dialog modal-dialog-centered" :class="{ 'modal-dialog-scrollable': kind === 'signup' }">
      <div class="modal-content">
        <div class="modal-header">
          <h1 id="authModalLabel" class="modal-title fs-5">{{ title }}</h1>
          <button type="button" class="btn-close" aria-label="닫기" @click="ui.closeAuth()"></button>
        </div>
        <LoginForm v-if="kind === 'login'" @switch="ui.openAuth($event)" @done="onLoggedIn" />
        <SignupForm v-else-if="kind === 'signup'" @switch="ui.openAuth($event)" />
        <FindPasswordForm v-else @switch="ui.openAuth($event)" />
      </div>
    </div>
  </div>
</template>

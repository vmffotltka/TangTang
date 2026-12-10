<script setup>
import { onMounted, ref } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import http from '@/api/http'
import { useAuthStore } from '@/stores/auth'
import { formatDate, remaining } from '@/utils/format'

const route = useRoute()
const router = useRouter()
const auth = useAuthStore()
const invite = ref(null)
const error = ref('')
const busy = ref(false)

onMounted(async () => {
  try {
    invite.value = await http.get(`/invites/${route.params.code}`)
  } catch (e) {
    error.value = e.message
  }
})

async function accept() {
  if (!auth.loggedIn) return router.push({ name: 'login', query: { redirect: route.fullPath } })
  busy.value = true
  try {
    const c = await http.post(`/invites/${route.params.code}/accept`)
    router.push(`/cases/${c.caseId}/consult`)
  } catch (e) {
    error.value = e.message
  } finally {
    busy.value = false
  }
}
</script>

<template>
  <div class="narrow">
    <div class="page-head"><p class="eyebrow">S04 · 소환장</p><h1>재판에 초대되었습니다</h1></div>
    <p v-if="error" class="error card">{{ error }}</p>
    <div v-if="invite" class="card stack summons">
      <p class="muted small">{{ invite.caseNo }} · {{ invite.category }}</p>
      <h2>{{ invite.title }}</h2>
      <p class="pre">{{ invite.summary }}</p>
      <p>원고 <b>{{ invite.plaintiffNickname }}</b> 님이 당신을 피고로 사건을 접수했습니다.</p>
      <p v-if="invite.accepted" class="info-box">이미 응답한 초대입니다.</p>
      <p v-else class="notice-box">응답 기한 {{ formatDate(invite.responseDeadline, true) }} ({{ remaining(invite.responseDeadline) }}) · 기한이 지나면 AI 국선변호인이 대신 변론합니다.</p>
      <button v-if="!invite.accepted" class="btn primary block" :disabled="busy" @click="accept">{{ auth.loggedIn ? '응하고 AI 변호사와 상담하기' : '로그인하고 응하기' }}</button>
      <RouterLink v-else :to="`/cases/${invite.caseId}`" class="btn block">법정으로 가기</RouterLink>
    </div>
  </div>
</template>

<style scoped>
.page-head .eyebrow { color: var(--seal); font-weight: 700; font-size: 0.8rem; letter-spacing: 0.1em; }
.summons { border-top: 6px double var(--brown); }
</style>

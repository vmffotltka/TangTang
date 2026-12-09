<script setup>
import { computed, ref } from 'vue'
import { useRouter } from 'vue-router'
import http from '@/api/http'
import { CATEGORIES, formatDate } from '@/utils/format'

const router = useRouter()
const form = ref({ title: '', category: '생활', summary: '' })
const created = ref(null)
const error = ref('')
const busy = ref(false)
const copied = ref(false)
const inviteUrl = computed(() => (created.value ? `${location.origin}/invite/${created.value.inviteCode}` : ''))

async function submit() {
  error.value = ''
  busy.value = true
  try {
    created.value = await http.post('/cases', form.value)
  } catch (e) {
    error.value = e.message
  } finally {
    busy.value = false
  }
}
async function copy() {
  await navigator.clipboard.writeText(inviteUrl.value)
  copied.value = true
}
</script>

<template>
  <div class="narrow">
    <div class="page-head">
      <p class="eyebrow">S03 · 사건 접수</p>
      <h1>어떤 일로 다투셨나요?</h1>
      <p>제목과 한 줄 요약만 적으면 됩니다. 자세한 사정은 AI 변호사와 상담하며 정리합니다.</p>
    </div>

    <form v-if="!created" class="card stack" @submit.prevent="submit">
      <label class="field"><span>사건 제목</span><input v-model="form.title" class="input" maxlength="40" placeholder="예) 탕수육 소스, 묻지도 않고 부어 버린 동기" required /><small>{{ form.title.length }}/40</small></label>
      <div class="field">
        <span>분야</span>
        <div class="row"><button v-for="c in CATEGORIES" :key="c" type="button" :class="['chip', { active: form.category === c }]" @click="form.category = c">{{ c }}</button></div>
      </div>
      <label class="field"><span>한 줄 요약</span><textarea v-model="form.summary" class="textarea" maxlength="200" placeholder="누가, 무엇 때문에 다투었는지 한두 문장으로 적어 주세요." required /><small>실명 · 전화번호 · 이메일은 자동으로 가려집니다. {{ form.summary.length }}/200</small></label>
      <p v-if="error" class="error">{{ error }}</p>
      <button class="btn seal block" :disabled="busy">접수하기</button>
    </form>

    <div v-else class="card stack">
      <p class="badge green">접수 완료 · {{ created.caseNo }}</p>
      <h2>상대방에게 초대 링크를 보내 주세요</h2>
      <p class="muted">상대가 <b>{{ formatDate(created.responseDeadline, true) }}</b>까지 응답하지 않으면 AI 국선변호인이 피고 측 변론을 맡습니다.</p>
      <div class="row"><input class="input spacer" :value="inviteUrl" readonly @focus="$event.target.select()" /><button class="btn" @click="copy">{{ copied ? '복사됨' : '링크 복사' }}</button></div>
      <p class="muted small">초대 코드: <b>{{ created.inviteCode }}</b></p>
      <button class="btn primary block" @click="router.push(`/cases/${created.caseId}/consult`)">AI 변호사와 상담 시작하기</button>
    </div>
  </div>
</template>

<style scoped>
.page-head .eyebrow { color: var(--seal); font-weight: 700; font-size: 0.8rem; letter-spacing: 0.1em; }
</style>

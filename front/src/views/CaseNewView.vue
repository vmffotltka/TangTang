<script setup>
import { computed, onBeforeUnmount, ref } from 'vue'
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

let copyTimer = null
async function copy() {
  try {
    await navigator.clipboard.writeText(inviteUrl.value)
  } catch {
    document.querySelector('.invite input')?.select()
  }
  copied.value = true
  clearTimeout(copyTimer)
  copyTimer = setTimeout(() => (copied.value = false), 2200)
}
onBeforeUnmount(() => clearTimeout(copyTimer))
</script>

<template>
  <div class="narrow">
    <div class="page-head enter">
      <p class="eyebrow">사건 접수</p>
      <h1>{{ created ? '사건이 접수되었습니다' : '어떤 일로 다투셨나요?' }}</h1>
      <p>{{ created ? '이제 상대방을 부르고, AI 변호사에게 사정을 들려주세요.' : '제목과 한 줄 요약만 적으면 됩니다. 자세한 사정은 AI 변호사와 상담하며 정리합니다.' }}</p>
    </div>

    <Transition name="fade" mode="out-in">
      <form v-if="!created" key="form" class="card stack enter" style="--i: 1" @submit.prevent="submit">
        <label class="field"><span>사건 제목</span><input v-model="form.title" class="input" maxlength="40" placeholder="예) 탕수육 소스, 묻지도 않고 부어 버린 동기" required autofocus /><small>{{ form.title.length }}/40</small></label>
        <div class="field">
          <span>분야</span>
          <div class="row"><button v-for="c in CATEGORIES" :key="c" type="button" :class="['chip', { active: form.category === c }]" @click="form.category = c">{{ c }}</button></div>
        </div>
        <label class="field"><span>한 줄 요약</span><textarea v-model="form.summary" class="textarea" maxlength="200" placeholder="누가, 무엇 때문에 다투었는지 한두 문장으로 적어 주세요." required /><small>실명 · 전화번호 · 이메일은 자동으로 가려집니다. {{ form.summary.length }}/200</small></label>
        <p v-if="error" class="error">{{ error }}</p>
        <button class="btn seal block lg" :disabled="busy || !form.title.trim() || !form.summary.trim()">{{ busy ? '접수 중…' : '접수하기' }}</button>
      </form>

      <div v-else key="done" class="card filed">
        <span class="stamp round filed-stamp">접수</span>
        <p class="muted small">사건번호</p>
        <p class="case-no">{{ created.caseNo }}</p>
        <ol class="next">
          <li>
            <b>1. 상대방에게 초대 링크 보내기</b>
            <p class="muted small">상대가 <b>{{ formatDate(created.responseDeadline, true) }}</b>까지 응답하지 않으면 AI 국선변호인이 피고 측 변론을 맡습니다.</p>
            <div class="row invite"><input class="input spacer" :value="inviteUrl" readonly @focus="$event.target.select()" /><button :class="['btn', { copied }]" @click="copy">{{ copied ? '✓ 복사됨' : '링크 복사' }}</button></div>
            <p class="muted small">초대 코드 <b>{{ created.inviteCode }}</b></p>
          </li>
          <li>
            <b>2. AI 변호사에게 사정 들려주기</b>
            <button class="btn primary block lg" @click="router.push(`/cases/${created.caseId}/consult`)">상담 시작하기 <span class="arrow">→</span></button>
          </li>
        </ol>
      </div>
    </Transition>
  </div>
</template>

<style scoped>
.filed { position: relative; padding-top: 26px; }
.filed-stamp { position: absolute; top: -20px; right: 22px; background: rgba(255, 255, 255, 0.85); animation-delay: 0.25s; }
.case-no { font-family: var(--serif); font-weight: 900; font-size: 1.5rem; color: var(--brown); }
.next { list-style: none; padding: 0; margin: 14px 0 0; display: grid; gap: 18px; }
.next li { display: grid; gap: 8px; padding-top: 16px; border-top: 1px dashed var(--line); animation: rise var(--slow) var(--ease) both; }
.next li:nth-child(1) { animation-delay: 0.35s; }
.next li:nth-child(2) { animation-delay: 0.5s; }
.btn.copied { background: var(--green-soft); border-color: var(--green); color: var(--green); }
</style>

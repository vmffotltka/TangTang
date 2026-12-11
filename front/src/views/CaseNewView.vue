<script setup>
import { computed, onBeforeUnmount, onMounted, ref } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import { useCasesStore } from '@/stores/cases'
import { CATEGORIES, formatDate } from '@/utils/format'

// 사건 접수 (F1301) · 사건 정보 수정 (F1303) 겸용 - /cases/:id/edit 이면 수정 모드
const route = useRoute()
const router = useRouter()
const cases = useCasesStore()
const editId = computed(() => route.params.id || null)
const form = ref({ title: '', category: '생활', summary: '', relation: '' })
const created = ref(null)
const error = ref('')
const busy = ref(false)
const copied = ref(false)
const inviteUrl = computed(() => (created.value ? `${location.origin}/invite/${created.value.inviteCode}` : ''))

onMounted(async () => {
  if (!editId.value) return
  try {
    const { case: c } = cases.detailOf(editId.value) || (await cases.fetchCase(editId.value))
    form.value = { title: c.title, category: c.category, summary: c.summary, relation: c.relation || '' }
  } catch (e) {
    error.value = e.message
  }
})

async function submit() {
  error.value = ''
  busy.value = true
  try {
    if (editId.value) {
      await cases.update(editId.value, form.value)
      router.push({ path: `/cases/${editId.value}`, query: { updated: 1 } })
      return
    }
    created.value = await cases.file(form.value)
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
      <p class="eyebrow">{{ editId ? '사건 정보 수정' : '사건 접수' }}</p>
      <h1>{{ editId ? '사건 내용을 고칩니다' : created ? '사건이 접수되었습니다' : '어떤 일로 다투셨나요?' }}</h1>
      <p v-if="editId">진술서를 확정하기 전까지만 고칠 수 있습니다. 사건번호와 초대 링크는 그대로입니다.</p>
      <p v-else>{{ created ? '이제 상대방을 부르고, AI 변호사에게 사정을 들려주세요.' : '제목과 한 줄 요약만 적으면 됩니다. 자세한 사정은 AI 변호사와 상담하며 정리합니다.' }}</p>
    </div>

    <Transition name="fade" mode="out-in">
      <form v-if="!created" key="form" class="card stack enter" style="--i: 1" @submit.prevent="submit">
        <p class="muted small"><b class="req">*</b> 표시는 필수 항목입니다.</p>
        <label class="field"><span>사건 제목 <b class="req">*</b></span><input v-model="form.title" class="input" maxlength="40" placeholder="예) 탕수육 소스, 묻지도 않고 부어 버린 동기" required autofocus /><small>{{ form.title.length }}/40</small></label>
        <div class="field">
          <span>분야 <b class="req">*</b></span>
          <div class="row"><button v-for="c in CATEGORIES" :key="c" type="button" :class="['chip', { active: form.category === c }]" @click="form.category = c">{{ c }}</button></div>
        </div>
        <label class="field"><span>한 줄 요약 <b class="req">*</b></span><textarea v-model="form.summary" class="textarea" maxlength="200" placeholder="누가, 무엇 때문에 다투었는지 한두 문장으로 적어 주세요." required /><small>실명 · 전화번호 · 이메일은 자동으로 가려집니다. {{ form.summary.length }}/200</small></label>
        <label class="field"><span>상대와의 관계 <span class="opt">선택</span></span><input v-model="form.relation" class="input" maxlength="20" placeholder="예) 룸메이트, 직장 동기, 연인" /><small>적어 두면 AI 변호사와 판사가 관계를 고려합니다.</small></label>
        <p v-if="error" class="error">{{ error }}</p>
        <div class="row">
          <button v-if="editId" type="button" class="btn ghost" @click="router.back()">취소</button>
          <button class="btn seal block lg spacer" :disabled="busy || !form.title.trim() || !form.summary.trim()">{{ busy ? (editId ? '저장 중…' : '접수 중…') : editId ? '수정 내용 저장' : '접수하기' }}</button>
        </div>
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
.req { color: var(--seal); }
.opt { font-size: 0.75rem; font-weight: 500; color: var(--muted); border: 1px solid var(--line); border-radius: 999px; padding: 0 6px; margin-left: 4px; }
.btn.copied { background: var(--green-soft); border-color: var(--green); color: var(--green); }
</style>

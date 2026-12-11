<script setup>
import { computed, nextTick, onBeforeUnmount, onMounted, ref } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import http from '@/api/http'
import { postStream } from '@/api/sse'
import { SIDE } from '@/utils/format'
import LawList from '@/components/LawList.vue'

const route = useRoute()
const router = useRouter()
const id = route.params.id
const data = ref(null)
const messages = ref([])
const checklist = ref([])
const input = ref('')
const streaming = ref(false)
const drafting = ref(false)
const error = ref('')
const box = ref(null)
let controller = null
const laws = ref(null)
const lawsLoading = ref(false)

const filled = computed(() => checklist.value.filter((c) => c.content).length)
const allFilled = computed(() => checklist.value.length > 0 && filled.value === checklist.value.length)
const open = computed(() => data.value && ['FILED', 'CONSULTING'].includes(data.value.case.status) && !data.value.confirmed)

async function load() {
  try {
    data.value = await http.get(`/cases/${id}/consult`)
    messages.value = data.value.messages.map((m) => ({ role: m.role, content: m.content }))
    checklist.value = data.value.checklist
    if (!messages.value.length) {
      messages.value.push({ role: 'AI', content: `안녕하세요, ${SIDE[data.value.side]} 측을 맡은 AI 변호사입니다. 무슨 일이 있었는지 편하게 말씀해 주세요. 언제 · 누가 · 무엇을 했는지부터 들려주시면 좋습니다.` })
    }
    scroll()
  } catch (e) {
    error.value = e.message
  }
}

/** 관련 법령 (RAG 검색) - 사건 제목과 지금까지 확인한 사실로 찾습니다. 상담 답변과 별개로 바로 보여 주는 참고 자료입니다. */
async function findLaws() {
  if (!data.value) return
  const facts = checklist.value.filter((c) => c.content).map((c) => c.content)
  const q = [data.value.case.title, data.value.case.summary, ...facts].filter(Boolean).join(' ').slice(0, 400)
  lawsLoading.value = true
  try {
    laws.value = (await http.get('/legal/search', { params: { q, k: 3 } })).items
  } catch {
    laws.value = []
  } finally {
    lawsLoading.value = false
  }
}

function scroll() {
  nextTick(() => box.value && (box.value.scrollTop = box.value.scrollHeight))
}

async function send() {
  const text = input.value.trim()
  if (!text || streaming.value) return
  input.value = ''
  error.value = ''
  messages.value.push({ role: 'USER', content: text })
  const reply = { role: 'AI', content: '', typing: true }
  messages.value.push(reply)
  const live = messages.value[messages.value.length - 1]
  streaming.value = true
  controller = new AbortController()
  scroll()
  try {
    await postStream(`/cases/${id}/consult`, { message: text }, {
      signal: controller.signal,
      onEvent(event, payload) {
        if (event === 'token') {
          live.content += payload
          scroll()
        } else if (event === 'done') {
          try { checklist.value = JSON.parse(payload).checklist } catch { /* 무시 */ }
        }
      },
    })
  } catch (e) {
    if (e.name !== 'AbortError') {
      error.value = e.message
      if (!live.content) messages.value.pop()
    }
  } finally {
    live.typing = false
    streaming.value = false
  }
}

async function draft() {
  drafting.value = true
  error.value = ''
  try {
    await http.post(`/cases/${id}/statement`)
    router.push(`/cases/${id}/statement`)
  } catch (e) {
    error.value = e.message
  } finally {
    drafting.value = false
  }
}

onMounted(async () => {
  await load()
  findLaws()
})
onBeforeUnmount(() => controller?.abort())
</script>

<template>
  <div class="container">
    <p v-if="error && !data" class="error card">{{ error }}</p>
    <div v-if="data" class="layout">
      <section class="card chat enter">
        <header class="between chat-head">
          <div>
            <p class="muted small">{{ data.case.caseNo }} · {{ SIDE[data.side] }} 측 상담실</p>
            <h2>{{ data.case.title }}</h2>
          </div>
          <RouterLink :to="`/cases/${id}`" class="btn sm">법정 보기</RouterLink>
        </header>
        <div ref="box" class="messages" aria-live="polite">
          <div v-for="(m, i) in messages" :key="i" :class="['msg', m.role === 'USER' ? 'me' : 'ai']">
            <span class="who"><span v-if="m.role !== 'USER'" class="lawyer" aria-hidden="true">변</span>{{ m.role === 'USER' ? '나' : 'AI 변호사' }}</span>
            <p v-if="m.typing && !m.content" class="bubble typing" aria-label="답변을 쓰는 중"><i /><i /><i /></p>
            <p v-else class="bubble pre">{{ m.content }}<span v-if="m.typing" class="cursor">▍</span></p>
          </div>
        </div>
        <form v-if="open" class="composer" @submit.prevent="send">
          <textarea v-model="input" class="textarea" rows="2" maxlength="1000" placeholder="있었던 일을 적어 주세요. (Enter 전송, Shift+Enter 줄바꿈)" :disabled="streaming" @keydown.enter.exact.prevent="send" />
          <button class="btn primary" :disabled="streaming || !input.trim()">{{ streaming ? '답변 중…' : '보내기' }}</button>
        </form>
        <p v-else class="info-box">상담 단계가 끝났습니다. <RouterLink :to="`/cases/${id}/statement`" class="side-p">진술서 보기</RouterLink></p>
        <p v-if="error" class="error">{{ error }}</p>
      </section>

      <aside class="stack">
        <div class="card enter" style="--i: 1">
          <div class="between"><h3>사실 체크리스트</h3><span class="count">{{ filled }}/{{ checklist.length }}</span></div>
          <div class="meter" aria-hidden="true"><span :style="{ width: (checklist.length ? (filled / checklist.length) * 100 : 0) + '%' }" /></div>
          <p class="muted small">상담 중 AI 변호사가 확인한 사실을 슬롯에 저장합니다.</p>
          <ul class="slots">
            <li v-for="s in checklist" :key="s.slot" :class="{ done: s.content }">
              <span class="check" aria-hidden="true">{{ s.content ? '✓' : '' }}</span>
              <div><b>{{ s.label }}</b><span>{{ s.content || '아직 확인하지 않음' }}</span></div>
            </li>
          </ul>
        </div>
        <div class="card stack-sm enter" style="--i: 2">
          <div class="between"><h3>관련 법령</h3><button class="btn ghost small" :disabled="lawsLoading" @click="findLaws">{{ lawsLoading ? '찾는 중…' : '다시 찾기' }}</button></div>
          <p class="muted small">사건 내용과 확인한 사실로 국가법령정보센터 현행 조문을 찾았습니다. 참고용이며, AI 변호사 · 판사도 같은 자료만 근거로 인용합니다.</p>
          <LawList v-if="laws?.length" :laws="laws" compact />
          <p v-else-if="laws" class="muted small">직접 관련된 조문을 찾지 못했습니다.</p>
        </div>
        <div :class="['card stack-sm enter', { ready: allFilled && open }]" style="--i: 3">
          <h3>진술서 작성</h3>
          <p class="muted small">상담 내용을 바탕으로 AI 변호사가 진술서 초안을 씁니다. 초안은 직접 고칠 수 있습니다.</p>
          <button class="btn seal block" :disabled="drafting || streaming || !open" @click="draft">{{ drafting ? '작성 중…' : '진술서 초안 만들기' }}</button>
        </div>
      </aside>
    </div>
  </div>
</template>

<style scoped>
.layout { display: grid; grid-template-columns: 1fr 320px; gap: 20px; align-items: start; }
.chat { display: flex; flex-direction: column; gap: 14px; min-height: 70vh; }
.chat-head { border-bottom: 1px solid var(--line); padding-bottom: 12px; }
.messages { flex: 1; overflow-y: auto; max-height: 60vh; display: flex; flex-direction: column; gap: 12px; padding: 4px; }
.msg { display: flex; flex-direction: column; max-width: 82%; animation: msg-in 0.42s var(--ease) both; }
.msg.me { animation-name: msg-in-me; }
@keyframes msg-in { from { opacity: 0; transform: translate(-10px, 10px) scale(0.98); } }
@keyframes msg-in-me { from { opacity: 0; transform: translate(10px, 10px) scale(0.98); } }
.lawyer { display: inline-grid; place-items: center; width: 18px; height: 18px; border-radius: 50%; background: var(--brown); color: #fff; font-size: 0.65rem; font-weight: 800; margin-right: 5px; vertical-align: -3px; }
.typing { display: flex; gap: 5px; align-items: center; height: 42px; }
.typing i { width: 7px; height: 7px; border-radius: 50%; background: var(--muted); animation: dot 1.1s ease-in-out infinite; }
.typing i:nth-child(2) { animation-delay: 0.15s; }
.typing i:nth-child(3) { animation-delay: 0.3s; }
@keyframes dot { 0%, 60%, 100% { transform: translateY(0); opacity: 0.45; } 30% { transform: translateY(-5px); opacity: 1; } }
.count { font-weight: 800; color: var(--green); font-variant-numeric: tabular-nums; }
.meter { height: 6px; border-radius: 6px; background: var(--paper-2); overflow: hidden; margin: 10px 0 8px; }
.meter span { display: block; height: 100%; border-radius: 6px; background: var(--green); transition: width 0.8s var(--ease); }
.ready { border-color: var(--seal); animation: rise var(--slow) var(--ease) both, ready-glow 1.8s ease-out 0.6s infinite; }
@keyframes ready-glow { 0% { box-shadow: 0 0 0 0 rgba(168, 50, 45, 0.3); } 100% { box-shadow: 0 0 0 12px rgba(168, 50, 45, 0); } }
.msg.me { align-self: flex-end; align-items: flex-end; }
.who { font-size: 0.75rem; color: var(--muted); margin-bottom: 3px; }
.bubble { padding: 10px 14px; border-radius: 14px; background: var(--paper-2); }
.me .bubble { background: var(--brown); color: #fff; border-bottom-right-radius: 4px; }
.ai .bubble { border-bottom-left-radius: 4px; }
.cursor { animation: blink 1s steps(1) infinite; }
@keyframes blink { 50% { opacity: 0; } }
.composer { display: flex; gap: 8px; align-items: flex-end; }
.composer .textarea { min-height: 56px; }
.slots { list-style: none; padding: 0; margin: 12px 0 0; }
.slots li { display: flex; gap: 10px; align-items: flex-start; padding: 8px 4px; font-size: 0.9rem; border-bottom: 1px dashed var(--line); }
.slots li:last-child { border-bottom: 0; }
.slots li > div { display: flex; flex-direction: column; }
.slots li div span { color: var(--muted); }
.check { flex: none; width: 20px; height: 20px; margin-top: 2px; border-radius: 50%; border: 2px solid var(--line); display: grid; place-items: center; font-size: 0.7rem; font-weight: 900; color: #fff; transition: background var(--mid) ease, border-color var(--mid) ease; }
.slots li.done .check { background: var(--green); border-color: var(--green); animation: pop 0.45s var(--ease-back); }
.slots li.done div span { color: var(--ink); }
@media (max-width: 880px) { .layout { grid-template-columns: 1fr; } .msg { max-width: 92%; } }
</style>

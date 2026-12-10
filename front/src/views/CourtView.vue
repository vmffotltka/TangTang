<script setup>
import { computed, onBeforeUnmount, onMounted, ref } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import http from '@/api/http'
import { useAuthStore } from '@/stores/auth'
import StatusBadge from '@/components/StatusBadge.vue'
import CommentSection from '@/components/CommentSection.vue'
import { ROUND, SIDE, formatDate, remaining, rulingLabel } from '@/utils/format'

const route = useRoute()
const router = useRouter()
const auth = useAuthStore()
const id = route.params.id
const d = ref(null)
const votes = ref([])
const error = ref('')
const notice = ref('')
const vote = ref({ choice: '', opinion: '' })
const instruction = ref('')
const busy = ref(false)
let timer = null

const c = computed(() => d.value?.case)
const rounds = computed(() => {
  const map = {}
  for (const a of d.value?.arguments || []) (map[a.round] ||= {})[a.side] = a
  return [1, 2, 3].map((r) => ({ round: r, name: ROUND[r], P: map[r]?.P, D: map[r]?.D }))
})
const statementOf = (side) => d.value?.statements?.find((s) => s.side === side)
const isParty = computed(() => !!d.value?.mySide)
const instructionUsed = computed(() => d.value?.arguments?.some((a) => a.side === d.value.mySide && a.instruction))

async function load() {
  try {
    d.value = await http.get(`/cases/${id}`)
    votes.value = await http.get(`/cases/${id}/votes`)
    if (c.value.status === 'SENTENCED' && route.query.stay !== '1') router.replace(`/cases/${id}/verdict`)
  } catch (e) {
    error.value = e.message
  }
}

// 변론 · 판결 진행 중에는 10초마다 새 라운드를 확인합니다.
function poll() {
  clearInterval(timer)
  timer = setInterval(() => {
    if (['ARGUING', 'JUDGING', 'CONSULTING', 'FILED'].includes(c.value?.status)) load()
  }, 10000)
}

async function act(fn, ok) {
  busy.value = true
  error.value = ''
  try {
    await fn()
    notice.value = ok
    await load()
  } catch (e) {
    error.value = e.message
  } finally {
    busy.value = false
  }
}

const submitVote = () => act(() => http.post(`/cases/${id}/votes`, vote.value), '투표했습니다. 선고 전까지 다른 배심원의 선택은 보이지 않습니다.')
const nextRound = () => act(() => http.post(`/cases/${id}/arguments/next`), 'AI 변호사가 다음 라운드 변론을 쓰고 있습니다. 잠시 뒤 새로고침됩니다.')
const instruct = () => act(() => http.post(`/cases/${id}/arguments/instruction`, { instruction: instruction.value }).then(() => (instruction.value = '')), '보충 지시를 전달했습니다. 다음 라운드에 반영됩니다.')

async function likeCase(up) {
  if (!auth.loggedIn) return router.push({ name: 'login', query: { redirect: route.fullPath } })
  const next = d.value.myReaction === up ? null : up
  const res = await http.post(`/cases/${id}/like`, { up: next })
  d.value.myReaction = next
  c.value.upCount = res.up
  c.value.downCount = res.down
}
async function likeVote(v, up) {
  if (!auth.loggedIn) return router.push({ name: 'login', query: { redirect: route.fullPath } })
  const res = await http.post(`/votes/${v.voteId}/like`, { up })
  v.likeCount = res.up
  v.dislikeCount = res.down
}
async function reportCase() {
  const reason = prompt('신고 사유를 적어 주세요.')
  if (!reason) return
  try {
    await http.post('/reports', { targetType: 'CASE', targetId: Number(id), reason })
    alert('신고가 접수되었습니다.')
  } catch (e) {
    alert(e.message)
  }
}

onMounted(async () => {
  await load()
  poll()
})
onBeforeUnmount(() => clearInterval(timer))
</script>

<template>
  <div class="container">
    <p v-if="error && !d" class="error card">{{ error }}</p>
    <template v-if="c">
      <header class="court-head card">
        <div class="row">
          <StatusBadge :status="c.status" />
          <span class="badge outline">{{ c.category }}</span>
          <span v-if="c.type === 'PUBLIC'" class="badge amber">오늘의 사건 · 뉴스 기반</span>
          <span class="spacer" />
          <span class="muted small">{{ c.caseNo }} · 접수 {{ formatDate(c.createdAt) }}</span>
        </div>
        <h1>{{ c.title }}</h1>
        <p class="pre summary">{{ c.summary }}</p>
        <div class="parties">
          <div class="party bg-p"><span class="small">원고</span><b>{{ c.type === 'PUBLIC' ? '입장 A' : c.plaintiffNickname || '원고' }}</b></div>
          <span class="vs">VS</span>
          <div class="party bg-d"><span class="small">피고</span><b>{{ c.type === 'PUBLIC' ? '입장 B' : c.defendantNickname || (statementOf('D')?.publicDefender ? 'AI 국선변호인' : '응답 대기') }}</b></div>
        </div>
        <div class="row">
          <button :class="['btn sm', { primary: d.myReaction === true }]" @click="likeCase(true)">흥미로워요 {{ c.upCount }}</button>
          <button :class="['btn sm', { primary: d.myReaction === false }]" @click="likeCase(false)">별로예요 {{ c.downCount }}</button>
          <span class="spacer" />
          <RouterLink v-if="d.verdicts?.length" :to="`/cases/${id}/verdict`" class="btn seal sm">판결문 보기</RouterLink>
          <RouterLink v-if="isParty && ['FILED', 'CONSULTING'].includes(c.status)" :to="`/cases/${id}/consult`" class="btn primary sm">내 상담실</RouterLink>
          <button v-if="auth.loggedIn && !isParty" class="btn ghost sm" @click="reportCase">신고</button>
        </div>
      </header>

      <p v-if="notice" class="info-box" style="margin-top: 12px">{{ notice }}</p>
      <p v-if="error" class="error" style="margin-top: 12px">{{ error }}</p>

      <div class="layout">
        <div class="stack">
          <!-- 진술서 -->
          <section class="card">
            <h2>진술서</h2>
            <div class="two">
              <div v-for="side in ['P', 'D']" :key="side" :class="['stmt', side === 'P' ? 'bg-p' : 'bg-d']">
                <p class="row"><b :class="side === 'P' ? 'side-p' : 'side-d'">{{ SIDE[side] }}</b><span v-if="statementOf(side)?.publicDefender" class="badge amber">AI 국선변호인</span></p>
                <ul v-if="statementOf(side)?.confirmed">
                  <li v-for="(line, i) in statementOf(side).lines" :key="i">{{ line }}</li>
                </ul>
                <p v-else class="muted small">아직 확정되지 않았습니다.</p>
              </div>
            </div>
          </section>

          <!-- 변론 -->
          <section class="card">
            <div class="between"><h2>변론</h2><span class="muted small">{{ c.currentRound }}/3 라운드</span></div>
            <div class="progress"><span v-for="r in 3" :key="r" :class="{ on: r <= c.currentRound }" /></div>
            <div v-for="r in rounds" :key="r.round" class="round">
              <h3>{{ r.round }}라운드 · {{ r.name }}</h3>
              <div v-if="r.P || r.D" class="two">
                <article v-for="side in ['P', 'D']" :key="side" :class="['arg', side === 'P' ? 'bg-p' : 'bg-d']">
                  <p class="row small"><b :class="side === 'P' ? 'side-p' : 'side-d'">{{ SIDE[side] }} 측 AI 변호사</b><span v-if="r[side]?.instruction" class="badge outline">보충 지시 반영</span></p>
                  <template v-if="r[side]">
                    <ul class="summary-lines"><li v-for="(s, i) in (r[side].summary || '').split('\n').filter(Boolean)" :key="i">{{ s }}</li></ul>
                    <details><summary class="small muted">변론 전문</summary><p class="pre small">{{ r[side].content }}</p></details>
                  </template>
                  <p v-else class="muted small">작성 중…</p>
                </article>
              </div>
              <p v-else class="muted small">{{ c.status === 'ARGUING' && r.round === c.currentRound + 1 ? 'AI 변호사가 준비 중입니다. 10분마다 자동으로 진행됩니다.' : '아직 진행되지 않았습니다.' }}</p>
            </div>
            <div v-if="isParty && c.status === 'ARGUING'" class="party-actions stack-sm">
              <div class="row">
                <input v-model="instruction" class="input spacer" maxlength="200" :disabled="instructionUsed" :placeholder="instructionUsed ? '보충 지시를 이미 사용했습니다.' : '보충 지시 (사건당 1회) 예) 상대가 사과했다는 점을 강조해 주세요'" />
                <button class="btn" :disabled="busy || instructionUsed || !instruction.trim()" @click="instruct">지시하기</button>
              </div>
              <button class="btn primary" :disabled="busy" @click="nextRound">다음 라운드 바로 진행</button>
            </div>
          </section>
        </div>

        <aside class="stack">
          <!-- 투표 -->
          <section class="card">
            <h2>배심원 투표</h2>
            <p v-if="c.status === 'DELIBERATING'" class="muted small">마감 {{ formatDate(c.voteDeadline, true) }} · {{ remaining(c.voteDeadline) }}</p>
            <p v-else-if="c.status === 'SENTENCED'" class="muted small">투표가 끝났습니다.</p>
            <p v-else class="muted small">변론이 끝나면 투표가 열립니다.</p>

            <div v-if="d.myVote" class="info-box">내 선택: <b>{{ rulingLabel(d.myVote.choice) }}</b> · “{{ d.myVote.opinion }}”</div>
            <form v-else-if="d.canVote" class="stack-sm" @submit.prevent="submitVote">
              <div class="choices">
                <label v-for="(label, key) in { P: '원고 승', D: '피고 승', SETTLE: '화해 권고' }" :key="key" :class="['choice', key, { on: vote.choice === key }]">
                  <input v-model="vote.choice" type="radio" :value="key" />{{ label }}
                </label>
              </div>
              <input v-model="vote.opinion" class="input" maxlength="100" placeholder="한 줄 의견 (필수)" required />
              <button class="btn seal block" :disabled="busy || !vote.choice || !vote.opinion.trim()">투표하기</button>
            </form>
            <p v-else-if="c.status === 'DELIBERATING' && !auth.loggedIn" class="small"><RouterLink :to="{ name: 'login', query: { redirect: route.fullPath } }" class="side-p">로그인</RouterLink>하면 배심원으로 투표할 수 있습니다.</p>
            <p v-else-if="isParty" class="muted small">당사자는 투표할 수 없습니다.</p>
          </section>

          <!-- 한 줄 의견 -->
          <section class="card">
            <h3>배심원 한 줄 의견 <span class="muted small">{{ votes.length }}</span></h3>
            <p class="muted small">추천을 많이 받은 의견이 위로 올라옵니다 (Wilson score). 선택은 선고 뒤 공개됩니다.</p>
            <ul class="opinions">
              <li v-for="v in votes" :key="v.voteId">
                <p>“{{ v.opinion }}”</p>
                <div class="row small muted">
                  <span>{{ v.nickname }}</span>
                  <span v-if="v.choice" :class="['badge', v.choice === 'P' ? 'blue' : v.choice === 'D' ? 'red' : 'gray']">{{ rulingLabel(v.choice) }}</span>
                  <span class="spacer" />
                  <button class="btn ghost sm" @click="likeVote(v, true)">👍 {{ v.likeCount }}</button>
                  <button class="btn ghost sm" @click="likeVote(v, false)">👎 {{ v.dislikeCount }}</button>
                </div>
              </li>
              <li v-if="!votes.length" class="muted small">아직 의견이 없습니다.</li>
            </ul>
          </section>
        </aside>
      </div>

      <section class="card section"><CommentSection target-type="CASE" :target-id="id" title="방청석" /></section>
    </template>
    <div v-else-if="!error" class="skeleton" style="min-height: 300px" />
  </div>
</template>

<style scoped>
.court-head { display: flex; flex-direction: column; gap: 12px; border-top: 6px double var(--brown); }
.summary { color: var(--ink-2); }
.parties { display: grid; grid-template-columns: 1fr auto 1fr; gap: 12px; align-items: center; }
.party { border-radius: 10px; padding: 10px 14px; display: flex; flex-direction: column; }
.vs { font-family: var(--serif); font-weight: 800; color: var(--muted); }
.layout { display: grid; grid-template-columns: 1fr 360px; gap: 20px; margin-top: 20px; align-items: start; }
.two { display: grid; grid-template-columns: 1fr 1fr; gap: 12px; margin-top: 12px; }
.stmt, .arg { border-radius: 10px; padding: 12px 14px; }
.stmt ul { margin: 8px 0 0; padding-left: 18px; font-size: 0.92rem; }
.progress { display: grid; grid-template-columns: repeat(3, 1fr); gap: 4px; margin: 10px 0 4px; }
.progress span { height: 6px; border-radius: 3px; background: var(--paper-2); }
.progress span.on { background: var(--brown); }
.round { padding-top: 14px; margin-top: 14px; border-top: 1px dashed var(--line); }
.summary-lines { margin: 6px 0; padding-left: 18px; font-size: 0.93rem; }
details p { margin-top: 6px; }
.party-actions { margin-top: 16px; padding-top: 14px; border-top: 1px solid var(--line); }
.choices { display: grid; grid-template-columns: repeat(3, 1fr); gap: 6px; }
.choice { border: 2px solid var(--line); border-radius: 10px; padding: 10px 4px; text-align: center; cursor: pointer; font-weight: 700; font-size: 0.9rem; }
.choice input { position: absolute; opacity: 0; pointer-events: none; }
.choice.P.on { border-color: var(--p); background: var(--p-soft); color: var(--p); }
.choice.D.on { border-color: var(--d); background: var(--d-soft); color: var(--d); }
.choice.SETTLE.on { border-color: var(--s); background: var(--s-soft); }
.opinions { list-style: none; margin: 10px 0 0; padding: 0; max-height: 520px; overflow-y: auto; }
.opinions li { padding: 10px 0; border-bottom: 1px solid var(--line); }
@media (max-width: 900px) { .layout { grid-template-columns: 1fr; } }
@media (max-width: 560px) { .two { grid-template-columns: 1fr; } .parties { grid-template-columns: 1fr; } .vs { text-align: center; } }
</style>

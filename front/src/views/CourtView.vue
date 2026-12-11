<script setup>
import { computed, onBeforeUnmount, onMounted, ref } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import http from '@/api/http'
import { useAuthStore } from '@/stores/auth'
import { useCasesStore } from '@/stores/cases'
import StatusBadge from '@/components/StatusBadge.vue'
import TrialStepper from '@/components/TrialStepper.vue'
import CommentSection from '@/components/CommentSection.vue'
import InviteLink from '@/components/InviteLink.vue'
import { ROUND, SIDE, formatDate, remaining, rulingLabel } from '@/utils/format'

const route = useRoute()
const router = useRouter()
const auth = useAuthStore()
const id = route.params.id
const cases = useCasesStore()
// 사건 상세는 스토어에 두어 목록 · 수정 화면과 같은 데이터를 씁니다 (수정 후 즉시 반영).
const d = computed(() => cases.detailOf(id))
const votes = ref([])
const error = ref('')
const notice = ref('')
const vote = ref({ choice: '', opinion: '' })
const instruction = ref('')
const busy = ref(false)
const justVoted = ref(false)
let timer = null

const c = computed(() => d.value?.case)
const rounds = computed(() => {
  const map = {}
  for (const a of d.value?.arguments || []) (map[a.round] ||= {})[a.side] = a
  return [1, 2, 3].map((r) => ({ round: r, name: ROUND[r], P: map[r]?.P, D: map[r]?.D }))
})
const statementOf = (side) => d.value?.statements?.find((s) => s.side === side)
const isParty = computed(() => !!d.value?.mySide)
const voteClosed = computed(() => c.value?.status === 'DELIBERATING' && c.value.voteDeadline && new Date(c.value.voteDeadline) <= new Date())
const instructionUsed = computed(() => d.value?.arguments?.some((a) => a.side === d.value.mySide && a.instruction))

async function load() {
  try {
    await cases.fetchCase(id)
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

const submitVote = () => act(() => http.post(`/cases/${id}/votes`, vote.value).then(() => (justVoted.value = true)), '투표했습니다. 선고 전까지 다른 배심원의 선택은 보이지 않습니다.')
const CHOICES = [
  { key: 'P', label: '원고 승', mark: '◀', hint: '원고 말이 맞다' },
  { key: 'SETTLE', label: '화해 권고', mark: '◆', hint: '둘 다 일리 있다' },
  { key: 'D', label: '피고 승', mark: '▶', hint: '피고 말이 맞다' },
]
const nextRound = () => act(() => http.post(`/cases/${id}/arguments/next`), 'AI 변호사가 다음 라운드 변론을 쓰고 있습니다. 잠시 뒤 새로고침됩니다.')
const instruct = () => act(() => http.post(`/cases/${id}/arguments/instruction`, { instruction: instruction.value }).then(() => (instruction.value = '')), '보충 지시를 전달했습니다. 다음 라운드에 반영됩니다.')

async function likeCase(up) {
  if (!auth.loggedIn) return router.push({ name: 'login', query: { redirect: route.fullPath } })
  const next = d.value.myReaction === up ? null : up
  try {
    const res = await http.post(`/cases/${id}/like`, { up: next })
    d.value.myReaction = next
    c.value.upCount = res.up
    c.value.downCount = res.down
  } catch (e) {
    error.value = e.message
  }
}
async function likeVote(v, up) {
  if (!auth.loggedIn) return router.push({ name: 'login', query: { redirect: route.fullPath } })
  try {
    const res = await http.post(`/votes/${v.voteId}/like`, { up })
    v.likeCount = res.up
    v.dislikeCount = res.down
  } catch (e) {
    error.value = e.message
  }
}
const isMine = (v) => auth.member && v.memberId === auth.member.memberId

// 사건 수정 (F1303) · 취하 (F1304) - 원고(또는 관리자), 변론 시작 전, 진술서 확정 전
const beforeArgument = computed(() => ['FILED', 'CONSULTING'].includes(c.value?.status))
const canManage = computed(() => beforeArgument.value && (d.value?.mySide === 'P' || auth.isAdmin))
const canEdit = computed(() => canManage.value && !d.value?.statements?.some((s) => s.confirmed))
// 피고가 아직 응하지 않았으면 원고는 언제든 초대 링크를 다시 볼 수 있습니다 (접수 화면을 그냥 닫은 경우).
const showInvite = computed(() => d.value?.mySide === 'P' && beforeArgument.value && !c.value?.defendantId && !!c.value?.inviteCode)
async function withdrawCase() {
  if (!confirm(`「${c.value.title}」 사건을 취하할까요?
상담 기록과 진술서가 모두 지워지고, 초대 링크도 더 이상 열리지 않습니다. 되돌릴 수 없습니다.`)) return
  try {
    await cases.withdraw(id)
    alert('사건을 취하했습니다.')
    router.replace('/cases')
  } catch (e) {
    error.value = e.message
  }
}
if (route.query.updated) notice.value = '사건 정보를 수정했습니다.'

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
      <header class="court-head card enter">
        <div class="row">
          <StatusBadge :status="c.status" />
          <span class="badge outline">{{ c.category }}</span>
          <span v-if="c.type === 'PUBLIC'" class="badge amber">오늘의 사건 · 뉴스 기반</span>
          <span class="spacer" />
          <span class="muted small">{{ c.caseNo }} · 접수 {{ formatDate(c.createdAt) }}</span>
        </div>
        <TrialStepper :status="c.status" class="stepper" />
        <h1>{{ c.title }}</h1>
        <p class="pre summary">{{ c.summary }}</p>
        <p v-if="c.relation" class="muted small">당사자 관계 · {{ c.relation }}</p>
        <div class="parties">
          <div class="party bg-p"><span class="small">원고</span><b>{{ c.type === 'PUBLIC' ? '입장 A' : c.plaintiffNickname || '원고' }}</b></div>
          <span class="vs" aria-label="대">VS</span>
          <div class="party bg-d"><span class="small">피고</span><b>{{ c.type === 'PUBLIC' ? '입장 B' : c.defendantNickname || (statementOf('D')?.publicDefender ? 'AI 국선변호인' : '응답 대기') }}</b></div>
        </div>
        <div class="row">
          <button :class="['btn sm', { primary: d.myReaction === true }]" @click="likeCase(true)">흥미로워요 {{ c.upCount }}</button>
          <button :class="['btn sm', { primary: d.myReaction === false }]" @click="likeCase(false)">별로예요 {{ c.downCount }}</button>
          <span class="spacer" />
          <RouterLink v-if="d.verdicts?.length" :to="`/cases/${id}/verdict`" class="btn seal sm">판결문 보기</RouterLink>
          <RouterLink v-if="isParty && ['FILED', 'CONSULTING'].includes(c.status)" :to="`/cases/${id}/consult`" class="btn primary sm">내 상담실</RouterLink>
          <RouterLink v-if="canEdit" :to="`/cases/${id}/edit`" class="btn sm">수정</RouterLink>
          <button v-if="canManage" class="btn ghost sm" @click="withdrawCase">사건 취하</button>
          <button v-if="auth.loggedIn && !isParty" class="btn ghost sm" @click="reportCase">신고</button>
        </div>
      </header>

      <section v-if="showInvite" class="card invite-card" style="margin-top: 12px">
        <h2>상대방 초대</h2>
        <p class="muted small">상대가 이 링크로 들어와 응해야 피고로 참여합니다. <b>{{ formatDate(c.responseDeadline, true) }}</b>({{ remaining(c.responseDeadline) }})까지 응하지 않으면 AI 국선변호인이 피고 측을 맡습니다.</p>
        <InviteLink :code="c.inviteCode" />
      </section>

      <p v-if="notice" class="info-box" style="margin-top: 12px">{{ notice }}</p>
      <p v-if="error" class="error" style="margin-top: 12px">{{ error }}</p>

      <div class="layout">
        <div class="stack">
          <!-- 진술서 -->
          <section class="card" v-reveal>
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
          <section class="card" v-reveal="1">
            <div class="between"><h2>변론</h2><span class="muted small">{{ c.currentRound }}/3 라운드</span></div>
            <div class="progress"><span v-for="r in 3" :key="r" :class="{ on: r <= c.currentRound }" /></div>
            <div v-for="r in rounds" :key="r.round" v-reveal :class="['round', { future: !(r.P || r.D) }]">
              <h3><span class="round-no">{{ r.round }}</span>{{ r.name }}</h3>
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
          <section :class="['card vote-card enter', { open: d.canVote && !d.myVote }]" style="--i: 1">
            <h2>배심원 투표</h2>
            <p v-if="c.status === 'DELIBERATING'" class="muted small">마감 {{ formatDate(c.voteDeadline, true) }} · {{ remaining(c.voteDeadline) }}</p>
            <p v-else-if="c.status === 'SENTENCED'" class="muted small">투표가 끝났습니다.</p>
            <p v-else class="muted small">변론이 끝나면 투표가 열립니다.</p>

            <Transition name="fade" mode="out-in">
              <div v-if="d.myVote" key="voted" class="voted">
                <span :class="['stamp', { still: !justVoted }]">투표 완료</span>
                <p class="small muted">내 선택</p>
                <p class="voted-choice">{{ rulingLabel(d.myVote.choice) }}</p>
                <p class="voted-opinion">“{{ d.myVote.opinion }}”</p>
              </div>
              <form v-else-if="d.canVote" key="form" class="stack-sm" @submit.prevent="submitVote">
                <div class="choices" role="radiogroup" aria-label="판단">
                  <label v-for="o in CHOICES" :key="o.key" :class="['choice', o.key, { on: vote.choice === o.key }]">
                    <input v-model="vote.choice" type="radio" :value="o.key" />
                    <span class="mark" aria-hidden="true">{{ o.mark }}</span>
                    <b>{{ o.label }}</b>
                    <span class="hint">{{ o.hint }}</span>
                  </label>
                </div>
                <input v-model="vote.opinion" class="input" maxlength="100" placeholder="한 줄 의견 (필수) 예) 미리 말 안 한 쪽 책임이 크다" required />
                <button class="btn seal block lg" :disabled="busy || !vote.choice || !vote.opinion.trim()">{{ busy ? '제출 중…' : vote.choice ? `'${rulingLabel(vote.choice)}'로 투표하기` : '판단을 골라 주세요' }}</button>
                <p class="muted small center">선고 전까지 다른 배심원의 선택은 보이지 않습니다.</p>
              </form>
              <p v-else-if="voteClosed" key="closed" class="closed">투표가 마감되었습니다.<br /><span class="muted small">매시 정각에 AI 판사의 판결과 함께 선고됩니다.</span></p>
              <p v-else-if="c.status === 'DELIBERATING' && !auth.loggedIn" key="login" class="small login-hint"><RouterLink :to="{ name: 'login', query: { redirect: route.fullPath } }" class="btn primary block">로그인하고 배심원으로 투표하기</RouterLink></p>
              <p v-else-if="isParty" key="party" class="muted small">당사자는 투표할 수 없습니다.</p>
            </Transition>
          </section>

          <!-- 한 줄 의견 -->
          <section class="card enter" style="--i: 2">
            <h3>배심원 한 줄 의견 <span class="muted small">{{ votes.length }}</span></h3>
            <p class="muted small">추천을 많이 받은 의견이 위로 올라옵니다 (Wilson score). 선택은 선고 뒤 공개됩니다.</p>
            <ul class="opinions">
              <li v-for="(v, i) in votes" :key="v.voteId" class="op" :style="{ '--i': Math.min(i, 10) }">
                <p>“{{ v.opinion }}”</p>
                <div class="row small muted">
                  <span>{{ v.nickname }}</span>
                  <span v-if="v.choice" :class="['badge', v.choice === 'P' ? 'blue' : v.choice === 'D' ? 'red' : 'gray']">{{ rulingLabel(v.choice) }}</span>
                  <span class="spacer" />
                  <span v-if="isMine(v)" class="badge outline">내 의견</span>
                  <button class="btn ghost sm" :disabled="isMine(v)" @click="likeVote(v, true)">👍 {{ v.likeCount }}</button>
                  <button class="btn ghost sm" :disabled="isMine(v)" @click="likeVote(v, false)">👎 {{ v.dislikeCount }}</button>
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
.court-head { display: flex; flex-direction: column; gap: 14px; border-top: 6px double var(--brown); }
.court-head h1 { font-size: 1.9rem; margin-top: 4px; }
.stepper { margin: 6px 0 2px; }
.summary { color: var(--ink-2); }
.parties { display: grid; grid-template-columns: 1fr auto 1fr; gap: 12px; align-items: center; }
.party { border-radius: 10px; padding: 10px 14px; display: flex; flex-direction: column; }
.party { transition: transform var(--mid) var(--ease); }
.party b { font-size: 1.05rem; }
.vs { width: 46px; height: 46px; border-radius: 50%; display: grid; place-items: center; font-family: var(--serif); font-weight: 900; font-size: 0.9rem; color: #fff; background: var(--ink); animation: pop 0.6s var(--ease-back) 0.35s both; }
.layout { display: grid; grid-template-columns: 1fr 360px; gap: 20px; margin-top: 20px; align-items: start; }
.two { display: grid; grid-template-columns: 1fr 1fr; gap: 12px; margin-top: 12px; }
.stmt, .arg { border-radius: 10px; padding: 12px 14px; }
.stmt ul { margin: 8px 0 0; padding-left: 18px; font-size: 0.92rem; }
.progress { display: grid; grid-template-columns: repeat(3, 1fr); gap: 4px; margin: 10px 0 4px; }
.progress span { height: 6px; border-radius: 3px; background: var(--paper-2); }
.progress span.on { background: var(--brown); }
.round { padding-top: 16px; margin-top: 16px; border-top: 1px dashed var(--line); }
.round h3 { display: flex; align-items: center; gap: 8px; }
.round-no { width: 24px; height: 24px; border-radius: 50%; display: grid; place-items: center; background: var(--brown); color: #fff; font-size: 0.8rem; }
.round.future h3 { color: var(--muted); }
.round.future .round-no { background: var(--paper-3); }
.arg { transition: transform var(--mid) var(--ease), box-shadow var(--mid) var(--ease); }
.arg:hover { transform: translateY(-2px); box-shadow: var(--shadow); }
.summary-lines { margin: 6px 0; padding-left: 18px; font-size: 0.93rem; }
details p { margin-top: 6px; }
.party-actions { margin-top: 16px; padding-top: 14px; border-top: 1px solid var(--line); }
.vote-card { position: relative; }
.vote-card.open { border-color: var(--seal-soft); box-shadow: 0 0 0 3px var(--seal-soft), var(--shadow); }
.vote-card h2 { margin-bottom: 2px; }
.choices { display: grid; grid-template-columns: repeat(3, 1fr); gap: 8px; margin-top: 12px; }
.choice { position: relative; display: flex; flex-direction: column; align-items: center; gap: 2px; border: 2px solid var(--line); border-radius: 12px; padding: 12px 4px 10px; text-align: center; cursor: pointer; background: #fff;
  transition: border-color var(--fast) ease, background var(--fast) ease, transform var(--mid) var(--ease-back), box-shadow var(--fast) ease; }
.choice:hover { border-color: var(--ink-2); transform: translateY(-2px); }
.choice:focus-within { box-shadow: 0 0 0 3px rgba(58, 110, 165, 0.25); }
.choice input { position: absolute; opacity: 0; pointer-events: none; }
.choice .mark { font-size: 1rem; color: var(--muted); transition: transform var(--mid) var(--ease-back), color var(--fast) ease; }
.choice b { font-size: 0.95rem; }
.choice .hint { font-size: 0.72rem; color: var(--muted); }
.choice.on { transform: translateY(-2px) scale(1.03); }
.choice.on .mark { transform: scale(1.35); }
.choice.P.on { border-color: var(--p); background: var(--p-soft); color: var(--p); }
.choice.D.on { border-color: var(--d); background: var(--d-soft); color: var(--d); }
.choice.SETTLE.on { border-color: var(--ink-2); background: var(--s-soft); }
.choice.on .mark, .choice.on .hint { color: inherit; }
.voted { position: relative; text-align: center; padding: 18px 8px 8px; margin-top: 10px; border-radius: 12px; background: var(--paper); border: 1px dashed var(--line); }
.voted .stamp { position: absolute; top: -10px; right: 10px; font-size: 0.85rem; padding: 4px 10px; }
.voted .stamp.still { animation: none; }
.voted-choice { font-family: var(--serif); font-size: 1.5rem; font-weight: 900; margin: 2px 0 6px; }
.voted-opinion { color: var(--ink-2); }
.op { animation: rise var(--slow) var(--ease) both; animation-delay: calc(var(--i) * 60ms + 200ms); }
.opinions { list-style: none; margin: 10px 0 0; padding: 0; max-height: 520px; overflow-y: auto; }
.opinions li { padding: 10px 0; border-bottom: 1px solid var(--line); }
@media (max-width: 900px) { .layout { grid-template-columns: 1fr; } }
.closed { margin-top: 10px; padding: 14px; text-align: center; border-radius: 12px; background: var(--paper); border: 1px dashed var(--line); font-weight: 650; }
@media (max-width: 560px) { .two { grid-template-columns: 1fr; } .parties { gap: 8px; } .party { padding: 10px; } .party b { font-size: 0.95rem; } .vs { width: 36px; height: 36px; font-size: 0.75rem; } .court-head h1 { font-size: 1.45rem; } }
</style>

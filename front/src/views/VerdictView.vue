<script setup>
import GavelMark from '@/components/GavelMark.vue'
import { computed, onMounted, ref } from 'vue'
import { useRoute } from 'vue-router'
import http from '@/api/http'
import { useAuthStore } from '@/stores/auth'
import { useCasesStore } from '@/stores/cases'
import JuryBar from '@/components/JuryBar.vue'
import CommentSection from '@/components/CommentSection.vue'
import { formatDate, rulingLabel } from '@/utils/format'
import { downloadVerdictCard, shareVerdictLink } from '@/utils/shareCard'

const route = useRoute()
const auth = useAuthStore()
const cases = useCasesStore()
const id = route.params.id
const data = ref(null)
const mySide = ref(null)
const tab = ref(0)
const error = ref('')
const appealReason = ref('')
const appealMsg = ref('')

const verdicts = computed(() => [...(data.value?.verdicts || [])].sort((a, b) => b.instance - a.instance))
const v = computed(() => verdicts.value[tab.value])
const c = computed(() => data.value?.case)
const first = computed(() => data.value?.verdicts?.find((x) => x.instance === 1))
const canAppeal = computed(() => mySide.value && first.value && !data.value.appeal && c.value.status === 'SENTENCED'
  && first.value.ruling !== 'SETTLE' && first.value.ruling !== mySide.value)
const traceText = (t) => (typeof t === 'string' ? t : `${t.step}. ${t.tool} - ${t.note}`)

async function load() {
  try {
    data.value = await http.get(`/cases/${id}/verdict`)
    if (auth.loggedIn) mySide.value = (await cases.fetchCase(id)).mySide
  } catch (e) {
    error.value = e.message
  }
}
async function appeal() {
  if (!confirm('항소는 한 번만 할 수 있습니다. 투표가 다시 열리고 2심 판결을 받습니다. 항소할까요?')) return
  try {
    await http.post(`/cases/${id}/appeal`, { reason: appealReason.value })
    appealMsg.value = '항소가 접수되었습니다. 배심원 투표가 다시 열립니다.'
    await load()
  } catch (e) {
    appealMsg.value = e.message
  }
}
// 판결 공유 (F16) - 공유 링크 · 판결문 카드 이미지
const shareMsg = ref('')
const shareUrl = () => `${location.origin}/cases/${id}/verdict`
async function shareLink() {
  try {
    const r = await shareVerdictLink({ title: `탕탕 판결 - ${c.value.title}`, text: `AI 판사 ${rulingLabel(v.value.ruling)} vs 배심원 ${rulingLabel(v.value.jury.result) || '-'}`, url: shareUrl() })
    shareMsg.value = r === 'copied' ? '공유 링크를 복사했습니다.' : r === 'shared' ? '공유했습니다.' : ''
  } catch {
    shareMsg.value = `링크: ${shareUrl()}`
  }
}
async function saveCard() {
  await downloadVerdictCard({
    caseNo: c.value.caseNo, category: c.value.category, title: c.value.title, instance: v.value.instance,
    aiRuling: rulingLabel(v.value.ruling), juryRuling: rulingLabel(v.value.jury.result), matched: v.value.isMatched,
    penalty: v.value.penalty, url: shareUrl().replace(/^https?:\/\//, ''),
  }, `탕탕-판결-${c.value.caseNo || id}.png`)
  shareMsg.value = '판결문 카드 이미지를 저장했습니다.'
}
onMounted(load)
</script>

<template>
  <div class="narrow wide">
    <p v-if="error" class="error card">{{ error }}</p>
    <template v-if="v">
      <div class="page-head center enter">
        <p class="eyebrow">선 고</p>
        <p class="muted">{{ c.caseNo }} · {{ c.category }}</p>
        <h1>{{ c.title }}</h1>
      </div>

      <div v-if="verdicts.length > 1" class="tabs">
        <button v-for="(x, i) in verdicts" :key="x.instance" :class="{ active: tab === i }" @click="tab = i">{{ x.instance }}심 판결</button>
      </div>

      <!-- 민심 vs AI -->
      <section :key="'vs' + v.instance" class="versus card">
        <div class="side enter" style="--i: 2"><p class="muted small">AI 판사</p><p class="big">{{ rulingLabel(v.ruling) }}</p></div>
        <div class="mark-wrap">
          <span class="v-gavel"><GavelMark strike /></span>
          <span class="bang b1" aria-hidden="true">탕!</span><span class="bang b2" aria-hidden="true">탕!</span>
          <span :class="['stamp round', { green: v.isMatched }]">{{ v.isMatched ? '일치' : '엇갈림' }}</span></div>
        <div class="side enter" style="--i: 5"><p class="muted small">배심원 민심</p><p class="big">{{ rulingLabel(v.jury.result) || '-' }}</p></div>
      </section>
      <p :key="'msg' + v.instance" class="center verdict-msg enter" style="--i: 9">{{ v.isMatched ? 'AI 판사와 배심원이 같은 결론을 냈습니다.' : '민심과 법리가 엇갈린 사건입니다.' }}</p>

      <article :key="'doc' + v.instance" v-reveal class="card document">
        <span class="doc-seal" aria-hidden="true">판</span>
        <p class="center court-name">탕탕 재판소</p>
        <h2 class="center">판 결</h2>
        <p class="center muted small">{{ formatDate(v.createdAt, true) }} 선고 · {{ v.instance }}심</p>

        <p class="label-spaced">주 문</p>
        <div class="order-box">{{ v.orderText }}</div>

        <p class="label-spaced">이 유</p>
        <ol class="reasons">
          <li v-for="(r, i) in v.reasons" :key="i"><b>{{ r.issue }}</b><p>{{ r.judgment }}</p></li>
        </ol>

        <p class="label-spaced">형 량</p>
        <p>{{ v.penalty }}</p>

        <p class="label-spaced">배심원 평결</p>
        <JuryBar :p="v.jury.P" :d="v.jury.D" :s="v.jury.SETTLE" />

        <template v-if="v.citedPrecedents?.length">
          <p class="label-spaced">인용 판례</p>
          <p class="row"><span v-for="p in v.citedPrecedents" :key="p" class="badge outline">{{ p }}</span></p>
        </template>

        <template v-if="v.citedLaws?.length">
          <p class="label-spaced">근거 법령</p>
          <p class="muted small law-note">국가법령정보센터 현행 조문 · AI 판사가 판결 이유에 실제로 인용하고, 검색 결과로 확인된 조문만 표시합니다. 판단의 취지 참고용입니다.</p>
          <ul class="laws">
            <li v-for="l in v.citedLaws" :key="l.ref">
              <a :href="l.url" target="_blank" rel="noopener" class="side-p"><b>{{ l.ref }}</b></a>
              <span v-if="l.title" class="muted"> ({{ l.title }})</span>
              <p class="small muted law-excerpt">{{ l.excerpt }}</p>
            </li>
          </ul>
        </template>

        <template v-if="v.publicStats?.length">
          <p class="label-spaced">참고 공공 통계</p>
          <ul class="small">
            <li v-for="(s, i) in v.publicStats" :key="i">
              <a v-if="s.url" :href="s.url" target="_blank" rel="noopener" class="side-p">{{ s.title }}</a><span v-else>{{ s.title }}</span>
              <span class="muted"> · {{ s.org }} {{ s.period }}</span>
            </li>
          </ul>
        </template>

        <details v-if="v.planner?.length" class="planner">
          <summary class="small muted">AI 판사가 판결까지 거친 단계 (Planner)</summary>
          <ol class="small"><li v-for="(t, i) in v.planner" :key="i">{{ traceText(t) }}</li></ol>
        </details>
        <p class="muted small disclaimer">이 판결은 재미를 위한 시뮬레이션이며 법적 효력이 없습니다. AI 판사는 당사자 이름을 가린 채 판단했습니다.</p>
      </article>

      <section v-if="data.appeal" class="info-box" style="margin-top: 16px">항소 사유: {{ data.appeal.reason }}</section>
      <section v-if="canAppeal" class="card stack-sm" style="margin-top: 16px">
        <h3>항소하기</h3>
        <p class="muted small">진 쪽만 한 번 항소할 수 있습니다. 투표가 다시 열리고, 2심 판사는 1심 판결문을 참고해 다시 판단합니다.</p>
        <textarea v-model="appealReason" class="textarea" maxlength="300" placeholder="어떤 점이 잘못 판단되었나요?" />
        <button class="btn seal" :disabled="!appealReason.trim()" @click="appeal">항소장 제출</button>
      </section>
      <p v-if="appealMsg" class="info-box" style="margin-top: 12px">{{ appealMsg }}</p>

      <div class="row" style="margin-top: 16px">
        <RouterLink :to="{ path: `/cases/${id}`, query: { stay: '1' } }" class="btn">변론 기록 · 한 줄 의견 보기</RouterLink>
        <RouterLink :to="{ path: '/precedents', query: { q: c.title } }" class="btn">비슷한 판례 찾기</RouterLink>
        <span class="spacer" />
        <button class="btn" @click="shareLink">공유 링크</button>
        <button class="btn seal" @click="saveCard">판결문 카드 저장</button>
      </div>
      <p v-if="shareMsg" class="info-box" style="margin-top: 12px">{{ shareMsg }}</p>

      <section class="card section"><CommentSection target-type="CASE" :target-id="id" title="방청석" /></section>
    </template>
    <div v-else-if="!error" class="skeleton" style="min-height: 400px" />
  </div>
</template>

<style scoped>
.wide { width: min(840px, 100% - 32px); }
/* 선고 순간 - 어두운 법정에서 의사봉 "탕탕" 뒤에 도장이 찍힙니다 */
.versus { display: grid; grid-template-columns: 1fr auto 1fr; align-items: center; text-align: center; gap: 12px; padding: 30px 18px 28px; margin-bottom: 10px; color: #fffaf2; border-color: transparent;
  background: radial-gradient(360px 200px at 50% 0%, rgba(244, 195, 90, 0.2), transparent 70%), linear-gradient(160deg, var(--night-2), var(--night)); box-shadow: 0 18px 44px -20px rgba(34, 26, 20, 0.6); }
.versus .muted { color: rgba(246, 239, 228, 0.58); }
.big { font-family: var(--serif); font-size: 1.7rem; font-weight: 900; margin-top: 2px; }
.mark-wrap { position: relative; width: 92px; display: grid; place-items: center; gap: 6px; }
.v-gavel { width: 40px; height: 40px; color: var(--gold-2); --band: rgba(34, 26, 20, 0.4); }
.v-gavel :deep(.gavel) { animation-delay: 0.3s !important; }
.mark-wrap .stamp { animation-delay: 0.85s; background: #fbf7f0; mix-blend-mode: normal; box-shadow: 0 6px 18px rgba(0, 0, 0, 0.35); }
.bang { position: absolute; top: 0; left: 4px; font-family: var(--serif); font-weight: 900; font-size: 0.95rem; color: var(--gold-2); opacity: 0; pointer-events: none; animation: bang 0.7s var(--ease) both 0.42s; }
.bang.b2 { left: auto; right: 2px; top: -8px; animation-delay: 0.62s; }
@keyframes bang { 0% { opacity: 0; transform: translateY(6px) scale(0.6); } 30% { opacity: 1; transform: translateY(-8px) scale(1.12); } 100% { opacity: 0; transform: translateY(-22px) scale(1); } }
.verdict-msg { color: var(--ink-2); font-weight: 650; margin-bottom: 18px; }
.document { position: relative; border-top: 6px double var(--brown); padding: 32px 30px; }
.doc-seal { position: absolute; top: 22px; right: 26px; width: 58px; height: 58px; border-radius: 50%; border: 3px solid var(--seal); color: var(--seal); display: grid; place-items: center; font-family: var(--serif); font-weight: 900; font-size: 1.4rem; opacity: 0; transform: rotate(-12deg) scale(2); mix-blend-mode: multiply; }
.document.is-in .doc-seal, .document:not(.reveal) .doc-seal { animation: stamp 0.55s var(--ease-back) 0.5s forwards; }
.document :deep(.order-box) { position: relative; overflow: hidden; }
.document.is-in :deep(.order-box)::after { content: ''; position: absolute; inset: 0; background: linear-gradient(100deg, transparent 30%, rgba(168, 50, 45, 0.12) 50%, transparent 70%); transform: translateX(-100%); animation: sweep 1.1s var(--ease) 0.9s; }
@keyframes sweep { to { transform: translateX(100%); } }
.court-name { letter-spacing: 0.5em; color: var(--brown); font-weight: 700; font-size: 0.85rem; }
.document h2 { font-family: var(--serif); font-size: 1.8rem; letter-spacing: 0.6em; margin: 6px 0; }
.reasons { padding-left: 20px; margin: 0; }
.reasons li { margin-bottom: 10px; }
.reasons p { color: var(--ink-2); }
.laws { list-style: none; padding: 0; margin: 0 0 6px; display: grid; gap: 10px; }
.laws li { border-left: 3px solid var(--line); padding-left: 12px; }
.law-excerpt { margin-top: 2px; line-height: 1.55; }
.law-note { margin: -4px 0 10px; }
.planner { margin-top: 20px; }
.disclaimer { margin-top: 20px; border-top: 1px solid var(--line); padding-top: 12px; }
@media (max-width: 560px) { .document { padding: 20px 18px; } .big { font-size: 1.2rem; } .mark-wrap { width: 76px; } .v-gavel { width: 32px; height: 32px; } .mark-wrap .stamp.round { width: 64px; height: 64px; font-size: 0.9rem; } .doc-seal { width: 44px; height: 44px; font-size: 1.1rem; top: 16px; right: 16px; } }
</style>

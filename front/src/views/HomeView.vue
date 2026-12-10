<script setup>
import { computed, onMounted, ref } from 'vue'
import http from '@/api/http'
import CaseCard from '@/components/CaseCard.vue'
import { percent } from '@/utils/format'
import { useCountUp } from '@/utils/motion'

const home = ref(null)
const match = ref(null)
const error = ref('')

const rate = computed(() => (match.value ? percent(match.value.overall.matched, match.value.overall.total) : null))
const shown = useCountUp(rate)
const R = 52
const C = 2 * Math.PI * R
const dash = computed(() => C * (1 - shown.value / 100))

const steps = [
  { t: '접수 · 초대', d: '상대에게 링크 전송' },
  { t: 'AI 변호사 상담', d: '사실 5가지 정리' },
  { t: '변론 3라운드', d: 'AI 변호사끼리' },
  { t: '배심원 투표', d: '블라인드' },
  { t: 'AI 판사 판결', d: '판례 · 통계 근거' },
  { t: '선고', d: '민심 vs AI 공개' },
]

onMounted(async () => {
  try {
    ;[home.value, match.value] = await Promise.all([http.get('/home'), http.get('/stats/match-rate')])
  } catch (e) {
    error.value = e.message
  }
})
</script>

<template>
  <div class="container">
    <section class="hero">
      <div class="hero-text">
        <p class="eyebrow enter" style="--i: 0">AI 변호사 · AI 판사 · 배심원 민심</p>
        <h1 class="enter" style="--i: 1">탕수육 소스 하나로 싸우셨나요?<br />사소한 분쟁, <span class="hl">재판으로</span> 가려 드립니다.</h1>
        <p class="lead enter" style="--i: 2">상황만 말하면 변론은 AI 변호사가, 판결은 배심원과 AI 판사가 합니다.<br class="br" /> 상대가 답하지 않아도 AI 국선변호인이 대신 나섭니다.</p>
        <div class="row cta enter" style="--i: 3">
          <RouterLink to="/cases/new" class="btn seal lg">사건 접수하기 <span class="arrow">→</span></RouterLink>
          <RouterLink to="/cases?status=DELIBERATING" class="btn lg">배심원으로 참여하기</RouterLink>
        </div>
      </div>

      <RouterLink to="/rankings" class="card gauge-card enter" style="--i: 2" aria-label="AI 판사와 민심 일치율 자세히 보기">
        <p class="muted small">AI 판사와 민심이 같은 결론을 낸 비율</p>
        <div class="gauge">
          <svg viewBox="0 0 120 120" aria-hidden="true">
            <circle cx="60" cy="60" :r="R" class="track" />
            <circle cx="60" cy="60" :r="R" class="value" :stroke-dasharray="C" :stroke-dashoffset="dash" />
          </svg>
          <p class="big"><span>{{ rate == null ? '–' : shown }}</span><small>%</small></p>
        </div>
        <p v-if="match" class="muted small">선고 {{ match.overall.total }}건 중 {{ match.overall.matched }}건 일치</p>
        <p class="small more">카테고리별로 보기 <span class="arrow">→</span></p>
      </RouterLink>
    </section>

    <!-- 재판 진행 6단계 -->
    <ol class="steps" aria-label="재판 진행 순서">
      <li v-for="(s, i) in steps" :key="s.t" v-reveal="i">
        <span class="num">{{ i + 1 }}</span>
        <b>{{ s.t }}</b>
        <span class="muted small">{{ s.d }}</span>
      </li>
    </ol>

    <p v-if="error" class="error">{{ error }}</p>
    <template v-if="home">
      <section class="section">
        <div class="section-head" v-reveal>
          <h2>배심원을 기다리는 사건</h2>
          <RouterLink to="/cases?status=DELIBERATING">전체 보기 →</RouterLink>
        </div>
        <div v-if="home.deliberating.length" class="grid grid-3"><CaseCard v-for="(c, i) in home.deliberating" :key="c.caseId" v-reveal="i" :c="c" /></div>
        <p v-else class="empty">지금 심리 중인 사건이 없습니다.</p>
      </section>

      <section class="section">
        <div class="section-head" v-reveal>
          <h2>오늘의 사건 <span class="muted small">뉴스에서 고른 공개 사건</span></h2>
          <RouterLink to="/cases?type=PUBLIC">전체 보기 →</RouterLink>
        </div>
        <div v-if="home.todayCases.length" class="grid grid-3"><CaseCard v-for="(c, i) in home.todayCases" :key="c.caseId" v-reveal="i" :c="c" /></div>
        <p v-else class="empty" v-reveal>오늘은 아직 등록된 공개 사건이 없습니다. 매일 아침 7시에 새 사건이 올라옵니다.</p>
      </section>

      <section class="section">
        <div class="section-head" v-reveal>
          <h2>화제의 판결</h2>
          <RouterLink to="/rankings">랭킹 보기 →</RouterLink>
        </div>
        <div class="grid grid-3"><CaseCard v-for="(c, i) in home.popular" :key="c.caseId" v-reveal="i" :c="c" /></div>
      </section>
    </template>
    <div v-else-if="!error" class="grid grid-3 section"><div v-for="i in 3" :key="i" class="skeleton" /></div>
  </div>
</template>

<style scoped>
.hero { display: grid; grid-template-columns: 1.55fr 1fr; gap: 36px; align-items: center; padding: 28px 0 12px; }
.hero h1 { font-size: 2.5rem; line-height: 1.28; }
.hl { position: relative; white-space: nowrap; background: linear-gradient(transparent 62%, rgba(168, 50, 45, 0.2) 62%) no-repeat; background-size: 0% 100%; animation: highlight 0.8s var(--ease) 0.7s forwards; }
@keyframes highlight { to { background-size: 100% 100%; } }
.lead { color: var(--ink-2); margin: 18px 0 26px; font-size: 1.05rem; max-width: 40em; }
.cta { gap: 10px; }

.gauge-card { display: flex; flex-direction: column; align-items: center; text-align: center; gap: 8px; padding: 26px; transition: transform var(--mid) var(--ease), box-shadow var(--mid) var(--ease); }
.gauge-card:hover { transform: translateY(-4px); box-shadow: var(--shadow-lift); }
.gauge { position: relative; width: 168px; height: 168px; margin: 4px 0; }
.gauge svg { width: 100%; height: 100%; transform: rotate(-90deg); }
.gauge circle { fill: none; stroke-width: 9; }
.gauge .track { stroke: var(--paper-2); }
.gauge .value { stroke: var(--seal); stroke-linecap: round; transition: stroke-dashoffset 0.12s linear; }
.big { position: absolute; inset: 0; display: grid; place-content: center; grid-auto-flow: column; align-items: baseline; font-family: var(--serif); font-size: 3rem; font-weight: 900; color: var(--brown); line-height: 1; }
.big small { font-size: 1.2rem; margin-left: 2px; }
.more { color: var(--p); font-weight: 650; }
.gauge-card:hover .arrow { transform: translateX(3px); }
.more .arrow { display: inline-block; transition: transform var(--fast) var(--ease); }

.steps { list-style: none; margin: 34px 0 0; padding: 0; display: grid; grid-template-columns: repeat(6, 1fr); position: relative; }
.steps::before { content: ''; position: absolute; top: 17px; left: calc(100% / 12); right: calc(100% / 12); height: 2px; background: repeating-linear-gradient(90deg, var(--line) 0 6px, transparent 6px 12px); }
.steps li { position: relative; display: flex; flex-direction: column; align-items: center; text-align: center; gap: 4px; padding: 0 6px; }
.num { width: 36px; height: 36px; border-radius: 50%; background: var(--card); border: 2px solid var(--brown); color: var(--brown); display: grid; place-items: center; font-weight: 800; font-family: var(--serif); margin-bottom: 4px; transition: background var(--mid) ease, color var(--mid) ease, transform var(--mid) var(--ease-back); }
.steps li:hover .num { background: var(--brown); color: #fff; transform: scale(1.1); }
.steps li:last-child .num { border-color: var(--seal); color: var(--seal); }
.steps li:last-child:hover .num { background: var(--seal); color: #fff; }
.steps b { font-size: 0.93rem; }

@media (max-width: 860px) {
  .hero { grid-template-columns: 1fr; gap: 24px; }
  .hero h1 { font-size: 1.75rem; }
  .br { display: none; }
  .gauge-card { padding: 20px; }
  .gauge { width: 132px; height: 132px; }
  .big { font-size: 2.4rem; }
  .steps { grid-template-columns: repeat(3, 1fr); row-gap: 20px; }
  .steps::before { display: none; }
}
@media (max-width: 480px) {
  .cta .btn { flex: 1; }
  .steps { grid-template-columns: repeat(2, 1fr); }
}
</style>

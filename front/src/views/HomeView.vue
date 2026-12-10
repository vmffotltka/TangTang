<script setup>
import { computed, onMounted, ref } from 'vue'
import http from '@/api/http'
import CaseCard from '@/components/CaseCard.vue'
import GavelMark from '@/components/GavelMark.vue'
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
      <span class="watermark" aria-hidden="true">탕탕</span>
      <div class="hero-text">
        <div class="brand-line enter" style="--i: 0">
          <span class="pill"><span class="pill-gavel"><GavelMark strike /></span>탕탕</span>
          <span class="bang b1" aria-hidden="true">탕!</span><span class="bang b2" aria-hidden="true">탕!</span>
          <span class="tagline">AI 판사 · 배심원 · 생활 분쟁</span>
        </div>
        <h1 class="enter" style="--i: 1">탕수육 소스 하나로 싸우셨나요?<br />사소한 분쟁, <span class="hl">재판으로</span> 가려 드립니다.</h1>
        <p class="lead enter" style="--i: 2">일상 속 사소한 분쟁을 AI 판사와 배심원이 판결합니다.<br class="br" /> 상황만 말하면 변론은 AI 변호사가, 상대가 답하지 않으면 AI 국선변호인이 나섭니다.</p>
        <div class="row cta enter" style="--i: 3">
          <RouterLink to="/cases/new" class="btn seal lg">사건 접수하기 <span class="arrow">→</span></RouterLink>
          <RouterLink to="/cases?status=DELIBERATING" class="btn lg on-dark">배심원으로 참여하기</RouterLink>
        </div>
      </div>

      <RouterLink to="/rankings" class="card gauge-card enter" style="--i: 2" aria-label="AI 판사와 민심 일치율 자세히 보기">
        <p class="small g-label">AI 판사와 민심이 같은 결론을 낸 비율</p>
        <div class="gauge">
          <svg viewBox="0 0 120 120" aria-hidden="true">
            <circle cx="60" cy="60" :r="R" class="track" />
            <circle cx="60" cy="60" :r="R" class="value" :stroke-dasharray="C" :stroke-dashoffset="dash" />
          </svg>
          <p class="big"><span>{{ rate == null ? '–' : shown }}</span><small>%</small></p>
        </div>
        <p v-if="match" class="small g-sub">선고 {{ match.overall.total }}건 중 {{ match.overall.matched }}건 일치</p>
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
/* 첫 화면 - 어두운 법정 무대 위에 놋쇠색 포인트 */
.hero { position: relative; overflow: hidden; isolation: isolate; display: grid; grid-template-columns: 1.8fr 1fr; gap: 40px; align-items: center; margin-top: 4px; padding: 52px 52px 48px; border-radius: 26px; color: #f6efe4;
  background: radial-gradient(520px 320px at 88% 8%, rgba(244, 195, 90, 0.2), transparent 70%), radial-gradient(560px 380px at -4% 112%, rgba(168, 50, 45, 0.5), transparent 70%), linear-gradient(160deg, var(--night-2), var(--night));
  box-shadow: 0 24px 60px -24px rgba(34, 26, 20, 0.55); }
.watermark { position: absolute; right: -12px; bottom: -58px; z-index: -1; font-family: var(--serif); font-weight: 900; font-size: 13rem; line-height: 1; letter-spacing: -0.02em; color: rgba(246, 239, 228, 0.045); pointer-events: none; user-select: none; }
.hero h1 { font-size: 2.4rem; line-height: 1.28; color: #fffaf2; }
.hl { position: relative; white-space: nowrap; color: var(--gold-2); background: linear-gradient(transparent 66%, rgba(244, 195, 90, 0.26) 66%) no-repeat; background-size: 0% 100%; animation: highlight 0.8s var(--ease) 1.1s forwards; }
@keyframes highlight { to { background-size: 100% 100%; } }
.lead { color: rgba(246, 239, 228, 0.74); margin: 18px 0 28px; font-size: 1.05rem; max-width: 40em; }
.cta { gap: 10px; }
.btn.on-dark { background: rgba(246, 239, 228, 0.06); border-color: rgba(246, 239, 228, 0.24); color: #f6efe4; }
.btn.on-dark:hover { background: rgba(246, 239, 228, 0.14); border-color: rgba(246, 239, 228, 0.4); }
.hero .btn.seal { box-shadow: 0 8px 22px -6px rgba(168, 50, 45, 0.7); }

/* 탕탕 - 의사봉이 두 번 내리치며 "탕!" 소리가 튀어나옵니다 */
.brand-line { position: relative; display: flex; align-items: center; gap: 12px; margin-bottom: 18px; flex-wrap: wrap; }
.pill { display: inline-flex; align-items: center; gap: 8px; padding: 6px 14px 6px 8px; border-radius: 999px; background: var(--gold-2); color: var(--night); font-family: var(--serif); font-weight: 900; font-size: 1.05rem; letter-spacing: 0.04em; box-shadow: 0 6px 18px -6px rgba(244, 195, 90, 0.6); }
.pill-gavel { width: 24px; height: 24px; color: var(--night); --band: rgba(244, 195, 90, 0.55); }
.pill-gavel :deep(.gavel) { animation-delay: 0.5s !important; }
.tagline { font-size: 0.8rem; font-weight: 700; letter-spacing: 0.14em; color: rgba(246, 239, 228, 0.6); }
.bang { position: absolute; left: 22px; top: -8px; font-family: var(--serif); font-weight: 900; font-size: 1rem; color: var(--gold-2); opacity: 0; pointer-events: none; animation: bang 0.7s var(--ease) both; }
.bang.b1 { animation-delay: 0.62s; }
.bang.b2 { left: 52px; top: -16px; animation-delay: 0.82s; }
@keyframes bang { 0% { opacity: 0; transform: translateY(6px) scale(0.6); } 30% { opacity: 1; transform: translateY(-8px) scale(1.12); } 100% { opacity: 0; transform: translateY(-22px) scale(1); } }

.gauge-card { display: flex; flex-direction: column; align-items: center; text-align: center; gap: 8px; padding: 28px 26px; background: rgba(246, 239, 228, 0.05); border-color: rgba(246, 239, 228, 0.12); box-shadow: inset 0 1px 0 rgba(255, 255, 255, 0.06); backdrop-filter: blur(4px); transition: transform var(--mid) var(--ease), background var(--mid) ease, border-color var(--mid) ease; }
.gauge-card:hover { transform: translateY(-4px); background: rgba(246, 239, 228, 0.09); border-color: rgba(244, 195, 90, 0.4); }
.g-label { color: rgba(246, 239, 228, 0.7); }
.g-sub { color: rgba(246, 239, 228, 0.55); }
.gauge { position: relative; width: 168px; height: 168px; margin: 4px 0; }
.gauge svg { width: 100%; height: 100%; transform: rotate(-90deg); }
.gauge circle { fill: none; stroke-width: 9; }
.gauge .track { stroke: rgba(246, 239, 228, 0.1); }
.gauge .value { stroke: var(--gold-2); stroke-linecap: round; transition: stroke-dashoffset 0.12s linear; }
.big { position: absolute; inset: 0; display: grid; place-content: center; grid-auto-flow: column; align-items: baseline; font-family: var(--serif); font-size: 3rem; font-weight: 900; color: #fffaf2; line-height: 1; }
.big small { font-size: 1.2rem; margin-left: 2px; }
.more { color: var(--gold-2); font-weight: 650; }
.gauge-card:hover .arrow { transform: translateX(3px); }
.more .arrow { display: inline-block; transition: transform var(--fast) var(--ease); }

.steps { list-style: none; margin: 40px 0 0; padding: 0; display: grid; grid-template-columns: repeat(6, 1fr); position: relative; }
.steps::before { content: ''; position: absolute; top: 17px; left: calc(100% / 12); right: calc(100% / 12); height: 2px; background: repeating-linear-gradient(90deg, var(--line) 0 6px, transparent 6px 12px); }
.steps li { position: relative; display: flex; flex-direction: column; align-items: center; text-align: center; gap: 4px; padding: 0 6px; }
.num { width: 36px; height: 36px; border-radius: 50%; background: var(--card); border: 2px solid var(--brown); color: var(--brown); display: grid; place-items: center; font-weight: 800; font-family: var(--serif); margin-bottom: 4px; transition: background var(--mid) ease, color var(--mid) ease, transform var(--mid) var(--ease-back); }
.steps li:hover .num { background: var(--brown); color: #fff; transform: scale(1.1); }
.steps li:last-child .num { border-color: var(--seal); background: var(--seal); color: #fff; box-shadow: 0 0 0 5px var(--seal-soft); }
.steps li:last-child:hover .num { background: var(--seal); color: #fff; }
.steps b { font-size: 0.93rem; }

@media (max-width: 860px) {
  .hero { grid-template-columns: 1fr; gap: 26px; padding: 34px 22px 26px; border-radius: 20px; }
  .hero h1 { font-size: 1.75rem; }
  .watermark { font-size: 8rem; bottom: -34px; }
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

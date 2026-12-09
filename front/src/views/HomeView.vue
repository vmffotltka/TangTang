<script setup>
import { onMounted, ref } from 'vue'
import http from '@/api/http'
import CaseCard from '@/components/CaseCard.vue'
import { percent } from '@/utils/format'

const home = ref(null)
const match = ref(null)
const error = ref('')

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
      <div>
        <p class="eyebrow">AI 변호사 · AI 판사 · 배심원 민심</p>
        <h1>탕수육 소스 하나로 싸우셨나요?<br />사소한 분쟁, 재판으로 가려 드립니다.</h1>
        <p class="lead">사건을 접수하면 AI 변호사가 상담해 진술서를 만들고, 3라운드 변론 뒤 배심원 투표와 AI 판사가 판결합니다. 상대가 답하지 않으면 AI 국선변호인이 대신 나섭니다.</p>
        <div class="row">
          <RouterLink to="/cases/new" class="btn seal">사건 접수하기</RouterLink>
          <RouterLink to="/cases?status=DELIBERATING" class="btn">배심원으로 참여하기</RouterLink>
        </div>
      </div>
      <div v-if="match" class="card paper stat">
        <p class="muted small">AI 판사와 민심이 같은 결론을 낸 비율</p>
        <p class="big">{{ percent(match.overall.matched, match.overall.total) }}<small>%</small></p>
        <p class="muted small">선고 {{ match.overall.total }}건 중 {{ match.overall.matched }}건 일치</p>
        <RouterLink to="/rankings" class="small side-p">카테고리별 일치율 보기 →</RouterLink>
      </div>
    </section>

    <p v-if="error" class="error">{{ error }}</p>
    <template v-if="home">
      <section class="section">
        <div class="section-head">
          <h2>오늘의 사건 <span class="muted small">뉴스에서 고른 공개 사건</span></h2>
          <RouterLink to="/cases?type=PUBLIC">전체 보기</RouterLink>
        </div>
        <div v-if="home.todayCases.length" class="grid grid-3"><CaseCard v-for="c in home.todayCases" :key="c.caseId" :c="c" /></div>
        <p v-else class="empty">오늘은 아직 등록된 공개 사건이 없습니다. 매일 아침 7시에 새 사건이 올라옵니다.</p>
      </section>

      <section class="section">
        <div class="section-head">
          <h2>배심원을 기다리는 사건 <span class="muted small">투표 수가 고르게 섞이도록 뽑았습니다</span></h2>
          <RouterLink to="/cases?status=DELIBERATING">전체 보기</RouterLink>
        </div>
        <div v-if="home.deliberating.length" class="grid grid-3"><CaseCard v-for="c in home.deliberating" :key="c.caseId" :c="c" /></div>
        <p v-else class="empty">지금 심리 중인 사건이 없습니다.</p>
      </section>

      <section class="section">
        <div class="section-head">
          <h2>화제의 판결</h2>
          <RouterLink to="/rankings">랭킹 보기</RouterLink>
        </div>
        <div class="grid grid-3"><CaseCard v-for="c in home.popular" :key="c.caseId" :c="c" /></div>
      </section>
    </template>
    <div v-else-if="!error" class="grid grid-3 section"><div v-for="i in 3" :key="i" class="skeleton" /></div>

    <section class="section steps">
      <h2>재판은 이렇게 진행됩니다</h2>
      <ol class="grid grid-3">
        <li class="card flat"><b>1. 접수 · 초대</b><p class="muted small">사건을 접수하고 상대에게 초대 링크를 보냅니다. 24시간 안에 응답이 없으면 AI 국선변호인이 배정됩니다.</p></li>
        <li class="card flat"><b>2. AI 변호사 상담</b><p class="muted small">언제 · 누가 · 무엇을 · 한 말 · 원하는 것, 다섯 가지 사실을 대화로 정리해 진술서를 씁니다.</p></li>
        <li class="card flat"><b>3. 변론 3라운드</b><p class="muted small">모두진술 · 반박 · 최종변론. 라운드마다 보충 지시를 한 번 할 수 있습니다.</p></li>
        <li class="card flat"><b>4. 배심원 블라인드 투표</b><p class="muted small">선고 전까지 다른 사람의 선택은 보이지 않습니다.</p></li>
        <li class="card flat"><b>5. AI 판사 판결</b><p class="muted small">당사자 이름을 가린 채 쟁점을 나누고, 유사 판례와 공공 통계를 찾아 판결문을 씁니다.</p></li>
        <li class="card flat"><b>6. 선고 · 항소</b><p class="muted small">민심과 AI 판결을 나란히 보여 줍니다. 진 쪽은 한 번 항소할 수 있습니다.</p></li>
      </ol>
    </section>
  </div>
</template>

<style scoped>
.hero { display: grid; grid-template-columns: 1.6fr 1fr; gap: 28px; align-items: center; padding: 20px 0 8px; }
.hero .eyebrow { color: var(--seal); font-weight: 700; letter-spacing: 0.1em; font-size: 0.85rem; margin-bottom: 10px; }
.hero h1 { font-size: 2.1rem; }
.lead { color: var(--ink-2); margin: 14px 0 20px; max-width: 46em; }
.stat { text-align: center; }
.big { font-family: var(--serif); font-size: 3.4rem; font-weight: 800; color: var(--brown); line-height: 1.1; margin: 8px 0; }
.big small { font-size: 1.4rem; }
.steps ol { list-style: none; padding: 0; margin: 14px 0 0; }
.steps li p { margin-top: 6px; }
@media (max-width: 800px) { .hero { grid-template-columns: 1fr; } .hero h1 { font-size: 1.6rem; } }
</style>

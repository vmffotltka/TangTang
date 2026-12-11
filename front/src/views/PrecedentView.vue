<script setup>
import { onMounted, ref } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import http from '@/api/http'
import { CATEGORIES, formatDate, rulingLabel } from '@/utils/format'
import LawList from '@/components/LawList.vue'

const route = useRoute()
const router = useRouter()
const tab = ref(route.query.tab || 'search')
const q = ref(route.query.q || '')
const category = ref(route.query.category || '')
const results = ref(null)
const reports = ref([])
const error = ref('')
const lawQ = ref(route.query.lq || '')
const lawResult = ref(null)
const lawError = ref('')

async function searchLaws() {
  if (!lawQ.value.trim()) return
  lawError.value = ''
  router.replace({ query: { tab: 'laws', lq: lawQ.value } })
  try {
    lawResult.value = await http.get('/legal/search', { params: { q: lawQ.value, k: 5 } })
  } catch (e) {
    lawError.value = e.message
  }
}

async function search() {
  if (!q.value.trim()) return
  error.value = ''
  try {
    results.value = await http.get('/precedents', { params: { q: q.value, category: category.value || undefined } })
  } catch (e) {
    error.value = e.message
  }
}
function submit() {
  router.replace({ query: { q: q.value, category: category.value || undefined } })
}
onMounted(async () => {
  reports.value = await http.get('/reports/weekly')
  if (q.value) search()
  if (lawQ.value) searchLaws()
})
</script>

<template>
  <div class="container">
    <div class="page-head"><p class="eyebrow">판례</p><h1>판례 · 법령 검색</h1><p>내 상황과 비슷한 과거 판결과, 관련된 현행 법령 조문을 찾아보세요.</p></div>
    <div class="tabs">
      <button :class="{ active: tab === 'search' }" @click="tab = 'search'">판례 검색</button>
      <button :class="{ active: tab === 'laws' }" @click="tab = 'laws'">법령 검색</button>
      <button :class="{ active: tab === 'weekly' }" @click="tab = 'weekly'">주간 판례집 PDF</button>
    </div>

    <section v-if="tab === 'search'" class="stack">
      <form class="card row" @submit.prevent="submit">
        <input v-model="q" class="input spacer" placeholder="예) 회식에서 음식 나눠 먹다 다툼" />
        <select v-model="category" class="select" style="width: auto">
          <option value="">모든 분야</option>
          <option v-for="c in CATEGORIES" :key="c" :value="c">{{ c }}</option>
        </select>
        <button class="btn primary">검색</button>
      </form>
      <p v-if="error" class="error">{{ error }}</p>
      <template v-if="results">
        <p v-if="!results.length" class="empty">비슷한 판례가 없습니다. 다른 표현으로 검색해 보세요.</p>
        <RouterLink v-for="(p, i) in results" :key="p.caseId" v-reveal="i" :to="`/cases/${p.caseId}/verdict`" class="card card-link stack-sm">
          <div class="row"><span class="badge outline">{{ p.category }}</span><span class="muted small">{{ p.caseNo }}</span><span class="spacer" /><span class="badge blue">유사도 {{ Math.round(p.similarity * 100) }}%</span></div>
          <h3>{{ p.title }}</h3>
          <p class="muted small">{{ p.summary }}</p>
          <p class="small"><b>주문</b> {{ p.orderText }}</p>
          <p class="row small"><span class="badge ink">AI {{ rulingLabel(p.ruling) }}</span><span class="badge">민심 {{ rulingLabel(p.juryResult) }}</span></p>
        </RouterLink>
      </template>
    </section>

    <section v-else-if="tab === 'laws'" class="stack">
      <p class="info-box">국가법령정보센터(법제처 Open API)에서 모은 생활 분쟁 관련 현행 조문을 찾습니다. 키워드(TF-IDF)와 의미(임베딩) 검색을 합쳐(RRF) 일상어로 물어도 맞는 조문이 나오도록 했습니다. AI 판사 · 변호사도 이 검색 결과만 인용합니다.</p>
      <form class="card row" @submit.prevent="searchLaws">
        <input v-model="lawQ" class="input spacer" placeholder="예) 윗집 발망치 소리 때문에 잠을 못 자요" />
        <button class="btn primary">검색</button>
      </form>
      <p v-if="lawError" class="error">{{ lawError }}</p>
      <template v-if="lawResult">
        <p class="muted small">검색 방식 {{ lawResult.mode }} · 출처 {{ lawResult.source }}</p>
        <div v-if="lawResult.items.length" class="card"><LawList :laws="lawResult.items" /></div>
        <p v-else class="empty">직접 관련된 조문을 찾지 못했습니다. 다른 표현으로 검색해 보세요.</p>
      </template>
    </section>

    <section v-else class="stack">
      <p class="info-box">매주 월요일 06:00 Spring Batch 가 지난주 선고된 사건 중 화제의 판결 5건을 골라 판례집 PDF 를 만듭니다.</p>
      <div v-if="reports.length" class="grid grid-3">
        <div v-for="(r, i) in reports" :key="r.reportId" v-reveal="i" class="card stack-sm">
          <p class="muted small">선고 기간 {{ formatDate(r.weekStart) }} 주</p>
          <h3>주간 판례집 · 사건 {{ r.caseCount }}건</h3>
          <p class="small pre">{{ r.overview }}</p>
          <p class="row small"><span :class="['badge', r.aiUsed ? 'green' : 'gray']">{{ r.aiUsed ? 'AI 요약' : '규칙 기반 요약' }}</span><span class="muted">발행 {{ formatDate(r.createdAt, true) }}</span></p>
          <a :href="`/api/reports/weekly/${r.reportId}/pdf`" target="_blank" rel="noopener" class="btn seal">PDF 열기</a>
        </div>
      </div>
      <p v-else class="empty">아직 발행된 판례집이 없습니다.</p>
    </section>
  </div>
</template>

<script setup>
/**
 * 관광지 뉴스 (F106)
 * 서버가 크롤링해 DB 에 저장한 관광지 관련 기사를 지역별로 보여 줌. 관리자는 새로 수집할 수 있음.
 * 고른 지역은 주소(?region=부산)에 남겨서 새로고침 · 뒤로가기에도 유지
 */
import { computed, ref, watch } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import { collectNews, fetchNews } from '@/api/news'
import { useAuthStore } from '@/stores/auth'
import { useUiStore } from '@/stores/ui'

const route = useRoute()
const router = useRouter()
const auth = useAuthStore()
const ui = useUiStore()

const region = computed(() => (typeof route.query.region === 'string' ? route.query.region : ''))
const data = ref({ regions: [], news: [], lastCollectedAt: '' })
const loading = ref(true)
const error = ref('')
const collecting = ref(false)

const isWebUrl = (url) => /^https?:\/\//.test(url ?? '')

async function load() {
  loading.value = true
  error.value = ''
  try {
    data.value = await fetchNews(region.value)
  } catch (e) {
    error.value = e.message
  } finally {
    loading.value = false
  }
}

function selectRegion(name) {
  router.push({ name: 'news', query: name ? { region: name } : {} })
}

async function collect() {
  collecting.value = true
  try {
    const result = await collectNews()
    ui.notify(result.message, { type: 'success', timeout: 6000 })
    await load()
  } catch (e) {
    ui.notify(e.message, { type: 'danger' })
  } finally {
    collecting.value = false
  }
}

watch(region, load, { immediate: true })
</script>

<template>
  <main class="container py-4">
    <h2 class="page-title">관광지 뉴스</h2>
    <p class="text-center small text-secondary">
      <template v-if="data.lastCollectedAt">{{ data.lastCollectedAt }} 수집 · </template>원문은 각 언론사 사이트에서 열립니다.
    </p>

    <div v-if="auth.isAdmin" class="text-center mb-3">
      <button type="button" class="btn btn-sm btn-outline-secondary" :disabled="collecting" @click="collect">
        {{ collecting ? '수집 중... (최대 1분)' : '뉴스 새로 수집하기 (관리자)' }}
      </button>
    </div>

    <!-- data-region: 지역마다 색 (theme.css), aria-current: 지금 보고 있는 지역 -->
    <div class="d-flex flex-wrap gap-2 justify-content-center mb-4" role="group" aria-label="지역 필터">
      <button type="button" class="btn btn-sm" :class="region ? 'btn-outline-primary' : 'btn-primary'" data-region="전체"
        :aria-current="!region || null" @click="selectRegion('')">전체</button>
      <button v-for="r in data.regions" :key="r" type="button" class="btn btn-sm" :class="r === region ? 'btn-primary' : 'btn-outline-primary'"
        :data-region="r" :aria-current="r === region || null" @click="selectRegion(r)">{{ r }}</button>
    </div>

    <p v-if="error" class="text-danger text-center border rounded p-4">{{ error }}</p>
    <div v-else class="row g-3" :aria-busy="loading">
      <template v-if="loading && data.news.length === 0">
        <div v-for="i in 6" :key="i" class="col-md-6 col-lg-4">
          <div class="card h-100 placeholder-glow"><div class="card-body">
            <span class="placeholder col-3 mb-2"></span><span class="placeholder col-10"></span><span class="placeholder col-8"></span>
          </div></div>
        </div>
      </template>
      <div v-for="n in data.news" :key="n.newsId" class="col-md-6 col-lg-4">
        <article class="card h-100 news-card" :data-region="n.region">
          <div class="card-body d-flex flex-column">
            <span class="badge bg-body-tertiary text-body border align-self-start mb-2">{{ n.region }}</span>
            <h3 class="h6 card-title fw-bold">{{ n.title }}</h3>
            <p class="card-text small text-secondary news-summary">{{ n.summary }}</p>
            <div class="d-flex justify-content-between align-items-center mt-auto small">
              <span class="text-secondary">{{ n.source }} · {{ n.publishDate }}</span>
              <a v-if="isWebUrl(n.url)" :href="n.url" class="stretched-link" target="_blank" rel="noopener">원문 보기</a>
            </div>
          </div>
        </article>
      </div>
      <div v-if="!loading && data.news.length === 0" class="col-12">
        <p class="text-secondary text-center border rounded p-4 mb-0">표시할 뉴스가 없습니다.</p>
      </div>
    </div>
  </main>
</template>

<script setup>
import { onMounted, ref } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import { useCasesStore } from '@/stores/cases'
import CaseCard from '@/components/CaseCard.vue'
import Pagination from '@/components/Pagination.vue'
import { CATEGORIES, STATUS } from '@/utils/format'

const route = useRoute()
const router = useRouter()
const f = ref({
  status: route.query.status || '',
  category: route.query.category || '',
  type: route.query.type || '',
  q: route.query.q || '',
  sort: route.query.sort || 'latest',
  page: Number(route.query.page || 1),
})
const cases = useCasesStore()
const params = () => ({ ...Object.fromEntries(Object.entries(f.value).filter(([, v]) => v !== '')), size: 12 })
// 같은 조건으로 본 적이 있으면 스토어의 목록을 먼저 보여 주고 새로 불러옵니다.
const result = ref(cases.listFor(params()))
const error = ref('')

async function load() {
  try {
    result.value = await cases.fetchList(params())
  } catch (e) {
    error.value = e.message
  }
}
function apply(patch) {
  const next = { ...f.value, page: 1, ...patch }
  router.push({ query: Object.fromEntries(Object.entries(next).filter(([k, v]) => v !== '' && !(k === 'page' && v === 1) && !(k === 'sort' && v === 'latest'))) })
}
onMounted(load)
</script>

<template>
  <div class="container">
    <div class="page-head"><p class="eyebrow">사건</p><h1>사건 목록</h1><p>진행 중인 재판을 방청하고, 심리 중인 사건에 배심원으로 투표하세요.</p></div>

    <form class="card filters" @submit.prevent="apply({ q: f.q })">
      <div class="row">
        <input v-model="f.q" class="input spacer" placeholder="제목 · 요약 검색" />
        <select v-model="f.sort" class="select auto" @change="apply({ sort: f.sort })">
          <option value="latest">최신순</option>
          <option value="popular">인기순 (Wilson)</option>
        </select>
        <button class="btn primary">검색</button>
      </div>
      <div class="row">
        <button type="button" :class="['chip', { active: !f.status }]" @click="apply({ status: '' })">전체</button>
        <button v-for="(s, key) in STATUS" :key="key" type="button" :class="['chip', { active: f.status === key }]" @click="apply({ status: key })">{{ s.label }}</button>
      </div>
      <div class="row">
        <button type="button" :class="['chip', { active: !f.category }]" @click="apply({ category: '' })">모든 분야</button>
        <button v-for="c in CATEGORIES" :key="c" type="button" :class="['chip', { active: f.category === c }]" @click="apply({ category: c })">{{ c }}</button>
        <span class="spacer" />
        <button type="button" :class="['chip', { active: f.type === 'PUBLIC' }]" @click="apply({ type: f.type === 'PUBLIC' ? '' : 'PUBLIC' })">오늘의 사건만</button>
      </div>
    </form>

    <p v-if="error" class="error">{{ error }}</p>
    <template v-if="result">
      <p class="muted small" style="margin: 16px 0 10px">{{ result.total }}건</p>
      <div v-if="result.items.length" class="grid grid-3"><CaseCard v-for="(c, i) in result.items" :key="c.caseId" v-reveal="i" :c="c" /></div>
      <p v-else class="empty">조건에 맞는 사건이 없습니다.</p>
      <Pagination :page="result.page" :size="result.size" :total="result.total" @change="(p) => apply({ page: p })" />
    </template>
  </div>
</template>

<style scoped>
.filters { display: flex; flex-direction: column; gap: 12px; }
.select.auto { width: auto; }
</style>

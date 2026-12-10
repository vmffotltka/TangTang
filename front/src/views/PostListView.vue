<script setup>
import { computed, onMounted, ref } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import http from '@/api/http'
import { useAuthStore } from '@/stores/auth'
import Pagination from '@/components/Pagination.vue'
import { KINDS } from '@/utils/posts'
import { formatDate } from '@/utils/format'

const props = defineProps({ kind: String })
const k = computed(() => KINDS[props.kind])
const auth = useAuthStore()
const route = useRoute()
const router = useRouter()
const q = ref(route.query.q || '')
const status = ref(route.query.status || '')
const page = Number(route.query.page || 1)
const result = ref(null)
const canWrite = computed(() => (k.value.writeAdminOnly ? auth.isAdmin : true))

onMounted(async () => {
  result.value = await http.get(k.value.api, { params: { page, size: 10, q: q.value || undefined, status: status.value || undefined } })
})
function go(patch) {
  router.push({ query: { ...route.query, page: undefined, ...patch } })
}
</script>

<template>
  <div class="container narrow-list">
    <div class="page-head between">
      <div><p class="eyebrow">{{ k.screen }} · {{ k.title }}</p><h1>{{ k.title }}</h1><p>{{ k.desc }}</p></div>
      <RouterLink v-if="canWrite" :to="`${k.path}/new`" class="btn primary">{{ kind === 'qna' ? '질문하기' : '글쓰기' }}</RouterLink>
    </div>

    <form v-if="k.searchable" class="row" style="margin-bottom: 12px" @submit.prevent="go({ q: q || undefined })">
      <input v-model="q" class="input spacer" placeholder="제목 · 내용 검색" /><button class="btn">검색</button>
    </form>
    <div v-if="kind === 'qna'" class="row" style="margin-bottom: 12px">
      <button v-for="(label, key) in { '': '전체', WAITING: '답변 대기', DONE: '답변 완료' }" :key="key" :class="['chip', { active: status === key }]" @click="go({ status: key || undefined })">{{ label }}</button>
    </div>

    <div v-if="result" class="card flat list">
      <RouterLink v-for="p in result.items" :key="p[k.idKey]" :to="`${k.path}/${p[k.idKey]}`" class="item">
        <div class="row">
          <span v-if="p.pinned" class="badge red">고정</span>
          <span v-if="kind === 'qna'" :class="['badge', p.status === 'DONE' ? 'green' : 'amber']">{{ p.status === 'DONE' ? '답변 완료' : '답변 대기' }}</span>
          <b :class="{ muted: p.blinded }">{{ p.blinded ? '신고로 가려진 글입니다.' : p.title }}</b>
          <span v-if="p.commentCount" class="side-d small">[{{ p.commentCount }}]</span>
        </div>
        <p class="muted small">{{ p.nickname || '탈퇴한 회원' }} · {{ formatDate(p.createdAt) }}<template v-if="p.viewCount !== undefined"> · 조회 {{ p.viewCount }}</template></p>
      </RouterLink>
      <p v-if="!result.items.length" class="empty">글이 없습니다.</p>
    </div>
    <Pagination v-if="result" :page="result.page" :size="result.size" :total="result.total" @change="(p) => go({ page: p })" />
  </div>
</template>

<style scoped>
.narrow-list { max-width: 880px; }
.list { padding: 0; }
.item { display: block; padding: 14px 18px; border-bottom: 1px solid var(--line); }
.item:last-child { border-bottom: 0; }
.item:hover { background: var(--paper); }
</style>

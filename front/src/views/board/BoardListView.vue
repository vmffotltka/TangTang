<script setup>
import { computed, ref, watch } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import { listArticles } from '@/api/boards'
import { useAuthStore } from '@/stores/auth'
import { useUiStore } from '@/stores/ui'
import PageNav from '@/components/common/PageNav.vue'
import { boardInfo, toDate } from '@/utils/boards'

const route = useRoute()
const router = useRouter()
const auth = useAuthStore()
const ui = useUiStore()

const type = computed(() => route.params.type)
const info = computed(() => boardInfo(type.value))
const isQna = computed(() => type.value === 'qna')

// 검색 조건 · 페이지는 URL 에 두어 뒤로 가기 · 새로고침해도 같은 목록
const search = ref({ key: 'title', word: '' })
const page = ref(null)
const canWrite = ref(false)
const loading = ref(false)
const error = ref('')

async function load() {
  if (route.name !== 'board-list') return // 다른 화면으로 넘어가는 중
  const { key = 'title', word = '', page: p = '1' } = route.query
  search.value = { key, word }
  loading.value = true
  error.value = ''
  try {
    const data = await listArticles({ type: type.value, key, word, page: Number(p) || 1 })
    page.value = data.page
    canWrite.value = data.canWrite
  } catch (e) {
    error.value = e.message
  } finally {
    loading.value = false
  }
}

watch(() => [route.params.type, route.query, auth.isLoggedIn], load, { immediate: true, deep: true })
watch(info, (value) => (document.title = `EnjoyTrip - ${value.title}`), { immediate: true })

function submitSearch() {
  const word = search.value.word.trim()
  router.push({ query: word ? { key: search.value.key, word } : {} })
}

function goPage(p) {
  router.push({ query: { ...route.query, page: p } })
}

// 여행정보공유 · QnA 는 로그인하면 쓸 수 있으므로, 비로그인이면 로그인 후 글쓰기로
const showWrite = computed(() => canWrite.value || (!auth.isLoggedIn && type.value !== 'notice'))
function write() {
  const to = { name: 'board-write', params: { type: type.value } }
  if (auth.isLoggedIn) router.push(to)
  else ui.openAuth('login', { redirect: router.resolve(to).fullPath })
}
</script>

<template>
  <main class="container py-4">
    <h2 class="page-title">{{ info.title }}</h2>
    <p class="text-center text-secondary small mb-4">{{ info.desc }}</p>

    <div class="d-flex flex-wrap gap-2 justify-content-between mb-3">
      <button v-if="showWrite" type="button" class="btn btn-outline-primary" @click="write">{{ info.writeLabel }}</button>
      <span v-else></span>
      <form class="d-flex gap-2" role="search" @submit.prevent="submitSearch">
        <label for="search-key" class="visually-hidden">검색 조건</label>
        <select id="search-key" v-model="search.key" class="form-select w-auto">
          <option value="title">제목</option>
          <option value="writer">작성자</option>
        </select>
        <input v-model="search.word" type="search" class="form-control" placeholder="검색어" aria-label="검색어" maxlength="50" />
        <button type="submit" class="btn btn-dark text-nowrap">검색</button>
      </form>
    </div>

    <div v-if="error" class="alert alert-danger">{{ error }}</div>

    <div class="table-responsive">
      <table class="table table-hover text-center align-middle board-table" :aria-busy="loading">
        <thead>
          <tr>
            <th scope="col" style="width: 5rem">글번호</th>
            <th v-if="isQna" scope="col" style="width: 6.5rem">답변</th>
            <th scope="col">제목</th>
            <th scope="col" style="width: 8rem">작성자</th>
            <th scope="col" class="d-none d-md-table-cell" style="width: 5rem">조회수</th>
            <th scope="col" class="d-none d-md-table-cell" style="width: 8rem">작성일</th>
          </tr>
        </thead>
        <tbody>
          <tr v-for="a in page?.list ?? []" :key="a.articleNo">
            <td>{{ a.articleNo }}</td>
            <td v-if="isQna">
              <span class="qna-status" :class="a.answered ? 'is-answered' : 'is-waiting'">{{ a.answered ? '답변 완료' : '답변 대기' }}</span>
            </td>
            <td class="text-start">
              <RouterLink :to="{ name: 'board-detail', params: { type, no: a.articleNo } }" class="link-body-emphasis text-decoration-none">
                <span v-if="a.secret" class="secret-mark" title="비밀글" aria-label="비밀글">🔒</span>{{ a.subject }}
              </RouterLink>
              <span v-if="a.commentCount > 0" class="text-primary small fw-semibold ms-1" :title="`댓글 ${a.commentCount}개`">[{{ a.commentCount }}]</span>
            </td>
            <td>{{ a.memberName }}</td>
            <td class="d-none d-md-table-cell">{{ a.hit }}</td>
            <td class="d-none d-md-table-cell">{{ toDate(a.registerTime) }}</td>
          </tr>
          <tr v-if="page && page.list.length === 0">
            <td :colspan="isQna ? 6 : 5" class="text-secondary py-5">{{ search.word ? '검색 결과가 없습니다.' : '등록된 글이 없습니다.' }}</td>
          </tr>
          <tr v-if="!page && loading">
            <td :colspan="isQna ? 6 : 5" class="text-secondary py-5">불러오는 중...</td>
          </tr>
        </tbody>
      </table>
    </div>

    <PageNav v-if="page" :page="page" @go="goPage" />
  </main>
</template>

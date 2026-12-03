<script setup>
import { computed, onMounted, reactive, ref } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import { getArticle, modifyArticle, writeArticle } from '@/api/boards'
import { useAuthStore } from '@/stores/auth'
import { useUiStore } from '@/stores/ui'
import { boardInfo } from '@/utils/boards'

// 글쓰기 · 글수정 (/board/:type/write, /board/:type/:no/edit)
const route = useRoute()
const router = useRouter()
const auth = useAuthStore()
const ui = useUiStore()

const type = computed(() => route.params.type)
const no = computed(() => (route.params.no ? Number(route.params.no) : null))
const isEdit = computed(() => no.value !== null)
const info = computed(() => boardInfo(type.value))
const isQna = computed(() => type.value === 'qna')

const form = reactive({ subject: '', content: '', secret: false })
const error = ref('')
const saving = ref(false)
const ready = ref(false)

onMounted(async () => {
  document.title = `EnjoyTrip - ${info.value.title} ${isEdit.value ? '수정' : '글쓰기'}`
  if (!isEdit.value) {
    if (type.value === 'notice' && !auth.isAdmin) {
      ui.notify('공지사항은 관리자만 작성할 수 있습니다.', { type: 'danger' })
      router.replace({ name: 'board-list', params: { type: 'notice' } })
      return
    }
    ready.value = true
    return
  }
  try {
    const view = await getArticle(no.value, { countHit: false })
    if (!view.canModify) {
      ui.notify('작성자만 수정할 수 있습니다.', { type: 'danger' })
      router.replace({ name: 'board-detail', params: { type: type.value, no: no.value } })
      return
    }
    Object.assign(form, { subject: view.article.subject, content: view.article.content, secret: view.article.secret })
    ready.value = true
  } catch (e) {
    ui.notify(e.message, { type: 'danger' })
    router.replace({ name: 'board-list', params: { type: type.value } })
  }
})

async function submit() {
  error.value = ''
  if (!form.subject.trim() || !form.content.trim()) {
    error.value = '제목과 내용을 입력하세요.'
    return
  }
  saving.value = true
  const body = { type: type.value, subject: form.subject, content: form.content, secret: isQna.value && form.secret }
  try {
    const { articleNo } = isEdit.value ? await modifyArticle(no.value, body) : await writeArticle(body)
    ui.notify(isEdit.value ? '수정되었습니다.' : '등록되었습니다.', { type: 'success' })
    router.push({ name: 'board-detail', params: { type: type.value, no: articleNo } })
  } catch (e) {
    error.value = e.message
  } finally {
    saving.value = false
  }
}

function cancel() {
  router.back()
}
</script>

<template>
  <main class="container py-4" style="max-width: 800px">
    <h2 class="page-title">{{ info.title }} {{ isEdit ? '수정' : (isQna ? '질문하기' : '글쓰기') }}</h2>

    <form v-if="ready" novalidate @submit.prevent="submit">
      <div class="mb-3">
        <label for="writer" class="form-label">작성자</label>
        <input id="writer" type="text" class="form-control" :value="`${auth.user.name} (${auth.user.id})`" readonly />
      </div>
      <div class="mb-3">
        <label for="subject" class="form-label">제목</label>
        <input id="subject" v-model="form.subject" type="text" class="form-control" maxlength="100"
          :placeholder="isQna ? '무엇이 궁금하신가요?' : '제목을 입력하세요'" />
      </div>
      <div class="mb-3">
        <label for="content" class="form-label">내용</label>
        <textarea id="content" v-model="form.content" class="form-control" rows="12" maxlength="10000"
          :placeholder="isQna ? '질문 내용을 자세히 적어 주시면 더 정확하게 답변해 드릴 수 있어요.' : '내용을 입력하세요'"></textarea>
        <div class="form-text text-end">{{ form.content.length.toLocaleString() }} / 10,000자</div>
      </div>
      <div v-if="isQna" class="form-check mb-3">
        <input id="secret" v-model="form.secret" class="form-check-input" type="checkbox" />
        <label class="form-check-label" for="secret">비밀글 <span class="text-secondary small">(나와 관리자만 볼 수 있어요)</span></label>
      </div>
      <div v-if="error" class="alert alert-danger py-2" role="alert">{{ error }}</div>
      <div class="d-flex gap-2 justify-content-center">
        <button type="submit" class="btn btn-primary" :disabled="saving">{{ isEdit ? '수정' : '등록' }}</button>
        <button type="button" class="btn btn-outline-secondary" @click="cancel">취소</button>
      </div>
    </form>
    <p v-else class="text-center text-secondary py-5">불러오는 중...</p>
  </main>
</template>

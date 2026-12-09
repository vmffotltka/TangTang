<script setup>
import { computed, ref, watch } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import { deleteAnswer, deleteArticle, deleteComment, getArticle, saveAnswer, writeComment } from '@/api/boards'
import { useAuthStore } from '@/stores/auth'
import { useUiStore } from '@/stores/ui'
import { boardInfo } from '@/utils/boards'

const route = useRoute()
const router = useRouter()
const auth = useAuthStore()
const ui = useUiStore()

const type = computed(() => route.params.type)
const no = computed(() => Number(route.params.no))
const info = computed(() => boardInfo(type.value))

const view = ref(null) // { article, comments, answer, canModify, canDelete, canComment, canAnswer }
const error = ref(null) // { status, message }
const article = computed(() => view.value?.article)

async function load({ countHit = true } = {}) {
  if (route.name !== 'board-detail') return
  error.value = null
  try {
    view.value = await getArticle(no.value, { countHit })
    // 주소의 게시판 종류가 글과 다르면 맞는 주소로 (예: /board/board/31 → /board/qna/31)
    if (view.value.article.boardType !== type.value) {
      router.replace({ name: 'board-detail', params: { type: view.value.article.boardType, no: no.value } })
    }
    document.title = `EnjoyTrip - ${view.value.article.subject}`
  } catch (e) {
    view.value = null
    error.value = { status: e.status, message: e.message }
  }
}

watch(() => route.params.no, () => load(), { immediate: true })
// 로그인 · 로그아웃하면 버튼 권한이 바뀌므로 다시 (조회수는 올리지 않음)
watch(() => auth.isLoggedIn, () => load({ countHit: false }))

async function removeArticle() {
  if (!confirm('이 글을 삭제할까요? 삭제하면 되돌릴 수 없어요.')) return
  try {
    await deleteArticle(no.value)
    ui.notify('삭제되었습니다.')
    router.push({ name: 'board-list', params: { type: type.value } })
  } catch (e) {
    ui.notify(e.message, { type: 'danger' })
  }
}

/* ---------- 댓글 (여행정보공유) ---------- */
const commentText = ref('')
const commentSending = ref(false)

async function addComment() {
  const text = commentText.value.trim()
  if (!text) return
  commentSending.value = true
  try {
    view.value.comments = await writeComment(no.value, text)
    commentText.value = ''
  } catch (e) {
    ui.notify(e.message, { type: 'danger' })
  } finally {
    commentSending.value = false
  }
}

async function removeComment(commentId) {
  if (!confirm('댓글을 삭제할까요?')) return
  try {
    view.value.comments = await deleteComment(commentId)
    ui.notify('댓글을 삭제했습니다.')
  } catch (e) {
    ui.notify(e.message, { type: 'danger' })
  }
}

const canDeleteComment = (c) => auth.isLoggedIn && (auth.user.id === c.memberId || auth.isAdmin)

/* ---------- QnA 답변 (관리자) ---------- */
const answerEditing = ref(false)
const answerText = ref('')
const answerSending = ref(false)

function startAnswer() {
  answerText.value = view.value.answer?.content ?? ''
  answerEditing.value = true
}

async function submitAnswer() {
  if (!answerText.value.trim()) {
    ui.notify('답변 내용을 입력하세요.', { type: 'danger' })
    return
  }
  answerSending.value = true
  try {
    const isNew = !view.value.answer
    view.value.answer = await saveAnswer(no.value, answerText.value)
    view.value.article.answered = true
    answerEditing.value = false
    ui.notify(isNew ? '답변을 등록했습니다.' : '답변을 수정했습니다.', { type: 'success' })
  } catch (e) {
    ui.notify(e.message, { type: 'danger' })
  } finally {
    answerSending.value = false
  }
}

async function removeAnswer() {
  if (!confirm('답변을 삭제할까요? 질문은 다시 답변 대기 상태가 됩니다.')) return
  try {
    await deleteAnswer(no.value)
    view.value.answer = null
    view.value.article.answered = false
    ui.notify('답변을 삭제했습니다.')
  } catch (e) {
    ui.notify(e.message, { type: 'danger' })
  }
}

const isModified = computed(() => article.value && article.value.updateTime !== article.value.registerTime)
</script>

<template>
  <main class="container py-4" style="max-width: 800px">
    <h2 class="page-title">{{ info.title }}</h2>

    <!-- 없는 글 · 비밀글 · 오류 -->
    <div v-if="error" class="board-blocked text-center py-5">
      <p class="fs-5 mb-2">{{ error.status === 403 || error.status === 401 ? '🔒' : '' }} {{ error.message }}</p>
      <div class="d-flex gap-2 justify-content-center mt-3">
        <RouterLink :to="{ name: 'board-list', params: { type } }" class="btn btn-outline-primary">글목록</RouterLink>
        <button v-if="error.status === 401" type="button" class="btn btn-primary" @click="ui.openAuth('login')">로그인</button>
      </div>
    </div>

    <template v-else-if="article">
      <article>
        <div class="d-flex align-items-center gap-2 mb-2">
          <span v-if="article.qna" class="qna-status" :class="article.answered ? 'is-answered' : 'is-waiting'">
            {{ article.answered ? '답변 완료' : '답변 대기' }}
          </span>
          <span v-if="article.secret" class="badge bg-body-tertiary text-body border">🔒 비밀글</span>
        </div>
        <h3 class="h4 fw-bold">{{ article.subject }}</h3>
        <div class="d-flex flex-wrap gap-3 small text-secondary border-bottom pb-2 mb-3">
          <span>작성자 {{ article.memberName }} ({{ article.memberId }})</span>
          <span>작성일 {{ article.registerTimeText }}</span>
          <span v-if="isModified">수정일 {{ article.updateTimeText }}</span>
          <span>조회수 {{ article.hit }}</span>
        </div>
        <div class="article-content">{{ article.content }}</div>
      </article>

      <div class="d-flex gap-2 justify-content-end mt-4">
        <RouterLink :to="{ name: 'board-list', params: { type } }" class="btn btn-outline-primary">글목록</RouterLink>
        <RouterLink v-if="view.canModify" :to="{ name: 'board-edit', params: { type, no } }" class="btn btn-outline-success">글수정</RouterLink>
        <button v-if="view.canDelete" type="button" class="btn btn-outline-danger" @click="removeArticle">글삭제</button>
      </div>

      <!-- QnA 답변 -->
      <section v-if="article.qna" class="qna-answer mt-5" aria-labelledby="answer-title">
        <h3 id="answer-title" class="h6 fw-bold border-bottom pb-2">관리자 답변</h3>

        <div v-if="view.answer && !answerEditing" class="qna-answer-card">
          <div class="d-flex justify-content-between align-items-center gap-2 small mb-2">
            <span><strong>{{ view.answer.memberName }}</strong> <span class="text-secondary">· {{ view.answer.updateTimeText }}</span></span>
            <span v-if="view.canAnswer" class="d-flex gap-2">
              <button type="button" class="btn btn-link btn-sm p-0" @click="startAnswer">수정</button>
              <button type="button" class="btn btn-link btn-sm text-danger p-0" @click="removeAnswer">삭제</button>
            </span>
          </div>
          <div class="article-content mb-0">{{ view.answer.content }}</div>
        </div>

        <form v-else-if="view.canAnswer && (answerEditing || !view.answer)" class="qna-answer-form" @submit.prevent="submitAnswer">
          <label for="answer-content" class="form-label small fw-semibold">{{ view.answer ? '답변 수정' : '답변 작성' }}</label>
          <textarea id="answer-content" v-model="answerText" class="form-control mb-2" rows="5" maxlength="5000"
            placeholder="질문에 대한 답변을 입력하세요 (5,000자 이하)"></textarea>
          <div class="d-flex gap-2 justify-content-end">
            <button v-if="answerEditing" type="button" class="btn btn-outline-secondary" @click="answerEditing = false">취소</button>
            <button type="submit" class="btn btn-primary" :disabled="answerSending">{{ view.answer ? '답변 수정' : '답변 등록' }}</button>
          </div>
        </form>

        <p v-else class="small text-secondary border rounded p-3 text-center mb-0">아직 답변이 없어요. 관리자가 확인 후 답변해 드릴게요.</p>
      </section>

      <!-- 댓글 (여행정보공유) -->
      <section v-if="article.boardType === 'board'" id="comments" class="mt-5" aria-labelledby="comments-title">
        <h3 id="comments-title" class="h6 fw-bold border-bottom pb-2">댓글 <span class="text-primary">{{ view.comments.length }}</span></h3>
        <ul class="list-unstyled mb-3">
          <li v-for="c in view.comments" :key="c.commentId" class="comment-item border-bottom py-2">
            <div class="d-flex justify-content-between align-items-center gap-2 small">
              <span><strong>{{ c.memberName }}</strong> <span class="text-secondary">({{ c.memberId }}) · {{ c.registerTimeText }}</span></span>
              <button v-if="canDeleteComment(c)" type="button" class="btn btn-link btn-sm text-danger p-0" @click="removeComment(c.commentId)">삭제</button>
            </div>
            <p class="comment-content mb-0 mt-1">{{ c.content }}</p>
          </li>
          <li v-if="view.comments.length === 0" class="text-secondary small py-3 text-center">첫 댓글을 남겨 보세요.</li>
        </ul>
        <form v-if="view.canComment" class="d-flex gap-2 align-items-start" @submit.prevent="addComment">
          <label for="comment-content" class="visually-hidden">댓글 내용</label>
          <textarea id="comment-content" v-model="commentText" class="form-control" rows="2" maxlength="500"
            placeholder="댓글을 입력하세요 (500자 이하)" required></textarea>
          <button type="submit" class="btn btn-primary text-nowrap" :disabled="commentSending">등록</button>
        </form>
        <p v-else class="small text-secondary border rounded p-3 text-center mb-0">
          로그인하면 댓글을 남길 수 있어요.
          <button type="button" class="btn btn-sm btn-primary ms-2" @click="ui.openAuth('login')">로그인</button>
        </p>
      </section>
    </template>

    <p v-else class="text-center text-secondary py-5">불러오는 중...</p>
  </main>
</template>

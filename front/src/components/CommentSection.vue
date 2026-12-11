<script setup>
import { onMounted, ref } from 'vue'
import http from '@/api/http'
import { useAuthStore } from '@/stores/auth'
import { timeAgo } from '@/utils/format'

/** 댓글 - 사건 방청석(CASE) · 자유게시판(BOARD) 공용 (F20). 신고(F26) 포함 */
const props = defineProps({ targetType: String, targetId: [Number, String], title: { type: String, default: '댓글' } })
const auth = useAuthStore()
const comments = ref([])
const content = ref('')
const error = ref('')
const busy = ref(false)

async function load() {
  comments.value = await http.get('/comments', { params: { targetType: props.targetType, targetId: props.targetId } })
}
async function write() {
  if (!content.value.trim()) return
  busy.value = true
  error.value = ''
  try {
    await http.post('/comments', { targetType: props.targetType, targetId: Number(props.targetId), content: content.value })
    content.value = ''
    await load()
  } catch (e) {
    error.value = e.message
  } finally {
    busy.value = false
  }
}
// 댓글 수정 (F1312) - 작성자만
const editing = ref(null)
const editText = ref('')
function startEdit(cm) {
  editing.value = cm.commentId
  editText.value = cm.content
}
async function saveEdit(id) {
  if (!editText.value.trim()) return
  try {
    await http.put(`/comments/${id}`, { content: editText.value })
    editing.value = null
    await load()
  } catch (e) {
    error.value = e.message
  }
}
async function remove(id) {
  if (!confirm('댓글을 삭제할까요?')) return
  await http.delete(`/comments/${id}`)
  await load()
}
async function report(id) {
  const reason = prompt('신고 사유를 적어 주세요.')
  if (!reason) return
  try {
    await http.post('/reports', { targetType: 'COMMENT', targetId: id, reason })
    alert('신고가 접수되었습니다.')
  } catch (e) {
    alert(e.message)
  }
}
onMounted(load)
</script>

<template>
  <section class="stack-sm">
    <h3>{{ title }} <span class="muted small">{{ comments.length }}</span></h3>
    <form v-if="auth.loggedIn" class="row" @submit.prevent="write">
      <input v-model="content" class="input spacer" maxlength="500" placeholder="한마디 남기기 (개인정보는 자동으로 가려집니다)" />
      <button class="btn primary" :disabled="busy">등록</button>
    </form>
    <p v-else class="muted small"><RouterLink :to="{ name: 'login', query: { redirect: $route.fullPath } }" class="side-p">로그인</RouterLink> 후 댓글을 남길 수 있습니다.</p>
    <p v-if="error" class="error">{{ error }}</p>
    <ul class="list">
      <li v-for="c in comments" :key="c.commentId">
        <div class="between small">
          <b>{{ c.nickname || '탈퇴한 회원' }}</b>
          <span class="row muted">
            {{ timeAgo(c.createdAt) }}
            <button v-if="auth.member?.memberId === c.memberId && !c.blinded && editing !== c.commentId" class="btn ghost sm" @click="startEdit(c)">수정</button>
            <button v-if="auth.member?.memberId === c.memberId || auth.isAdmin" class="btn ghost sm" @click="remove(c.commentId)">삭제</button>
            <button v-else-if="auth.loggedIn" class="btn ghost sm" @click="report(c.commentId)">신고</button>
          </span>
        </div>
        <form v-if="editing === c.commentId" class="row" @submit.prevent="saveEdit(c.commentId)">
          <input v-model="editText" class="input spacer" maxlength="500" />
          <button class="btn primary sm">저장</button>
          <button type="button" class="btn ghost sm" @click="editing = null">취소</button>
        </form>
        <p v-else :class="{ muted: c.blinded }">{{ c.blinded ? '신고로 가려진 댓글입니다.' : c.content }}</p>
      </li>
      <li v-if="!comments.length" class="muted small">아직 댓글이 없습니다.</li>
    </ul>
  </section>
</template>

<style scoped>
.list { list-style: none; margin: 0; padding: 0; }
.list li { padding: 10px 0; border-bottom: 1px solid var(--line); }
</style>

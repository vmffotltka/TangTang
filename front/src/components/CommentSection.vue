<script setup>
import { onMounted, ref } from "vue";
import http from "@/api/http";
import { useAuthStore } from "@/stores/auth";
import { timeAgo } from "@/utils/format";
import AppButton from "./ui/AppButton.vue";
import AppDialog from "./ui/AppDialog.vue";
import AsyncState from "./ui/AsyncState.vue";
import ReportDialog from "./ReportDialog.vue";
const props = defineProps({
  targetType: String,
  targetId: [Number, String],
  title: { type: String, default: "댓글" },
});
const auth = useAuthStore(),
  comments = ref([]),
  content = ref(""),
  error = ref(""),
  busy = ref(false),
  loading = ref(true),
  removeOpen = ref(false),
  removeId = ref(null),
  reportOpen = ref(false),
  reportId = ref(null),
  notice = ref("");
async function load() {
  error.value = "";
  try {
    comments.value = await http.get("/comments", {
      params: { targetType: props.targetType, targetId: props.targetId },
    });
  } catch (e) {
    error.value = e.message;
  } finally {
    loading.value = false;
  }
}
async function write() {
  if (busy.value || !content.value.trim()) return;
  busy.value = true;
  error.value = "";
  try {
    await http.post("/comments", {
      targetType: props.targetType,
      targetId: Number(props.targetId),
      content: content.value.trim(),
    });
    content.value = "";
    await load();
  } catch (e) {
    error.value = e.message;
  } finally {
    busy.value = false;
  }
}
const editing = ref(null),
  editText = ref("");
function startEdit(comment) {
  editing.value = comment.commentId;
  editText.value = comment.content;
}
async function saveEdit(id) {
  if (busy.value || !editText.value.trim()) return;
  busy.value = true;
  error.value = "";
  try {
    await http.put(`/comments/${id}`, { content: editText.value.trim() });
    editing.value = null;
    await load();
  } catch (e) {
    error.value = e.message;
  } finally {
    busy.value = false;
  }
}
async function remove() {
  if (busy.value) return;
  busy.value = true;
  error.value = "";
  try {
    await http.delete(`/comments/${removeId.value}`);
    removeOpen.value = false;
    await load();
  } catch (e) {
    error.value = e.message;
    removeOpen.value = false;
  } finally {
    busy.value = false;
  }
}
onMounted(load);
</script>
<template>
  <section class="comments">
    <header>
      <h3>{{ title }}</h3>
      <span>{{ comments.length }}</span>
    </header>
    <form v-if="auth.loggedIn" class="comment-composer" @submit.prevent="write">
      <label class="sr-only" :for="`comment-${targetType}-${targetId}`"
        >의견 작성</label
      ><textarea
        :id="`comment-${targetType}-${targetId}`"
        v-model="content"
        rows="2"
        maxlength="500"
        placeholder="서로의 생각을 존중하며 의견을 남겨주세요."
      />
      <footer>
        <span>{{ content.length }} / 500</span
        ><AppButton
          type="submit"
          size="sm"
          :loading="busy"
          :disabled="!content.trim()"
          >등록</AppButton
        >
      </footer>
    </form>
    <p v-else class="comment-login">
      <RouterLink :to="{ name: 'login', query: { redirect: $route.fullPath } }"
        >로그인</RouterLink
      >하고 생각을 나눠보세요.
    </p>
    <p v-if="notice" class="info-box" role="status">{{ notice }}</p>
    <AsyncState :loading="loading" :error="error" retry @retry="load"
      ><ul class="comment-list">
        <li v-for="comment in comments" :key="comment.commentId">
          <header>
            <span class="comment-avatar">{{
              (comment.nickname || "익명").slice(0, 1)
            }}</span><b>{{ comment.nickname || "탈퇴한 회원" }}</b
            ><time>{{ timeAgo(comment.createdAt) }}</time
            ><AppButton
              v-if="
                auth.member?.memberId === comment.memberId &&
                !comment.blinded &&
                editing !== comment.commentId
              "
              variant="ghost"
              size="sm"
              @click="startEdit(comment)"
              >수정</AppButton
            ><AppButton
              v-if="auth.member?.memberId === comment.memberId || auth.isAdmin"
              variant="ghost"
              size="sm"
              @click="
                removeId = comment.commentId;
                removeOpen = true;
              "
              >삭제</AppButton
            ><AppButton
              v-else-if="auth.loggedIn"
              variant="ghost"
              size="sm"
              @click="
                reportId = comment.commentId;
                reportOpen = true;
              "
              >신고</AppButton
            >
          </header>
          <form
            v-if="editing === comment.commentId"
            class="stack-sm"
            @submit.prevent="saveEdit(comment.commentId)"
          >
            <label class="field"
              ><span>댓글 수정</span
              ><textarea v-model="editText" class="textarea" maxlength="500" />
            </label>
            <div class="row">
              <AppButton type="submit" :loading="busy" size="sm">저장</AppButton
              ><AppButton variant="ghost" size="sm" @click="editing = null"
                >취소</AppButton
              >
            </div>
          </form>
          <p v-else :class="['pre', { muted: comment.blinded }]">
            {{
              comment.blinded ? "신고로 가려진 댓글입니다." : comment.content
            }}
          </p>
        </li>
        <li v-if="!comments.length" class="comment-empty">
          첫 번째 의견을 남겨주세요.
        </li>
      </ul></AsyncState
    ><AppDialog
      v-model="removeOpen"
      title="댓글을 삭제할까요?"
      confirm-label="삭제"
      :busy="busy"
      @confirm="remove"
      ><p>삭제한 댓글은 되돌릴 수 없습니다.</p></AppDialog
    ><ReportDialog
      v-model="reportOpen"
      target-type="COMMENT"
      :target-id="reportId"
      @submitted="notice = '신고가 접수되었습니다.'"
    />
  </section>
</template>
<style scoped>
.comments > header {
  display: flex;
  align-items: center;
  gap: 9px;
  margin-bottom: 23px;
}
.comments h3 {
  font-family: var(--serif);
  font-size: 1.15rem;
}
.comments > header > span {
  font-size: 0.77rem;
  color: var(--muted);
}
.comment-composer {
  border: 1px solid var(--line);
  border-radius: 5px;
  overflow: hidden;
}
.comment-composer:focus-within {
  border-color: var(--metal-line);
}
.comment-composer textarea {
  border: 0;
  outline: 0;
  width: 100%;
  resize: vertical;
  min-height: 76px;
  padding: 16px;
  background: transparent;
  font: inherit;
  font-size: 0.82rem;
}
.comment-composer footer {
  display: flex;
  justify-content: space-between;
  align-items: center;
  padding: 10px 14px;
  background: var(--paper);
  font-size: 0.66rem;
  color: var(--muted);
}
.comment-login {
  padding: 21px;
  background: var(--paper);
  border-radius: 4px;
  font-size: 0.8rem;
  color: var(--muted);
}
.comment-login a {
  color: var(--green);
  text-decoration: underline;
  text-underline-offset: 3px;
}
.comment-list {
  padding: 0;
  margin: 14px 0 0;
  list-style: none;
}
.comment-list > li {
  padding: 22px 0;
  border-bottom: 1px solid var(--line);
}
.comment-list > li:last-child {
  border: 0;
}
.comment-list header {
  display: flex;
  align-items: center;
  gap: 10px;
  font-size: 0.77rem;
}
.comment-avatar {
  width: 28px;
  height: 28px;
  display: grid;
  place-items: center;
  border-radius: 50%;
  background: var(--metal-surface);
  color: var(--muted);
  font-size: 0.65rem;
}
.comment-list time {
  font-size: 0.66rem;
  color: var(--muted);
  margin-left: auto;
}
.comment-list .btn {
  padding: 4px 5px;
  font-size: 0.67rem;
  min-height: 26px;
}
.comment-list li > p {
  padding-left: 38px;
  font-size: 0.83rem;
  line-height: 1.8;
  margin-top: 11px;
}
.comment-empty {
  text-align: center;
  font-size: 0.78rem;
  color: var(--muted);
}
</style>

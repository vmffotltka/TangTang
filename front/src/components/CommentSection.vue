<script setup>
import {
  computed,
  nextTick,
  onBeforeUnmount,
  onMounted,
  ref,
  watch,
} from "vue";
import http from "@/api/http";
import { watchComments } from "@/api/live";
import { useAuthStore } from "@/stores/auth";
import { timeAgo } from "@/utils/format";
import AppButton from "./ui/AppButton.vue";
import AppDialog from "./ui/AppDialog.vue";
import AsyncState from "./ui/AsyncState.vue";
import ReportDialog from "./ReportDialog.vue";
import JuryTier from "./court/JuryTier.vue";
const props = defineProps({
  discussion: Boolean,
  guestEntry: Boolean,
  joinGuest: Function,
  opinions: { type: Array, default: () => [] },
  joining: Boolean,
  live: Boolean,
  publicStream: Boolean,
  targetType: String,
  targetId: [Number, String],
  title: { type: String, default: "댓글" },
  /** 0이면 전부, 아니면 선택한 정렬 순서의 첫 댓글부터 표시 */
  limit: { type: Number, default: 0 },
  /** 입력칸을 한 줄로 시작해서 쓰는 만큼 늘어나게 (판결 페이지처럼 아래가 긴 화면) */
  compact: Boolean,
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
const list = ref(null),
  unread = ref(false);
const order = ref("latest");
const postedAt = (item) => item.createdAtMillis ?? Date.parse(item.createdAt);
const messages = computed(() => {
  const rows = props.discussion
    ? [...comments.value, ...props.opinions]
    : [...comments.value];
  rows.sort(
    (a, b) =>
      postedAt(b) - postedAt(a) ||
      (b.commentId ?? b.voteId) - (a.commentId ?? a.voteId),
  );
  return order.value === "oldest" ? rows.reverse() : rows;
});
const expanded = ref(false);
const hidden = computed(() =>
  props.limit && !expanded.value
    ? Math.max(0, messages.value.length - props.limit)
    : 0,
);
const shown = computed(() =>
  hidden.value ? messages.value.slice(0, props.limit) : messages.value,
);
watch(messages, async (rows, previous) => {
  const el = list.value;
  if (!props.discussion || !el || atTop()) return;
  // 새 글이 위에 붙어도 읽고 있던 첫 번째 줄은 같은 위치에 둡니다.
  const top = el.getBoundingClientRect().top;
  const anchor = Array.from(el.children).find(
    (item) => item.getBoundingClientRect().bottom > top,
  );
  const offset = anchor?.offsetTop;
  await nextTick();
  if (anchor?.parentElement === el) el.scrollTop += anchor.offsetTop - offset;
  if (rows.length > previous.length) unread.value = true;
});
const POLL_INTERVAL = 3000;
let timer,
  fetching = false,
  request = 0,
  delay = POLL_INTERVAL;
let disconnect, initialTimer;
let streaming = false;
function atTop() {
  return !list.value || list.value.scrollTop <= 1;
}
function latest() {
  if (list.value) {
    list.value.scrollTop = 0;
    list.value.firstElementChild?.scrollIntoView({ block: "nearest" });
  }
  unread.value = false;
}
async function load(background = false) {
  clearTimeout(timer);
  fetching = true;
  const seq = ++request;
  if (!background) error.value = "";
  try {
    const rows = await http.get("/comments", {
      params: { targetType: props.targetType, targetId: props.targetId },
    });
    if (seq !== request) return;
    if (background && error.value) error.value = "";
    comments.value = rows;
    delay = POLL_INTERVAL;
    loading.value = false;
  } catch (e) {
    if (seq !== request) return;
    delay = Math.min(delay * 2, 30000);
    if (!background) error.value = e.message;
  } finally {
    if (seq === request) {
      fetching = false;
      loading.value = false;
      schedule();
    }
  }
}
function sendOnEnter(event) {
  if (
    !props.discussion ||
    event.isComposing ||
    event.keyCode === 229 ||
    event.shiftKey
  )
    return;
  event.preventDefault();
  write();
}
async function write() {
  if (busy.value || props.joining || !content.value.trim()) return;
  const draft = content.value;
  busy.value = true;
  error.value = "";
  try {
    if (!auth.loggedIn && props.guestEntry && !(await props.joinGuest()))
      return;
    await http.post("/comments", {
      targetType: props.targetType,
      targetId: Number(props.targetId),
      content: draft.trim(),
    });
    if (content.value === draft) content.value = "";
    if (!streaming) await load();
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
    if (!streaming) await load();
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
    if (!streaming) await load();
  } catch (e) {
    error.value = e.message;
    removeOpen.value = false;
  } finally {
    busy.value = false;
  }
}
function schedule() {
  clearTimeout(timer);
  if (props.live && !document.hidden && !fetching && !streaming)
    timer = setTimeout(() => (busy.value ? schedule() : load(true)), delay);
}
function stopStream() {
  clearTimeout(initialTimer);
  disconnect?.();
  disconnect = undefined;
  streaming = false;
}
function connect() {
  stopStream();
  clearTimeout(timer);
  timer = undefined;
  if (document.hidden) return;
  if (!props.live || !props.publicStream || !window.EventSource) {
    if (!fetching && (loading.value || props.live)) load();
    return;
  }
  // 연결이 느리거나 끊긴 경우에만 기존 조회 방식으로 복구합니다.
  function fallback() {
    clearTimeout(initialTimer);
    if (!streaming && timer != null) return;
    streaming = false;
    if (loading.value && !fetching) load();
    else schedule();
  }
  initialTimer = setTimeout(fallback, POLL_INTERVAL);
  disconnect = watchComments(
    props.targetId,
    (state) => {
      clearTimeout(initialTimer);
      clearTimeout(timer);
      timer = undefined;
      streaming = true;
      request++;
      fetching = false;
      loading.value = false;
      delay = POLL_INTERVAL;
      comments.value = state.comments;
    },
    fallback,
  );
}
watch(() => [props.live, props.publicStream], connect);
onMounted(() => {
  document.addEventListener("visibilitychange", connect);
  connect();
});
onBeforeUnmount(() => {
  request++;
  clearTimeout(timer);
  stopStream();
  document.removeEventListener("visibilitychange", connect);
});
</script>
<template>
  <section class="comments" :class="{ discussion, compact }">
    <header>
      <h3>{{ title }}</h3>
      <span>{{ messages.length }}</span>
      <select
        v-if="!discussion"
        v-model="order"
        class="comment-order"
        aria-label="댓글 정렬"
      >
        <option value="latest">최신순</option>
        <option value="oldest">오래된순</option>
      </select>
      <AppButton v-if="unread" size="sm" variant="secondary" @click="latest"
        >새 글 보기 ↑</AppButton
      >
    </header>
    <form
      v-if="auth.loggedIn || guestEntry"
      class="comment-composer"
      @submit.prevent="write"
    >
      <label class="sr-only" :for="`comment-${targetType}-${targetId}`"
        >의견 작성</label
      ><textarea
        :id="`comment-${targetType}-${targetId}`"
        v-model="content"
        :rows="discussion || compact ? 1 : 2"
        @keydown.enter="sendOnEnter"
        maxlength="500"
        :placeholder="
          guestEntry
            ? '전송하면 자동 별명으로 참여해요.'
            : discussion
              ? '배심원들과 이야기를 나눠보세요.'
              : '서로의 생각을 존중하며 의견을 남겨주세요.'
        "
      />
      <footer>
        <span>{{ content.length }} / 500</span
        ><AppButton
          type="submit"
          size="sm"
          :loading="busy"
          :disabled="joining || !content.trim()"
          >{{ discussion ? "전송" : "등록" }}</AppButton
        >
      </footer>
    </form>
    <p v-else class="comment-login">
      <RouterLink :to="{ name: 'login', query: { redirect: $route.fullPath } }"
        >로그인</RouterLink
      >하고 생각을 나눠보세요.
    </p>
    <p v-if="notice" class="info-box" role="status">{{ notice }}</p>
    <AsyncState :loading="loading" :error="error" retry @retry="load()"
      ><button
        v-if="hidden || (limit && expanded && messages.length > limit)"
        type="button"
        class="comment-more"
        :aria-expanded="expanded"
        @click="expanded = !expanded"
      >
        {{ hidden ? `댓글 ${hidden}개 더 보기` : "댓글 접기" }}
      </button>
      <ul ref="list" class="comment-list" @scroll="atTop() && (unread = false)">
        <li
          v-for="comment in shown"
          :key="comment.voteId ? `vote-${comment.voteId}` : comment.commentId"
        >
          <header>
            <span class="comment-avatar">{{
              (comment.nickname || "익명").slice(0, 1)
            }}</span><b>{{ comment.nickname || "탈퇴한 회원" }}</b
            ><JuryTier
              v-if="comment.elo && comment.nickname"
              :elo="comment.elo"
            />
            <slot v-if="comment.voteId" name="opinion" :vote="comment" />
            <time>{{
              timeAgo(comment.createdAtMillis ?? comment.createdAt)
            }}</time>
            <template v-if="!comment.voteId"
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
                v-if="
                  auth.member?.memberId === comment.memberId || auth.isAdmin
                "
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
            </template>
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
              comment.blinded
                ? "신고로 가려진 댓글입니다."
                : comment.voteId
                  ? comment.opinion
                  : comment.content
            }}
          </p>
          <slot v-if="comment.voteId" name="reactions" :vote="comment" />
        </li>
        <li v-if="!messages.length" class="comment-empty">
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
  font-size: 0.92rem;
  color: var(--muted);
}
.comment-order {
  margin-left: auto;
  width: auto;
  padding: 6px 10px;
  border: 1px solid var(--line-strong);
  border-radius: 8px;
  background: transparent;
  color: inherit;
  font: inherit;
  font-size: 0.9rem;
  cursor: pointer;
}
.comment-composer {
  border: 2px solid var(--line-strong);
  border-radius: 18px;
  overflow: hidden;
}
.comment-composer:focus-within {
  border-color: var(--brown);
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
  font-size: 1.02rem;
}
.comment-composer footer {
  display: flex;
  justify-content: space-between;
  align-items: center;
  padding: 10px 14px;
  font-size: 0.85rem;
  color: var(--muted);
}
.comment-login {
  padding: 21px;
  background: var(--surface);
  border-radius: 14px;
  font-size: 0.98rem;
  color: var(--muted);
}
.comment-login a {
  color: var(--green);
  text-decoration: underline;
  text-underline-offset: 3px;
}
.discussion > header {
  min-height: 40px;
  margin-bottom: 12px;
}
.discussion .comment-composer {
  display: flex;
  align-items: center;
  border-radius: 14px;
}
.discussion .comment-composer textarea {
  min-width: 0;
  min-height: 52px;
  max-height: 140px;
  field-sizing: content;
}
.discussion .comment-composer footer {
  flex: none;
  gap: 12px;
  padding: 8px;
}
@media (max-width: 600px) {
  .discussion .comment-composer footer span {
    display: none;
  }
}
.discussion .comment-list header {
  flex-wrap: wrap;
}
.discussion .comment-list {
  position: relative;
  overflow-anchor: none;
  max-height: min(42vh, 360px);
  overflow-y: auto;
  overflow-wrap: anywhere;
  scrollbar-gutter: stable;
}
.comment-list {
  padding: 0;
  margin: 14px 0 0;
  list-style: none;
}
.comment-list > li {
  padding: 18px 0;
  border-bottom: 1px solid var(--line);
}
.comment-list > li:last-child {
  border: 0;
}
/* 토론창에 새 글이 붙을 때 - 이미 있던 글은 다시 움직이지 않습니다 (key 유지). */
.discussion .comment-list > li {
  animation: arrive 0.45s var(--ease) both;
}
@keyframes arrive {
  from {
    opacity: 0;
    transform: translateY(-10px);
    background: #f7f0de;
  }
  60% {
    background: #fbf7ec;
  }
  to {
    background: transparent;
  }
}
@media (prefers-reduced-motion: reduce) {
  .discussion .comment-list > li {
    animation: none;
  }
}
.comment-list header {
  display: flex;
  align-items: center;
  gap: 10px;
  font-size: 0.92rem;
}
.comment-avatar {
  width: 32px;
  height: 32px;
  display: grid;
  place-items: center;
  border-radius: 50%;
  background: var(--surface);
  color: var(--muted);
  font-size: 0.85rem;
}
.comment-list time {
  font-size: 0.85rem;
  color: var(--muted);
  margin-left: auto;
}
.comment-list .btn {
  padding: 4px 8px;
  font-size: 0.85rem;
  min-height: 26px;
}
.comment-list li > p {
  padding-left: 42px;
  font-size: 1.02rem;
  line-height: 1.8;
  margin-top: 4px;
}
.comment-more {
  display: block;
  width: 100%;
  margin-top: 14px;
  padding: 9px;
  border: 0;
  border-radius: 10px;
  background: var(--surface);
  color: var(--green);
  font: inherit;
  font-size: 0.9rem;
  font-weight: 650;
  cursor: pointer;
}
.comment-more:hover {
  background: var(--paper-2);
}
.compact > header {
  margin-bottom: 12px;
}
.compact .comment-composer {
  display: flex;
  align-items: flex-end;
  border-radius: 14px;
}
.compact .comment-composer textarea {
  min-width: 0;
  min-height: 48px;
  max-height: 160px;
  padding: 12px 14px;
  resize: none;
  field-sizing: content;
}
.compact .comment-composer footer {
  flex: none;
  gap: 10px;
  padding: 8px;
}
.compact .comment-list {
  margin-top: 6px;
}
.compact .comment-list > li {
  padding: 12px 0;
}
.compact .comment-list li > p {
  margin-top: 2px;
  font-size: 0.98rem;
  line-height: 1.65;
}
.comment-empty {
  text-align: center;
  font-size: 0.95rem;
  color: var(--muted);
}
</style>

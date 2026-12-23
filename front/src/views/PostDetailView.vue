<script setup>
import PageLayout from "@/layouts/PageLayout.vue";
import PageHeading from "@/components/ui/PageHeading.vue";
import AppButton from "@/components/ui/AppButton.vue";
import AsyncState from "@/components/ui/AsyncState.vue";
import AppDialog from "@/components/ui/AppDialog.vue";
import ReportDialog from "@/components/ReportDialog.vue";

import { computed, onMounted, ref } from "vue";
import { useRoute, useRouter } from "vue-router";
import http from "@/api/http";
import { useAuthStore } from "@/stores/auth";
import CommentSection from "@/components/CommentSection.vue";
import { KINDS } from "@/utils/posts";
import { formatDate } from "@/utils/format";

const props = defineProps({ kind: String });
const k = computed(() => KINDS[props.kind]);
const auth = useAuthStore();
const route = useRoute();
const router = useRouter();
const id = route.params.id;
const post = ref(null);
const answer = ref("");
const error = ref(""),
  loading = ref(true),
  busy = ref(false),
  removeOpen = ref(false),
  reportOpen = ref(false),
  notice = ref("");

const mine = computed(
  () => post.value && auth.member?.memberId === post.value.memberId,
);
const canEdit = computed(() =>
  props.kind === "notice"
    ? auth.isAdmin
    : mine.value && !(props.kind === "qna" && post.value.status === "DONE"),
);
const canDelete = computed(() =>
  props.kind === "notice" ? auth.isAdmin : mine.value || auth.isAdmin,
);

async function load() {
  error.value = "";
  try {
    post.value = await http.get(`${k.value.api}/${id}`);
  } catch (e) {
    error.value = e.message;
  } finally {
    loading.value = false;
  }
}
async function remove() {
  if (busy.value) return;
  busy.value = true;
  try {
    await http.delete(`${k.value.api}/${id}`);
    router.push(k.value.path);
  } catch (e) {
    error.value = e.message;
  } finally {
    busy.value = false;
    removeOpen.value = false;
  }
}
async function submitAnswer() {
  if (busy.value) return;
  busy.value = true;
  error.value = "";
  try {
    post.value = await http.post(`/admin/qna/${id}/answer`, {
      answer: answer.value,
    });
  } catch (e) {
    error.value = e.message;
  } finally {
    busy.value = false;
  }
}
onMounted(load);
</script>

<template>
  <PageLayout narrow
    ><AsyncState
      :loading="loading"
      :error="!post ? error : ''"
      retry
      @retry="load"
    >
      <RouterLink :to="k.path" class="muted small">← {{ k.title }}</RouterLink>
      <p v-if="error" class="error card">{{ error }}</p>
      <article v-if="post" class="card stack" style="margin-top: 12px">
        <div>
          <p class="row">
            <span
              v-if="kind === 'qna'"
              :class="['badge', post.status === 'DONE' ? 'green' : 'amber']"
              >{{ post.status === "DONE" ? "답변 완료" : "답변 대기" }}</span
            >
            <span v-if="post.pinned" class="badge red">고정</span>
          </p>
          <h1 class="title">
            {{ post.blinded ? "신고로 가려진 글입니다." : post.title }}
          </h1>
          <p class="muted small">
            {{ post.nickname || "탈퇴한 회원" }} ·
            {{ formatDate(post.createdAt, true)
            }}<template v-if="post.viewCount !== undefined">
              · 조회 {{ post.viewCount }}</template
            >
          </p>
        </div>
        <p v-if="!post.blinded" class="pre content">{{ post.content }}</p>
        <div class="row">
          <RouterLink v-if="canEdit" :to="`${k.path}/${id}/edit`" class="btn sm"
            >수정</RouterLink
          >
          <button v-if="canDelete" class="btn sm" @click="removeOpen = true">
            삭제
          </button>
          <span class="spacer" />
          <button
            v-if="kind === 'board' && auth.loggedIn && !mine"
            class="btn ghost sm"
            @click="reportOpen = true"
          >
            신고
          </button>
        </div>
      </article>

      <section
        v-if="post && kind === 'qna'"
        class="card stack-sm"
        style="margin-top: 16px"
      >
        <h3>답변</h3>
        <template v-if="post.answer">
          <p class="pre">{{ post.answer }}</p>
          <p class="muted small">
            {{ post.answererNickname }} ·
            {{ formatDate(post.answeredAt, true) }}
          </p>
        </template>
        <p v-else class="muted">아직 답변이 없습니다.</p>
        <form
          v-if="auth.isAdmin"
          class="stack-sm"
          @submit.prevent="submitAnswer"
        >
          <textarea
            v-model="answer"
            class="textarea"
            :placeholder="post.answer ? '답변 고치기' : '답변 작성'"
            required
          />
          <AppButton type="submit" :loading="busy">답변 등록</AppButton>
        </form>
      </section>

      <section v-if="post && k.comments" class="card" style="margin-top: 16px">
        <CommentSection
          target-type="BOARD"
          :target-id="id"
          :guest-entry="!auth.loggedIn && !post.blinded"
          :join-guest="() => auth.joinBoard(id)"
        />
      </section>
      <p v-if="notice" class="info-box section" role="status">{{ notice }}</p>
      <AppDialog
        v-model="removeOpen"
        title="게시글을 삭제할까요?"
        confirm-label="삭제"
        :busy="busy"
        @confirm="remove"
        ><p>삭제한 글은 되돌릴 수 없습니다.</p></AppDialog
      ><ReportDialog
        v-model="reportOpen"
        target-type="BOARD"
        :target-id="id"
        @submitted="notice = '신고가 접수되었습니다.'" /></AsyncState
  ></PageLayout>
</template>

<style scoped>
.title {
  font-size: 1.7rem;
  font-family: var(--serif);
  font-weight: 550;
  margin: 8px 0 6px;
}
.content {
  min-height: 180px;
  line-height: 1.95;
  border-top: 1px solid var(--line);
  padding-top: 16px;
}
</style>

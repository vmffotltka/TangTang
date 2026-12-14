<script setup>
import PageLayout from "@/layouts/PageLayout.vue";
import PageHeading from "@/components/ui/PageHeading.vue";
import AppIcon from "@/components/ui/AppIcon.vue";
import AppButton from "@/components/ui/AppButton.vue";
import AsyncState from "@/components/ui/AsyncState.vue";

import { computed, onMounted, ref } from "vue";
import { useRoute, useRouter } from "vue-router";
import http from "@/api/http";
import { useAuthStore } from "@/stores/auth";
import Pagination from "@/components/Pagination.vue";
import { KINDS } from "@/utils/posts";
import { formatDate } from "@/utils/format";

const props = defineProps({ kind: String });
const k = computed(() => KINDS[props.kind]);
const auth = useAuthStore();
const route = useRoute();
const router = useRouter();
const q = ref(route.query.q || "");
const status = ref(route.query.status || "");
const page = Number(route.query.page || 1);
const result = ref(null),
  loading = ref(true),
  error = ref("");
const canWrite = computed(() => (k.value.writeAdminOnly ? auth.isAdmin : true));

async function load() {
  error.value = "";
  loading.value = true;
  try {
    result.value = await http.get(k.value.api, {
      params: {
        page,
        size: 10,
        q: q.value || undefined,
        status: status.value || undefined,
      },
    });
  } catch (e) {
    error.value = e.message;
  } finally {
    loading.value = false;
  }
}
onMounted(load);
function go(patch) {
  router.push({ query: { ...route.query, page: undefined, ...patch } });
}
</script>

<template>
  <PageLayout narrow>
    <PageHeading :title="k.title"
      ><AppButton v-if="canWrite" :to="`${k.path}/new`" icon="plus">{{
        kind === "qna" ? "질문하기" : "글쓰기"
      }}</AppButton></PageHeading
    >
    <form
      v-if="k.searchable"
      class="search post-search"
      role="search"
      @submit.prevent="go({ q: q || undefined })"
    >
      <input
        v-model="q"
        placeholder="글 검색"
        aria-label="게시글 검색"
      /><button aria-label="검색">
        <AppIcon name="search" :size="19" />
      </button>
    </form>
    <div v-if="kind === 'qna'" class="row" style="margin-bottom: 12px">
      <button
        v-for="(label, key) in {
          '': '전체',
          WAITING: '답변 대기',
          DONE: '답변 완료',
        }"
        :key="key"
        :class="['chip', { active: status === key }]"
        @click="go({ status: key || undefined })"
      >
        {{ label }}
      </button>
    </div>

    <AsyncState :loading="loading" :error="error" retry @retry="load"
      ><div v-if="result" class="card flat list">
        <RouterLink
          v-for="(p, i) in result.items"
          :key="p[k.idKey]"
          v-reveal="i"
          :to="`${k.path}/${p[k.idKey]}`"
          class="item"
        >
          <div class="row">
            <span v-if="p.pinned" class="badge red">고정</span>
            <span
              v-if="kind === 'qna'"
              :class="['badge', p.status === 'DONE' ? 'green' : 'amber']"
              >{{ p.status === "DONE" ? "답변 완료" : "답변 대기" }}</span
            >
            <b :class="{ muted: p.blinded }">{{
              p.blinded ? "신고로 가려진 글입니다." : p.title
            }}</b>
            <span v-if="p.commentCount" class="side-d small"
              >[{{ p.commentCount }}]</span
            >
          </div>
          <p class="muted small">
            {{ p.nickname || "탈퇴한 회원" }} · {{ formatDate(p.createdAt)
            }}<template v-if="p.viewCount !== undefined">
              · 조회 {{ p.viewCount }}</template
            >
          </p>
        </RouterLink>
        <p v-if="!result.items.length" class="empty">글이 없습니다.</p>
      </div>
      <Pagination
        v-if="result"
        :page="result.page"
        :size="result.size"
        :total="result.total"
        @change="(p) => go({ page: p })"
      /> </AsyncState
  ></PageLayout>
</template>

<style scoped>
.post-search {
  width: 100%;
  margin-bottom: 16px;
}
.narrow-list {
  max-width: 880px;
}
.list {
  padding: 0;
}
.item {
  display: block;
  padding: 24px 27px;
  border-bottom: 1px solid var(--line);
}
.item:last-child {
  border-bottom: 0;
}
.item:hover {
  background: var(--paper);
}
</style>

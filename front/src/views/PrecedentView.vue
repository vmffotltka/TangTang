<script setup>
import { onMounted, ref } from "vue";
import { useRoute, useRouter } from "vue-router";
import http from "@/api/http";
import { CATEGORIES, formatDate, rulingLabel } from "@/utils/format";
import LawList from "@/components/LawList.vue";
import VerdictLaws from "@/components/VerdictLaws.vue";
import CategoryMark from "@/components/CategoryMark.vue";
import PageLayout from "@/layouts/PageLayout.vue";
import PageHeading from "@/components/ui/PageHeading.vue";
import AppIcon from "@/components/ui/AppIcon.vue";
import AsyncState from "@/components/ui/AsyncState.vue";
import { stripMarkdown as md } from "@/utils/richText";
const route = useRoute(),
  router = useRouter(),
  tab = ref(
    ["weekly", "laws"].includes(route.query.tab) ? route.query.tab : "search",
  ),
  q = ref(String(route.query.q || "")),
  category = ref(String(route.query.category || ""));
const results = ref(null),
  reports = ref([]),
  loading = ref(false),
  reportLoading = ref(false),
  error = ref(""),
  reportError = ref("");
const lawQ = ref(String(route.query.lq || "")),
  lawResult = ref(null),
  lawLoading = ref(false),
  lawError = ref("");
async function searchLaws() {
  if (!lawQ.value.trim() || lawLoading.value) return;
  lawLoading.value = true;
  lawError.value = "";
  try {
    lawResult.value = await http.get("/legal/search", {
      params: { q: lawQ.value.trim(), k: 5 },
    });
  } catch (e) {
    lawError.value = e.message;
  } finally {
    lawLoading.value = false;
  }
}
async function search() {
  if (!q.value.trim()) return;
  loading.value = true;
  error.value = "";
  try {
    results.value = await http.get("/precedents", {
      params: { q: q.value.trim(), category: category.value || undefined },
    });
  } catch (e) {
    error.value = e.message;
  } finally {
    loading.value = false;
  }
}
async function loadReports() {
  reportLoading.value = true;
  reportError.value = "";
  try {
    reports.value = await http.get("/reports/weekly");
  } catch (e) {
    reportError.value = e.message;
  } finally {
    reportLoading.value = false;
  }
}
async function submit() {
  if (!q.value.trim()) return;
  const query = { q: q.value.trim(), category: category.value || undefined };
  if (route.query.q === query.q && route.query.category === query.category)
    await search();
  else router.replace({ query });
}
onMounted(() => {
  loadReports();
  if (q.value) search();
  if (lawQ.value) searchLaws();
});
</script>
<template>
  <PageLayout
    ><PageHeading
      title="판결 기록"
      description="내 상황과 닮은 모의재판이나 실제 법령을 찾아보세요." />
    <div class="tabs">
      <button
        v-for="[key, label] in [
          ['search', '비슷한 재판'],
          ['laws', '법령'],
          ['weekly', '주간 모음'],
        ]"
        :key="key"
        :class="{ active: tab === key }"
        :aria-pressed="tab === key"
        @click="tab = key"
      >
        {{ label }}
      </button>
    </div>
    <section v-if="tab === 'search'">
      <form class="search wide" role="search" @submit.prevent="submit">
        <input
          v-model="q"
          aria-label="판결 기록 검색"
          placeholder="예) 친구가 빌린 돈을 안 갚아요"
          required
        /><button :disabled="loading" aria-label="검색">
          <AppIcon name="search" :size="22" />
        </button>
      </form>
      <div class="examples">
        <button
          v-for="example in ['빌려준 돈', '층간소음', '약속 취소']"
          :key="example"
          class="chip"
          @click="
            q = example;
            submit();
          "
        >
          {{ example }}
        </button>
        <select v-model="category" class="select" aria-label="사건 분야">
          <option value="">모든 분야</option>
          <option v-for="c in CATEGORIES" :key="c">{{ c }}</option>
        </select>
      </div>
      <AsyncState
        :loading="loading"
        :error="error"
        :empty="results !== null && !results.length"
        title="비슷한 기록을 찾지 못했습니다"
        description="다른 표현이나 분야로 다시 검색해보세요."
        retry
        @retry="search"
      >
        <template #action>
          <RouterLink
            class="chip"
            :to="{
              path: '/precedents',
              query: { tab: 'laws', lq: route.query.q },
            }"
            >같은 검색어로 법령 찾기</RouterLink
          >
        </template>
        <div v-if="results" class="records">
          <article v-for="p in results" :key="p.caseId" class="record-card">
            <RouterLink :to="`/cases/${p.caseId}/verdict`" class="record"
              ><CategoryMark :name="p.category" />
              <div>
                <h2>{{ p.title }}</h2>
                <p>{{ md(p.orderText) }}</p>
              </div>
              <span class="badge">{{ rulingLabel(p.ruling) }}</span></RouterLink
            >
            <VerdictLaws :trial="p" />
          </article></div
      ></AsyncState>
    </section>
    <section v-else-if="tab === 'laws'">
      <form class="search wide" role="search" @submit.prevent="searchLaws">
        <input
          v-model="lawQ"
          aria-label="법령 검색"
          maxlength="300"
          placeholder="예) 층간소음 때문에 잠을 잘 수 없어요"
          required
        /><button :disabled="lawLoading" aria-label="검색">
          <AppIcon name="search" :size="22" />
        </button>
      </form>
      <p class="source">국가법령정보센터의 현행 법령에서 찾습니다.</p>
      <p v-if="lawError" class="error" role="alert">{{ lawError }}</p>
      <AsyncState v-if="lawLoading" loading />
      <div v-else-if="lawResult?.items.length" class="card">
        <LawList :laws="lawResult.items" />
      </div>
      <p v-else-if="lawResult" class="empty">
        관련 조문을 찾지 못했습니다. 다른 표현으로 검색해주세요.
      </p>
    </section>
    <section v-else>
      <AsyncState
        :loading="reportLoading"
        :error="reportError"
        :empty="!reports.length"
        title="아직 발행된 판결 모음이 없습니다"
        retry
        @retry="loadReports"
        ><div class="grid grid-3">
          <article v-for="r in reports" :key="r.reportId" class="card weekly">
            <small>{{ formatDate(r.weekStart) }} 주</small>
            <h2>재판 {{ r.caseCount }}건</h2>
            <p>{{ r.overview }}</p>
            <a
              :href="`/api/reports/weekly/${r.reportId}/pdf`"
              target="_blank"
              rel="noopener"
              class="btn secondary block"
              >PDF 열기 <AppIcon name="external" :size="16"
            /></a>
          </article></div
      ></AsyncState></section
  ></PageLayout>
</template>
<style scoped>
.examples {
  display: flex;
  flex-wrap: wrap;
  gap: 8px;
  margin: 16px 0 30px;
}
.examples .select {
  width: auto;
  min-height: 42px;
  margin-left: auto;
  padding-block: 6px;
  font-size: 0.95rem;
}
.source {
  margin: 14px 0 24px;
  color: var(--muted);
  font-size: 0.9rem;
}
.records {
  display: grid;
  gap: 12px;
}
.record-card {
  padding: 22px 26px;
  border-radius: var(--radius);
  background: #fff;
  box-shadow: 0 0 0 1px var(--line);
}
.record {
  display: flex;
  align-items: center;
  gap: 20px;
  transition: translate 0.2s var(--ease);
}
.record:hover {
  translate: 4px;
}
.record .category-mark {
  flex: none;
  width: 44px;
  --mark: #dcbd82;
}
.record > div {
  flex: 1;
  min-width: 0;
}
.record h2 {
  font-size: 1.2rem;
}
.record p {
  margin-top: 3px;
  color: var(--ink-2);
  display: -webkit-box;
  -webkit-line-clamp: 2;
  -webkit-box-orient: vertical;
  overflow: hidden;
}
.record .badge {
  background: var(--tint);
  color: var(--brown);
  font-size: 0.9rem;
}
.weekly small {
  color: var(--muted);
}
.weekly p {
  margin: 8px 0 20px;
  color: var(--ink-2);
  display: -webkit-box;
  -webkit-line-clamp: 4;
  -webkit-box-orient: vertical;
  overflow: hidden;
}
@media (max-width: 640px) {
  .record-card {
    padding: 18px;
  }
  .record {
    flex-wrap: wrap;
    gap: 12px 14px;
  }
  .record > div {
    flex-basis: calc(100% - 70px);
  }
}
</style>

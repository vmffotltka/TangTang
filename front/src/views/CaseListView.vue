<script setup>
import { onMounted, ref } from "vue";
import { useRoute, useRouter } from "vue-router";
import { useCasesStore } from "@/stores/cases";
const cases = useCasesStore();
import { CATEGORIES } from "@/utils/format";
import PageLayout from "@/layouts/PageLayout.vue";
import PageHeading from "@/components/ui/PageHeading.vue";
import AppIcon from "@/components/ui/AppIcon.vue";
import AsyncState from "@/components/ui/AsyncState.vue";
import CategoryMark from "@/components/CategoryMark.vue";
import CaseCard from "@/components/CaseCard.vue";
import Pagination from "@/components/Pagination.vue";
const route = useRoute(),
  router = useRouter();
const query = ref(String(route.query.q || "")),
  category = ref(String(route.query.category || "")),
  status = ref(String(route.query.status || "")),
  sort = ref(String(route.query.sort || "latest"));
const result = ref(null),
  loading = ref(true),
  error = ref("");
const states = [
  { key: "", label: "전체" },
  { key: "ACTIVE", label: "진행 중" },
  { key: "ENDED", label: "재판 종료" },
];
async function load() {
  loading.value = true;
  error.value = "";
  try {
    result.value = await cases.fetchList({
      q: query.value || undefined,
      category: category.value || undefined,
      status: status.value,
      sort: sort.value,
      page: Math.max(1, Number(route.query.page) || 1),
      size: 12,
    });
  } catch (e) {
    error.value = e.message;
  } finally {
    loading.value = false;
  }
}
function apply(patch = {}) {
  router.push({
    query: {
      q: query.value || undefined,
      category: category.value || undefined,
      status: status.value || "ALL",
      sort: sort.value,
      page: undefined,
      ...patch,
    },
  });
}
if (status.value === "ALL") status.value = "";
onMounted(load);
</script>
<template>
  <PageLayout
    ><PageHeading
      title="재판 구경하기"
      description="다른 사람들의 다툼, 배심원이 되어 지켜보세요." />
    <div class="filters">
      <div class="tabs">
        <button
          v-for="s in states"
          :key="s.key"
          :class="{ active: status === s.key }"
          :aria-pressed="status === s.key"
          @click="apply({ status: s.key || 'ALL' })"
        >
          {{ s.label }}
        </button>
      </div>
      <form class="search" role="search" @submit.prevent="apply()">
        <input
          v-model="query"
          aria-label="공개 재판 검색"
          placeholder="재판 검색"
        /><button aria-label="검색">
          <AppIcon name="search" :size="19" />
        </button>
      </form>
      <select v-model="sort" class="select" aria-label="정렬" @change="apply()">
        <option value="latest">최신순</option>
        <option value="popular">인기순</option>
      </select>
    </div>
    <div class="topics" role="group" aria-label="사건 분야">
      <button
        v-for="c in ['', ...CATEGORIES]"
        :key="c"
        :class="['chip', { active: category === c }]"
        :aria-pressed="category === c"
        @click="apply({ category: c || undefined })"
      >
        <CategoryMark v-if="c" :name="c" />{{ c || "모든 분야" }}
      </button>
    </div>
    <AsyncState
      :loading="loading"
      :error="error"
      :empty="!result?.items?.length"
      title="조건에 맞는 공개 재판이 없습니다"
      description="검색어나 분야를 바꿔 다시 찾아보세요."
      retry
      @retry="load"
      ><div class="grid grid-3">
        <div
          v-for="(c, i) in result.items"
          :key="c.caseId"
          v-reveal="i % 3"
          class="motion-card-slot"
        >
          <CaseCard :c="c" />
        </div>
      </div>
      <Pagination
        :page="result.page"
        :size="result.size"
        :total="result.total"
        @change="(p) => apply({ page: p })" /></AsyncState
  ></PageLayout>
</template>
<style scoped>
.filters {
  display: flex;
  align-items: center;
  flex-wrap: wrap;
  gap: 12px;
}
.filters .tabs {
  margin: 0 auto 0 0;
}
.filters .select {
  width: auto;
  min-height: 46px;
  padding-block: 8px;
  font-weight: 600;
}
.topics {
  display: flex;
  gap: 8px;
  margin: 20px 0 30px;
  overflow-x: auto;
  scrollbar-width: none;
}
.topics .chip {
  flex: none;
}
.topics .category-mark {
  width: 22px;
  --mark: #dcbd82;
  --mark-2: #b8965c;
}
@media (max-width: 640px) {
  .filters .tabs {
    width: 100%;
  }
  .filters .tabs button {
    flex: 1;
    padding-inline: 8px;
  }
  .search {
    flex: 1;
    width: auto;
    min-width: 0;
  }
  .topics {
    margin-inline: -18px;
    padding-inline: 18px;
  }
}
</style>

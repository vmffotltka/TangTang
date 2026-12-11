<script setup>
import { onMounted, ref } from "vue";
import { useRoute, useRouter } from "vue-router";
import { useCasesStore } from "@/stores/cases";
const cases = useCasesStore();
import { CATEGORIES } from "@/utils/format";
import PageLayout from "@/layouts/PageLayout.vue";
import PageHeading from "@/components/ui/PageHeading.vue";
import AppButton from "@/components/ui/AppButton.vue";
import AppIcon from "@/components/ui/AppIcon.vue";
import AsyncState from "@/components/ui/AsyncState.vue";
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
      title="최근 공개 재판"
      description="진행 중인 재판부터 선고된 판결까지, 최근 사건을 살펴보세요."
      ><AppButton to="/cases/new" icon="plus"
        >새 재판 열기</AppButton
      ></PageHeading
    >
    <div class="public-banner">
      <AppIcon name="building" :size="27" />
      <p>
        누구나 방청할 수 있는 열린 법정입니다.<span
          >변론과 판결을 읽고, 심리 중인 재판에 의견을 남길 수 있습니다.</span
        >
      </p>
    </div>
    <div class="tabs">
      <button
        v-for="s in states"
        :key="s.key"
        :class="{ active: status === s.key }"
        @click="apply({ status: s.key || 'ALL' })"
      >
        {{ s.label }}
      </button>
    </div>
    <form class="search-toolbar" @submit.prevent="apply()">
      <div class="search-input">
        <AppIcon name="search" :size="18" /><input
          v-model="query"
          class="input"
          aria-label="공개 재판 검색"
          placeholder="어떤 이야기를 찾고 계신가요?"
        />
      </div>
      <select
        v-model="category"
        class="select"
        aria-label="사건 분야"
        @change="apply()"
      >
        <option value="">모든 분야</option>
        <option v-for="c in CATEGORIES" :key="c">{{ c }}</option></select
      ><select
        v-model="sort"
        class="select"
        aria-label="정렬"
        @change="apply()"
      >
        <option value="latest">최신순</option>
        <option value="popular">관심순</option></select
      ><AppButton type="submit" variant="secondary">검색</AppButton>
    </form>
    <div class="result-heading">
      <p>
        공개 재판 <strong>{{ result?.total ?? "—" }}</strong>건
      </p>
      <span>양측의 이야기와 판단을 확인해보세요.</span>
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
.public-banner {
  display: flex;
  align-items: center;
  gap: 18px;
  padding: 22px 26px;
  background: var(--metal-surface);
  border: 1px solid var(--metal-line);
  border-radius: 9px;
  color: var(--brown);
  margin-bottom: 32px;
}
.public-banner p {
  font-size: 0.88rem;
}
.public-banner span {
  display: block;
  font-size: 0.77rem;
  margin-top: 3px;
  color: var(--muted);
}
.search-toolbar {
  display: flex;
  gap: 10px;
}
.search-input {
  position: relative;
  flex: 1;
}
.search-input > svg {
  position: absolute;
  left: 14px;
  top: 14px;
  color: var(--muted);
}
.search-input .input {
  padding-left: 42px;
}
.search-toolbar > .select {
  width: 140px;
}
.result-heading {
  display: flex;
  justify-content: space-between;
  color: var(--muted);
  font-size: 0.76rem;
  margin: 28px 0 18px;
}
.result-heading strong {
  color: var(--brown);
  font-weight: 600;
}
.result-heading > span {
  font-size: 0.71rem;
}
@media (max-width: 640px) {
  .search-toolbar {
    flex-wrap: wrap;
  }
  .search-input {
    flex-basis: 100%;
  }
  .search-toolbar > .select {
    flex: 1;
    width: 100px;
  }
  .result-heading > span {
    display: none;
  }
  .public-banner {
    padding: 18px;
    gap: 13px;
  }
  .public-banner p {
    font-size: 0.82rem;
  }
}
</style>

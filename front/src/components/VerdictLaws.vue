<script setup>
import { computed, ref } from "vue";
import http from "@/api/http";
import LawList from "./LawList.vue";
import AppButton from "./ui/AppButton.vue";

const props = defineProps({ trial: Object, verdict: Object });
const record = ref(null);
const cited = computed(() => (props.verdict ?? record.value)?.citedLaws || []);
const searchable = computed(
  () => !props.verdict || props.trial.type === "PUBLIC",
);
const matches = ref(null);
const loading = ref(false);
const error = ref("");

// 판결 기록 검색 결과의 주문은 1심 기준입니다. 펼친 사건만 조회합니다.
async function load() {
  if (loading.value || matches.value !== null || cited.value.length) return;
  loading.value = true;
  error.value = "";
  try {
    if (!props.verdict && !record.value) {
      const data = await http.get(`/cases/${props.trial.caseId}/verdict`);
      record.value = data.verdicts.find((item) => item.instance === 1);
      if (!record.value) throw new Error("1심 판결문을 찾지 못했습니다.");
    }
    if (cited.value.length || !searchable.value) return;
    const q = [props.trial.title, props.trial.summary]
      .filter(Boolean)
      .join(" ")
      .slice(0, 300);
    const result = await http.get("/legal/search", {
      params: { q, k: 3, mode: "sparse", strict: true },
    });
    matches.value = result.items;
  } catch (e) {
    error.value = e.message;
  } finally {
    loading.value = false;
  }
}
</script>

<template>
  <details class="verdict-laws" @toggle="$event.target.open && load()">
    <summary>
      관련 법령
      <span v-if="cited.length"
        >{{ cited[0].ref
        }}{{ cited.length > 1 ? ` 외 ${cited.length - 1}건` : "" }}</span
      >
      <span v-else-if="!verdict && !record">1심 근거 확인</span>
      <span v-else-if="searchable">참고 조문 찾기</span>
      <span v-else>법령 직접 검색</span>
    </summary>
    <div class="law-body" :aria-busy="loading">
      <p v-if="loading" role="status">관련 법령을 확인하고 있습니다.</p>
      <div v-else-if="error" role="alert">
        {{ error }}
        <AppButton size="sm" variant="ghost" @click="load">다시 시도</AppButton>
      </div>
      <template v-else-if="cited.length">
        <p class="small muted">
          {{ verdict?.instance ?? 1 }}심 판결문에 인용된 조문입니다.
        </p>
        <LawList
          :laws="
            cited.map((law) => ({
              ...law,
              content: law.excerpt || law.content,
            }))
          "
        />
      </template>
      <p v-else-if="!searchable" class="small muted">
        저장된 인용 조문이 없습니다. 비공개 사건은 직접 입력한 검색어로만 법령을
        찾습니다.
      </p>
      <template v-else-if="matches?.length">
        <p class="small muted">
          이 판결문에 저장된 인용 조문이 없어 사건 내용으로 찾은 참고
          자료입니다.
        </p>
        <LawList :laws="matches" />
      </template>
      <p v-else-if="matches" class="small muted">
        저장된 인용 조문이 없고 사건 내용과 일치하는 법령도 찾지 못했습니다.
      </p>
      <RouterLink
        v-if="!loading"
        class="more"
        :to="{ path: '/precedents', query: { tab: 'laws' } }"
        >다른 법령 직접 검색하기 →</RouterLink
      >
    </div>
  </details>
</template>

<style scoped>
.verdict-laws {
  border-top: 1px solid var(--line);
  margin-top: 16px;
  overflow-wrap: anywhere;
}
summary {
  cursor: pointer;
  padding-top: 14px;
  font-size: 0.95rem;
  font-weight: 700;
}
summary span,
.more {
  color: var(--brown);
  font-size: 0.87rem;
  font-weight: 600;
}
summary span {
  margin-left: 8px;
}
.law-body {
  display: grid;
  gap: 12px;
  padding-top: 14px;
}
.more {
  width: fit-content;
  text-decoration: underline;
  text-underline-offset: 3px;
}
</style>

<script setup>
import { computed, onMounted, ref } from "vue";
import { useAuthStore } from "@/stores/auth";
import { getMyCases } from "@/api/cases";
import PageLayout from "@/layouts/PageLayout.vue";
import PageHeading from "@/components/ui/PageHeading.vue";
import AppButton from "@/components/ui/AppButton.vue";
import AsyncState from "@/components/ui/AsyncState.vue";
import CaseCard from "@/components/CaseCard.vue";
import AccessReceipt from "@/components/AccessReceipt.vue";
const auth = useAuthStore();
const previous = computed(() =>
  auth.entries.filter((e) => e.entryNumber !== auth.access?.entryNumber),
);
const cases = ref([]),
  loading = ref(true),
  error = ref(""),
  tab = ref("active");
const active = computed(() =>
  cases.value.filter((c) => !["SENTENCED", "CLOSED"].includes(c.status)),
);
const completed = computed(() =>
  cases.value.filter((c) => ["SENTENCED", "CLOSED"].includes(c.status)),
);
const shown = computed(() =>
  tab.value === "active" ? active.value : completed.value,
);
async function load() {
  loading.value = true;
  error.value = "";
  try {
    cases.value = await getMyCases();
    if (!active.value.length && completed.value.length) tab.value = "completed";
  } catch (e) {
    error.value = e.message;
  } finally {
    loading.value = false;
  }
}
onMounted(load);
</script>
<template>
  <PageLayout
    ><PageHeading :title="auth.isGuest ? '내 재판' : '내 기록'"
      ><AppButton to="/enter" variant="secondary"
        >번호로 다른 기록 열기</AppButton
      ></PageHeading
    >
    <AccessReceipt />
    <section v-if="previous.length" class="previous">
      <h2>이 기기에서 연 다른 기록</h2>
      <p class="small muted">
        번호를 선택하고 비밀번호 4자리를 입력해 이어가세요.
      </p>
      <div>
        <AppButton
          v-for="entry in previous"
          :key="entry.entryNumber"
          :to="{ name: 'enter', state: { entryNumber: entry.entryNumber } }"
          variant="secondary"
          size="sm"
        >
          {{ entry.caseNo || (entry.type === "CONSULT" ? "상담" : "재판") }} ·
          {{
            entry.side === "D"
              ? "피고"
              : entry.type === "CONSULT"
                ? "의뢰인"
                : "원고"
          }}
          · 끝번호 {{ entry.entryNumber.slice(-4) }}
        </AppButton>
      </div>
    </section>
    <div class="tabs">
      <button :class="{ active: tab === 'active' }" @click="tab = 'active'">
        진행 중 <span class="badge">{{ active.length }}</span></button
      ><button
        :class="{ active: tab === 'completed' }"
        @click="tab = 'completed'"
      >
        종료된 기록 <span class="badge">{{ completed.length }}</span>
      </button>
    </div>
    <AsyncState
      :loading="loading"
      :error="error"
      :empty="!shown.length"
      :title="
        tab === 'active' ? '진행 중인 재판이 없어요' : '아직 끝난 재판이 없어요'
      "
      retry
      @retry="load"
      ><template #action
        ><AppButton to="/cases/new">재판 열기</AppButton></template
      >
      <div class="grid grid-3">
        <div
          v-for="(c, i) in shown"
          :key="c.caseId"
          v-reveal="i % 3"
          class="motion-card-slot"
        >
          <CaseCard :c="c" mine />
        </div></div></AsyncState
  ></PageLayout>
</template>
<style scoped>
.previous {
  margin-bottom: 28px;
}
.previous h2 {
  font-size: 1.05rem;
}
.previous div {
  display: flex;
  flex-wrap: wrap;
  gap: 10px;
  margin-top: 12px;
}
</style>

<script setup>
import { computed, onMounted, ref } from "vue";
import { getMyCases } from "@/api/cases";
import PageLayout from "@/layouts/PageLayout.vue";
import PageHeading from "@/components/ui/PageHeading.vue";
import AppButton from "@/components/ui/AppButton.vue";
import AsyncState from "@/components/ui/AsyncState.vue";
import CaseCard from "@/components/CaseCard.vue";
import AccessReceipt from "@/components/AccessReceipt.vue";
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
    ><PageHeading
      title="내 재판·상담"
      description="진행 중인 대화와 재판, 종료된 기록을 확인하세요."
      ><AppButton to="/consultations/new" variant="secondary"
        >AI 변호사 상담</AppButton
      ><AppButton to="/cases/new" icon="plus"
        >새 재판 열기</AppButton
      ></PageHeading
    >
    <AccessReceipt />
    <div class="row" style="margin-bottom: 24px">
      <AppButton to="/enter" variant="secondary"
        >번호로 다른 기록 열기</AppButton
      >
    </div>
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
        tab === 'active'
          ? '진행 중인 내 사건이 없습니다'
          : '아직 종료된 기록이 없습니다'
      "
      description="새 상담을 시작하거나, 재판을 열어보세요."
      retry
      @retry="load"
      ><template #action
        ><AppButton to="/cases/new" variant="secondary" icon="plus"
          >새 재판 열기</AppButton
        ></template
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

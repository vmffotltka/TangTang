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
    ><PageHeading title="내 기록"
      ><AppButton to="/enter" variant="secondary"
        >번호로 다른 기록 열기</AppButton
      ></PageHeading
    >
    <AccessReceipt />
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

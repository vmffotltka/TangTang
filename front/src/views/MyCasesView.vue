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
  cases.value.filter((c) => c.status !== "SENTENCED"),
);
const completed = computed(() =>
  cases.value.filter((c) => c.status === "SENTENCED"),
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
      eyebrow="MY CASES"
      title="내 사건"
      description="준비하던 이야기부터 진행 중인 재판까지, 여기서 이어가세요."
      ><AppButton to="/cases/new" icon="plus"
        >새 재판 열기</AppButton
      ></PageHeading
    >
    <AccessReceipt />
    <div class="row" style="margin-bottom: 24px">
      <AppButton to="/enter" variant="secondary"
        >번호로 다른 재판 입장</AppButton
      >
    </div>
    <div class="tabs">
      <button :class="{ active: tab === 'active' }" @click="tab = 'active'">
        진행 중 <span class="badge">{{ active.length }}</span></button
      ><button
        :class="{ active: tab === 'completed' }"
        @click="tab = 'completed'"
      >
        선고 완료 <span class="badge">{{ completed.length }}</span>
      </button>
    </div>
    <AsyncState
      :loading="loading"
      :error="error"
      :empty="!shown.length"
      :title="
        tab === 'active'
          ? '진행 중인 내 사건이 없습니다'
          : '아직 선고된 사건이 없습니다'
      "
      description="새 재판을 열거나, 전달받은 초대 링크로 사건에 참여하세요."
      retry
      @retry="load"
      ><template #action
        ><AppButton to="/cases/new" variant="secondary" icon="plus"
          >새 재판 열기</AppButton
        ></template
      >
      <div class="grid grid-3">
        <CaseCard
          v-for="c in shown"
          :key="c.caseId"
          :c="c"
          mine
        /></div></AsyncState
  ></PageLayout>
</template>

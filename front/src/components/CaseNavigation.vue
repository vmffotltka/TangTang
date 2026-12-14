<script setup>
import { useRouter } from "vue-router";
import CaseLifecycleControls from "./CaseLifecycleControls.vue";
const props = defineProps({ id: [Number, String], status: String });
const emit = defineEmits(["changed"]);
const router = useRouter();
function changed(status) {
  emit("changed", status);
  if (status === "CLOSED" && router.currentRoute.value.name !== "room")
    router.replace(`/cases/${props.id}/room`);
}
</script>
<template>
  <div class="case-bar">
    <nav class="case-navigation" aria-label="내 사건 단계">
      <RouterLink :to="`/cases/${id}/room`">사건 대기실</RouterLink
      ><RouterLink :to="`/cases/${id}/consult`">AI 변호사 상담</RouterLink
      ><RouterLink :to="`/cases/${id}/statement`">진술서</RouterLink
      ><RouterLink
        :to="status === 'SENTENCED' ? `/cases/${id}/verdict` : `/cases/${id}`"
        >{{ status === "SENTENCED" ? "판결문" : "법정" }}</RouterLink
      >
    </nav>
    <CaseLifecycleControls
      :id="id"
      :quiet="$route.name !== 'room'"
      @changed="changed"
    />
  </div>
</template>

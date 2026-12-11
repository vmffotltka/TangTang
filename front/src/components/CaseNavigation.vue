<script setup>
defineProps({ id: [Number, String], status: String });
</script>
<template>
  <nav class="case-navigation" aria-label="내 사건 단계">
    <RouterLink :to="`/cases/${id}/room`">사건 대기실</RouterLink
    ><RouterLink :to="`/cases/${id}/consult`">AI 변호사 상담</RouterLink
    ><RouterLink :to="`/cases/${id}/statement`">진술서</RouterLink
    ><RouterLink
      :to="status === 'SENTENCED' ? `/cases/${id}/verdict` : `/cases/${id}`"
      >{{ status === "SENTENCED" ? "판결문" : "법정" }}</RouterLink
    >
  </nav>
</template>

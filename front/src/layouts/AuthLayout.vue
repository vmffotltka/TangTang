<script setup>
import PageLayout from "./PageLayout.vue";
import AskScene from "@/components/court/AskScene.vue";
defineProps({ title: String, description: String });
</script>
<template>
  <PageLayout>
    <AskScene :title="title" :hint="description">
      <div class="auth-form"><slot /></div>
    </AskScene>
  </PageLayout>
</template>
<style scoped>
.auth-form :deep(form) {
  display: grid;
  gap: 22px;
}
.auth-form :deep(.auth-bottom) {
  margin-top: 22px;
  color: var(--muted);
  text-align: center;
}
.auth-form :deep(.auth-bottom a) {
  color: var(--brown);
  font-weight: 700;
}
</style>

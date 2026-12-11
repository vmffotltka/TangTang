<script setup>
import AppIcon from "./AppIcon.vue";
import AppButton from "./AppButton.vue";
defineProps({
  loading: Boolean,
  error: String,
  empty: Boolean,
  title: { type: String, default: "아직 등록된 내용이 없습니다" },
  description: String,
  icon: { type: String, default: "document" },
  retry: Boolean,
});
defineEmits(["retry"]);
</script>
<template>
  <div v-if="loading" class="async-loading" role="status" aria-live="polite">
    <span class="button-spinner" /><span>불러오고 있습니다</span>
  </div>
  <div v-else-if="error" class="state-panel" role="alert">
    <span class="state-icon"><AppIcon name="info" :size="24" /></span>
    <h3>잠시 연결이 원활하지 않습니다</h3>
    <p>{{ error }}</p>
    <AppButton
      v-if="retry"
      variant="secondary"
      icon="refresh"
      size="sm"
      @click="$emit('retry')"
      >다시 시도</AppButton
    >
  </div>
  <div v-else-if="empty" class="state-panel">
    <span class="state-icon"><AppIcon :name="icon" :size="25" /></span>
    <h3>{{ title }}</h3>
    <p v-if="description">{{ description }}</p>
    <slot name="action" />
  </div>
  <slot v-else />
</template>

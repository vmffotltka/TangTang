<script setup>
import AppIcon from "./AppIcon.vue";
defineProps({
  title: String,
  description: String,
  to: [String, Object],
  label: { type: String, default: "더보기" },
});
</script>
<template>
  <div v-reveal class="section-heading">
    <div>
      <h2>{{ title }}</h2>
      <p v-if="description">{{ description }}</p>
    </div>
    <RouterLink v-if="to" :to="to" class="text-link"
      >{{ label }}<AppIcon name="arrow" :size="17" /></RouterLink
    ><slot />
  </div>
</template>

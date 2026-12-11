<script setup>
defineProps({ narrow: Boolean, wide: Boolean });
</script>
<template>
  <div
    :class="['page-layout', { 'layout-narrow': narrow, 'layout-wide': wide }]"
  >
    <slot />
  </div>
</template>

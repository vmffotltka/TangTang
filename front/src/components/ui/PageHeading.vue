<script setup>
defineProps({ eyebrow: String, title: String, description: String });
</script>
<template>
  <header class="page-heading">
    <div class="enter">
      <p v-if="eyebrow" class="eyebrow">{{ eyebrow }}</p>
      <h1>{{ title }}</h1>
      <p v-if="description" class="page-description">{{ description }}</p>
      <slot name="meta" />
    </div>
    <div v-if="$slots.default" class="heading-actions enter" style="--i: 2">
      <slot />
    </div>
  </header>
</template>

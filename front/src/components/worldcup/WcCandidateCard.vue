<script setup>
import WcPhoto from './WcPhoto.vue'
import WcTags from './WcTags.vue'
import WcWhy from './WcWhy.vue'

// 리포트의 관광지 카드 (순위 · 사진 · 취향 근거)
defineProps({
  candidate: { type: Object, required: true },
  label: { type: String, required: true },
  preferences: { type: Array, default: () => [] },
})
</script>

<template>
  <article class="wc-saved-card">
    <WcPhoto :candidate="candidate" />
    <div class="wc-saved-body">
      <span class="wc-rank">{{ label }}</span>
      <h3>{{ candidate.title }}</h3>
      <span class="wc-address">{{ candidate.addr || candidate.contentType }}</span>
      <WcTags :candidate="candidate" :preferences="preferences" />
      <WcWhy :candidate="candidate" :preferences="preferences" />
    </div>
  </article>
</template>

<script setup>
import { computed } from 'vue'
import { matchedEvidence } from '@/utils/worldcup'

// 관광지 소개에서 찾은, 내가 고른 취향 표시 (없으면 '새로운 취향')
const props = defineProps({ candidate: { type: Object, required: true }, preferences: { type: Array, default: () => [] } })
const matched = computed(() => matchedEvidence(props.candidate, props.preferences))
</script>

<template>
  <span class="wc-tags">
    <span v-for="e in matched" :key="e.value + e.keyword" class="wc-tag">{{ e.label }}</span>
    <span v-if="matched.length === 0" class="wc-tag is-new">새로운 취향</span>
  </span>
</template>

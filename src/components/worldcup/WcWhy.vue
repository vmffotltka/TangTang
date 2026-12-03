<script setup>
import { computed } from 'vue'
import { highlightParts, matchedEvidence } from '@/utils/worldcup'

// "왜 내 취향과 맞을까?" - 관광지 소개 글에 실제로 나온 표현과 그 표현이 이어진 취향
const props = defineProps({ candidate: { type: Object, required: true }, preferences: { type: Array, default: () => [] } })
const matched = computed(() => matchedEvidence(props.candidate, props.preferences))
</script>

<template>
  <p v-if="matched.length === 0" class="wc-why-empty">소개 글에서 고른 취향과 바로 이어지는 표현은 없었어요.</p>
  <details v-else class="wc-why">
    <summary><span>왜 내 취향과 맞을까?</span><small>{{ candidate.overview ? '소개 글' : '이름' }}에서 찾은 근거 {{ matched.length }}개</small></summary>
    <ul>
      <li v-for="e in matched" :key="e.value + e.keyword">
        <span class="wc-tag">{{ e.label }}</span>
        <p>“<template v-for="(part, i) in highlightParts(e.quote, e.keyword)" :key="i"><mark v-if="part.mark">{{ part.text }}</mark><template v-else>{{ part.text }}</template></template>”</p>
      </li>
    </ul>
    <p class="wc-why-foot">
      {{ candidate.overview ? '관광지 소개 글에 표시한 표현이 있어서 고른 취향과 연결했어요.' : '등록된 소개 글이 없어서 관광지 이름에 나온 표현으로 연결했어요.' }} · {{ candidate.source }}
    </p>
  </details>
</template>

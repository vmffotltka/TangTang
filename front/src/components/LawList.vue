<script setup>
/** 법령 검색 결과 (GET /api/legal/search 의 items) - 인용 표기는 국가법령정보센터 원문으로 연결됩니다. */
defineProps({
  laws: { type: Array, required: true },
  compact: { type: Boolean, default: false },
})
</script>

<template>
  <ul :class="['law-list', { compact }]">
    <li v-for="l in laws" :key="l.ref">
      <div class="row">
        <a :href="l.url" target="_blank" rel="noopener" class="ref">{{ l.ref }}</a>
        <span v-if="l.title" class="muted small">{{ l.title }}</span>
      </div>
      <p v-if="!compact" class="small body">{{ l.content }}</p>
      <p v-if="!compact" class="row small muted">
        <span v-if="l.keywordScore != null" class="badge outline">키워드 {{ l.keywordScore.toFixed(2) }}</span>
        <span v-if="l.semanticScore != null" class="badge outline">의미 {{ l.semanticScore.toFixed(2) }}</span>
      </p>
    </li>
  </ul>
</template>

<style scoped>
.law-list { list-style: none; padding: 0; margin: 0; display: grid; gap: 12px; }
.law-list li { border-left: 3px solid var(--line); padding-left: 12px; }
.compact { gap: 8px; }
.compact li { padding-left: 10px; }
.ref { font-weight: 800; color: var(--brown); }
.body { color: var(--ink-2); line-height: 1.6; margin: 4px 0; }
</style>

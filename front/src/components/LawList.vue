<script setup>
import LawSource from "./LawSource.vue";

/** 법령 검색 결과 (GET /api/legal/search 의 items) - 인용 표기는 국가법령정보센터 원문으로 연결됩니다. */
defineProps({
  laws: { type: Array, required: true },
  compact: { type: Boolean, default: false },
});
const safeUrl = (value) => {
  try {
    const url = new URL(value);
    return ["https:", "http:"].includes(url.protocol) ? url.href : null;
  } catch {
    return null;
  }
};
</script>

<template>
  <ul :class="['law-list', { compact }]">
    <li v-for="l in laws" :key="l.ref">
      <div class="row">
        <a
          v-if="compact && safeUrl(l.url)"
          :href="safeUrl(l.url)"
          target="_blank"
          rel="noopener"
          class="ref"
          >{{ l.ref }}</a><strong v-else>{{ l.ref }}</strong>
        <span v-if="l.title" class="muted small">{{ l.title }}</span>
      </div>
      <p v-if="!compact" class="small body">{{ l.content }}</p>
      <LawSource v-if="!compact" :law="l" />
    </li>
  </ul>
</template>

<style scoped>
.law-list {
  list-style: none;
  padding: 0;
  margin: 0;
  display: grid;
  gap: 12px;
}
.law-list li {
  border-left: 3px solid var(--line);
  padding-left: 12px;
}
.compact {
  gap: 8px;
}
.compact li {
  padding-left: 10px;
}
.ref {
  font-weight: 800;
  color: var(--brown);
}
.body {
  color: var(--ink-2);
  line-height: 1.6;
  margin: 4px 0;
}
</style>

<script setup>
import { computed } from "vue";

const props = defineProps({ law: { type: Object, required: true } });
const source = computed(() => {
  try {
    const url = new URL(props.law.url);
    if (!["https:", "http:"].includes(url.protocol)) return null;
    const name = /(^|\.)law\.go\.kr$/.test(url.hostname)
      ? "국가법령정보센터"
      : url.hostname;
    return { href: url.href, name };
  } catch {
    return null;
  }
});
</script>

<template>
  <a
    v-if="source"
    class="law-source"
    :href="source.href"
    target="_blank"
    rel="noopener noreferrer"
    :aria-label="`출처 · ${source.name} · ${law.ref} 원문 보기 (새 탭)`"
    ><slot>출처 · {{ source.name }} · {{ law.ref }} 원문 보기 ↗</slot></a
  >
</template>

<style scoped>
.law-source {
  display: block;
  width: fit-content;
  margin-top: 6px;
  color: var(--brown);
  font-size: 0.83rem;
  font-weight: 700;
  text-decoration: underline;
  text-underline-offset: 3px;
  overflow-wrap: anywhere;
}
</style>

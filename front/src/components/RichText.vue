<script setup>
/**
 * AI 답변 본문 - 문단 · 번호 목록 · 글머리표 · 굵게를 읽기 좋게 그립니다.
 * 마크다운을 HTML 문자열로 바꾸지 않고 Vue 노드로만 만들어, 모델이 쓴 태그가 실행될 일이 없습니다.
 * cursor 를 주면 마지막 줄 끝에 입력 중 표시(▍)를 붙입니다 (스트리밍).
 */
import { computed, h } from "vue";
import { richBlocks } from "@/utils/richText";

const props = defineProps({
  text: { type: String, default: "" },
  cursor: Boolean,
});
const blocks = computed(() => richBlocks(props.text));

const inline = (parts) =>
  parts.map((p) => (p.bold ? h("strong", p.text) : p.text));
const lines = (list) =>
  list.flatMap((parts, i) => (i ? [h("br"), ...inline(parts)] : inline(parts)));

function Render() {
  const all = blocks.value;
  const caret = () =>
    props.cursor
      ? [h("span", { class: "typing-cursor", "aria-hidden": "true" }, "▍")]
      : [];
  const out = all.map((b, bi) => {
    const tail = bi === all.length - 1 ? caret() : [];
    if (b.type === "h")
      return h("p", { class: "rt-heading" }, [...inline(b.parts), ...tail]);
    if (b.type === "p") return h("p", [...lines(b.lines), ...tail]);
    return h(
      b.type,
      b.type === "ol" && b.start !== 1 ? { start: b.start } : null,
      b.items.map((item, ii) =>
        h("li", [...lines(item), ...(ii === b.items.length - 1 ? tail : [])]),
      ),
    );
  });
  if (!all.length && props.cursor) out.push(h("p", caret()));
  return h("div", { class: "rich-text" }, out);
}
</script>

<template><Render /></template>

<style scoped>
.rich-text {
  overflow-wrap: anywhere;
  word-break: keep-all;
}
.rich-text :deep(p),
.rich-text :deep(ol),
.rich-text :deep(ul) {
  margin: 0;
}
.rich-text :deep(* + p),
.rich-text :deep(* + ol),
.rich-text :deep(* + ul) {
  margin-top: 0.7em;
}
.rich-text :deep(ol),
.rich-text :deep(ul) {
  display: grid;
  gap: 0.55em;
  padding-left: 1.35em;
}
.rich-text :deep(li) {
  padding-left: 0.15em;
}
.rich-text :deep(li::marker) {
  color: var(--green);
  font-weight: 700;
}
.rich-text :deep(strong) {
  color: var(--brown-2);
  font-weight: 700;
}
.rich-text :deep(.rt-heading) {
  color: var(--brown-2);
  font-weight: 700;
}
</style>

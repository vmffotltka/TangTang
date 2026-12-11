<script setup>
import { STATUS } from "@/utils/format";
import { computed } from "vue";
const props = defineProps({
  status: String,
  summary: Boolean,
  consultationOnly: Boolean,
});
const ended = computed(() => ["SENTENCED", "CLOSED"].includes(props.status));
const text = computed(() =>
  props.consultationOnly
    ? ended.value
      ? "상담 종료"
      : "상담 중"
    : props.summary
      ? ended.value
        ? "재판 종료"
        : "진행 중"
      : STATUS[props.status]?.label || props.status,
);
const tone = computed(() =>
  props.summary || props.consultationOnly
    ? ended.value
      ? "ENDED"
      : "ACTIVE"
    : props.status,
);
</script>

<template>
  <span class="badge status-badge" :data-status="tone">{{ text }}</span>
</template>
<style scoped>
.status-badge {
  --status-bg: #edf0ef;
  --status-ink: #58675f;
  --status-line: #cad3ce;
  background:
    linear-gradient(150deg, #ffffff70, transparent 75%), var(--status-bg);
  border: 1px solid var(--status-line);
  color: var(--status-ink);
  border-radius: 999px;
  box-shadow: inset 0 1px 0 #ffffff70;
  padding: 4px 10px;
  font-size: 0.75rem;
  font-weight: 600;
}
.status-badge::before {
  content: "";
  width: 5px;
  height: 5px;
  flex: none;
  border-radius: 50%;
  background: currentColor;
}
[data-status="CONSULTING"] {
  --status-bg: #e4eff8;
  --status-ink: #315d80;
  --status-line: #c0d2e0;
}
[data-status="ACTIVE"] {
  --status-bg: #e2efe7;
  --status-ink: #23583e;
  --status-line: #b7cfc0;
}
[data-status="ENDED"],
[data-status="CLOSED"] {
  --status-bg: #e5e9ed;
  --status-ink: #4b5b69;
  --status-line: #c0cad3;
}
[data-status="ARGUING"] {
  --status-bg: #f6ecd6;
  --status-ink: #7a5822;
  --status-line: #ddc99f;
}
[data-status="DELIBERATING"] {
  --status-bg: #ede7f4;
  --status-ink: #665080;
  --status-line: #d0c3df;
}
[data-status="JUDGING"] {
  --status-bg: #e0eeea;
  --status-ink: #2b6659;
  --status-line: #b6d0c6;
}
[data-status="SENTENCED"] {
  --status-bg: #214936;
  --status-ink: #f4f8f5;
  --status-line: #476d55;
  background: var(--metal-dark);
}
</style>

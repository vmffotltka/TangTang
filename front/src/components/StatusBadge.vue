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
  background: var(--status-bg);
  color: var(--status-ink);
  border-radius: 999px;
  padding: 4px 10px;
  font-size: 0.82rem;
  font-weight: 700;
}
.status-badge::before {
  content: "";
  width: 6px;
  height: 6px;
  flex: none;
  border-radius: 50%;
  background: currentColor;
}
[data-status="CONSULTING"] {
  --status-bg: #e4eff8;
  --status-ink: #315d80;
}
[data-status="ACTIVE"] {
  --status-bg: #e2efe7;
  --status-ink: #23583e;
}
[data-status="ENDED"],
[data-status="CLOSED"] {
  --status-bg: #e5e9ed;
  --status-ink: #4b5b69;
}
[data-status="ARGUING"] {
  --status-bg: #f6ecd6;
  --status-ink: #7a5822;
}
[data-status="DELIBERATING"] {
  --status-bg: #ede7f4;
  --status-ink: #665080;
}
[data-status="JUDGING"] {
  --status-bg: #e0eeea;
  --status-ink: #2b6659;
}
[data-status="SENTENCED"] {
  --status-bg: #214936;
  --status-ink: #f4f8f5;
}
</style>

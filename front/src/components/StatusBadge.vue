<script setup>
import { STATUS } from "@/utils/format";
defineProps({ status: String });
</script>

<template>
  <span class="badge status-badge" :data-status="status">{{
    STATUS[status]?.label || status
  }}</span>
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

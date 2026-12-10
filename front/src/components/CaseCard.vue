<script setup>
import { computed } from 'vue'
import StatusBadge from './StatusBadge.vue'
import { rulingLabel, remaining, formatDate } from '@/utils/format'

const props = defineProps({ c: { type: Object, required: true } })
const to = computed(() => (props.c.status === 'SENTENCED' ? `/cases/${props.c.caseId}/verdict` : `/cases/${props.c.caseId}`))
</script>

<template>
  <RouterLink :to="to" :class="['card card-link case-card', 's-' + c.status]">
    <div class="row top">
      <StatusBadge :status="c.status" />
      <span class="badge outline">{{ c.category }}</span>
      <span v-if="c.type === 'PUBLIC'" class="badge amber">오늘의 사건</span>
      <span class="spacer" />
      <span class="muted small">{{ c.caseNo }}</span>
    </div>
    <h3>{{ c.title }}</h3>
    <p class="summary">{{ c.summary }}</p>
    <div class="row foot small">
      <template v-if="c.status === 'SENTENCED'">
        <span class="badge ink">{{ rulingLabel(c.ruling) }}</span>
        <span v-if="c.matched === false" class="badge red">민심과 엇갈림</span>
        <span v-else-if="c.matched" class="badge green">민심 일치</span>
      </template>
      <span v-else-if="c.status === 'DELIBERATING'" class="badge red">투표 {{ remaining(c.voteDeadline) }}</span>
      <span class="spacer" />
      <span class="muted">배심원 {{ c.voteCount ?? 0 }} · 흥미 {{ c.upCount }}</span>
      <span v-if="c.sentencedAt" class="muted">· {{ formatDate(c.sentencedAt) }}</span>
    </div>
  </RouterLink>
</template>

<style scoped>
.case-card { position: relative; display: flex; flex-direction: column; gap: 10px; height: 100%; overflow: hidden; }
.case-card::before { content: ''; position: absolute; top: 0; left: 0; right: 0; height: 3px; background: var(--accent, var(--line)); transform-origin: left; transform: scaleX(0.18); transition: transform var(--slow) var(--ease); }
.case-card:hover::before { transform: scaleX(1); }
.s-DELIBERATING { --accent: var(--seal); }
.s-SENTENCED { --accent: var(--ink); }
.s-ARGUING, .s-JUDGING { --accent: var(--amber); }
.s-CONSULTING { --accent: var(--p); }
.case-card h3 { font-family: var(--serif); font-size: 1.14rem; font-weight: 800; transition: color var(--fast) ease; }
.case-card:hover h3 { color: var(--brown); }
.summary { color: var(--ink-2); font-size: 0.93rem; display: -webkit-box; -webkit-line-clamp: 2; -webkit-box-orient: vertical; overflow: hidden; }
.foot { margin-top: auto; padding-top: 8px; border-top: 1px dashed var(--line); }
</style>

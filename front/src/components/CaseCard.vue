<script setup>
import { computed } from "vue";
import StatusBadge from "./StatusBadge.vue";
import AppIcon from "./ui/AppIcon.vue";
import { formatDate } from "@/utils/format";
import { caseDestination, caseAction } from "@/api/cases";
const props = defineProps({
  c: { type: Object, required: true },
  mine: Boolean,
});
const to = computed(() => caseDestination(props.c, props.mine));
</script>
<template>
  <RouterLink :to="to" class="case-card"
    ><div class="case-card-top">
      <span class="case-category">{{ c.category }}</span><StatusBadge
        :status="c.status"
        summary
        :consultation-only="c.type === 'CONSULT'"
      />
    </div>
    <span class="case-number">{{ c.caseNo || `사건 ${c.caseId}` }}</span>
    <h3>{{ c.title }}</h3>
    <p class="case-summary">{{ c.summary }}</p>
    <div class="case-card-foot">
      <span
        ><AppIcon
          :name="c.status === 'SENTENCED' ? 'document' : 'people'"
          :size="14"
        />{{
          c.type === "CONSULT"
            ? "비공개 상담"
            : c.status === "CLOSED"
              ? formatDate(c.closedAt)
              : c.status === "SENTENCED"
                ? formatDate(c.sentencedAt)
                : `배심원 ${c.voteCount ?? 0}명`
        }}</span
      ><span class="case-card-action"
        >{{
          mine
            ? caseAction(c)
            : c.status === "SENTENCED"
              ? "판결문 보기"
              : c.status === "CLOSED"
                ? "기록 보기"
                : "방청하기"
        }}<AppIcon name="arrow" :size="16"
      /></span></div
  ></RouterLink>
</template>
<style scoped>
.case-card {
  position: relative;
  display: flex;
  flex-direction: column;
  padding: 25px 26px 20px;
  background: linear-gradient(140deg, #fff 62%, #edf1ee);
  border: 1px solid var(--line);
  border-radius: var(--radius);
  box-shadow: inset 0 1px 0 #fff;
  min-height: 250px;
  transition:
    transform 0.25s,
    border-color 0.25s,
    box-shadow 0.25s;
}
.case-card:is(:hover, :focus-visible) {
  transform: translateY(-4px);
  border-color: var(--metal-line);
  box-shadow: var(--shadow-lift);
}
.case-card::before {
  content: "";
  position: absolute;
  top: -1px;
  left: 20px;
  right: 20px;
  height: 2px;
  background: linear-gradient(90deg, var(--green), #b9c8bf, #e5ebe7);
  transform: scaleX(0.12);
  transform-origin: left;
  opacity: 0.65;
  transition:
    transform 0.5s var(--ease),
    opacity 0.3s;
}
.case-card:is(:hover, :focus-visible)::before {
  transform: scaleX(1);
  opacity: 1;
}
.case-card:active {
  transform: translateY(-1px) scale(0.995);
}
.case-card-top {
  display: flex;
  align-items: center;
  justify-content: space-between;
  margin-bottom: 24px;
  gap: 12px;
}
.case-category {
  font-size: 0.74rem;
  font-weight: 600;
  color: var(--brown);
  display: flex;
  gap: 7px;
  align-items: center;
}
.case-category::before {
  content: "";
  display: block;
  width: 3px;
  height: 11px;
  background: linear-gradient(#748b7c, #c8d3cc, #355241);
  border-radius: 2px;
}
.case-number {
  color: var(--muted);
  font-size: 0.65rem;
  letter-spacing: 0.04em;
  margin-bottom: 5px;
}
.case-card h3 {
  font-size: 1.15rem;
  font-family: var(--serif);
  font-weight: 650;
  line-height: 1.6;
  display: -webkit-box;
  -webkit-line-clamp: 2;
  -webkit-box-orient: vertical;
  overflow: hidden;
}
.case-summary {
  margin: 12px 0 24px;
  color: var(--muted);
  font-size: 0.8rem;
  line-height: 1.8;
  display: -webkit-box;
  -webkit-line-clamp: 2;
  -webkit-box-orient: vertical;
  overflow: hidden;
}
.case-card-foot {
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 12px;
  border-top: 1px solid var(--line);
  padding-top: 15px;
  margin-top: auto;
  font-size: 0.71rem;
  color: var(--muted);
}
.case-card-foot > span {
  display: flex;
  align-items: center;
  gap: 6px;
}
.case-card-action {
  color: var(--brown);
  font-weight: 550;
}
.case-card-action svg {
  transition: transform 0.2s;
}
.case-card:is(:hover, :focus-visible) .case-card-action svg {
  transform: translateX(3px);
}
@media (max-width: 640px) {
  .case-card {
    padding: 22px;
    min-height: 240px;
  }
  .case-card-top {
    margin-bottom: 20px;
  }
}
</style>

<script setup>
import { computed } from "vue";
import StatusBadge from "./StatusBadge.vue";
import AppIcon from "./ui/AppIcon.vue";
import CategoryMark from "./CategoryMark.vue";
import CourtCharacter from "./court/CourtCharacter.vue";
import { formatDate, personName } from "@/utils/format";
import { caseDestination, caseAction } from "@/api/cases";
const props = defineProps({
  c: { type: Object, required: true },
  mine: Boolean,
});
const to = computed(() => caseDestination(props.c, props.mine));
const consult = computed(() => props.c.type === "CONSULT");
const ended = computed(() => ["SENTENCED", "CLOSED"].includes(props.c.status));
/** 끝난 재판은 판사, 진행 중이면 원고와 피고, 상담은 내 변호사 */
const cast = computed(() =>
  consult.value ? ["P"] : ended.value ? ["J"] : ["P", "D"],
);
/** 작성자(원고)와 상대(피고) - 법정 화면과 같은 이름 규칙 */
const parties = computed(() => {
  const c = props.c;
  if (consult.value)
    return [["의뢰인", personName(c.plaintiffNickname) || "나"]];
  if (c.type === "PUBLIC" && !c.plaintiffNickname)
    return [
      ["원고", "입장 A"],
      ["피고", "입장 B"],
    ];
  return [
    ["원고", personName(c.plaintiffNickname) || "익명의 원고"],
    ["피고", personName(c.defendantNickname) || "응답 대기"],
  ];
});
const meta = computed(() => {
  const c = props.c;
  if (consult.value) return "나만 보는 상담";
  if (ended.value) return formatDate(c.sentencedAt || c.closedAt);
  if (c.voteCount) return `배심원 ${c.voteCount}명 참여`;
  return c.type === "PRIVATE" ? "우리끼리 보는 재판" : "배심원을 기다려요";
});
</script>
<template>
  <RouterLink :to="to" class="case-card">
    <div :class="['scene', { ended, consult }]" aria-hidden="true">
      <CourtCharacter v-for="role in cast" :key="role" :role="role" />
      <CategoryMark :name="c.category" />
    </div>
    <div class="labels">
      <StatusBadge
        :status="c.status"
        summary
        :consultation-only="consult"
      /><span>{{ c.category }}</span>
    </div>
    <h3>{{ c.title }}</h3>
    <p class="parties">
      <template v-for="([role, name], i) in parties" :key="role"
        ><i v-if="i" aria-hidden="true">vs</i
        ><span :class="['party', role === '피고' ? 'd' : 'p']"
          ><small>{{ role }}</small><b>{{ name }}</b></span
        ></template
      >
    </p>
    <div class="foot">
      <span>{{ meta }}</span><span class="go"
        >{{ mine ? caseAction(c) : ended ? "결과 보기" : "구경하기"
        }}<AppIcon name="arrow" :size="18"
      /></span>
    </div>
  </RouterLink>
</template>
<style scoped>
.case-card {
  display: flex;
  flex-direction: column;
  overflow: hidden;
  border-radius: var(--radius);
  background: #fff;
  box-shadow: 0 0 0 1px var(--line);
  transition:
    translate 0.25s var(--ease),
    box-shadow 0.25s;
}
.case-card:is(:hover, :focus-visible) {
  translate: 0 -5px;
  box-shadow:
    0 0 0 1px var(--line-strong),
    0 18px 34px #142c2320;
}
.scene {
  position: relative;
  display: flex;
  align-items: flex-end;
  justify-content: space-around;
  height: 148px;
  padding: 0 9%;
  overflow: hidden;
  background: linear-gradient(#2f5c4a 78%, #1b3a2d 78%);
}
.scene .character {
  width: 118px;
  margin-bottom: -10px;
}
.scene.ended {
  background: linear-gradient(#dfe8e2 78%, #c5d3ca 78%);
}
.scene.consult {
  background: linear-gradient(#f3e8d0 78%, #e2cfa6 78%);
}
.scene .category-mark {
  position: absolute;
  top: 34px;
  left: 50%;
  width: 54px;
  translate: -50%;
  rotate: -6deg;
  transition: rotate 0.3s var(--ease);
}
.case-card:is(:hover, :focus-visible) .category-mark {
  rotate: 8deg;
}
.scene:is(.ended, .consult) .category-mark {
  left: 78%;
  top: 46px;
  --mark: #fff;
}
/* 목록에 많이 놓이므로 가리킬 때만 움직입니다. */
.case-card :deep(.character *) {
  animation-play-state: paused;
}
.case-card:is(:hover, :focus-visible) :deep(.character *) {
  animation-play-state: running;
}
.labels {
  display: flex;
  align-items: center;
  gap: 10px;
  padding: 18px 22px 0;
  color: var(--muted);
  font-size: 0.88rem;
  font-weight: 600;
}
.case-card h3 {
  min-height: 2.9em;
  margin: 10px 22px 10px;
  font-size: 1.2rem;
  font-weight: 750;
  line-height: 1.45;
  display: -webkit-box;
  -webkit-line-clamp: 2;
  -webkit-box-orient: vertical;
  overflow: hidden;
}
/* 작성자 · 상대 */
.parties {
  display: flex;
  align-items: center;
  flex-wrap: wrap;
  gap: 4px 8px;
  margin: 0 22px 16px;
  font-size: 0.86rem;
  min-width: 0;
}
.party {
  display: inline-flex;
  align-items: baseline;
  gap: 5px;
  min-width: 0;
  max-width: 100%;
}
.party small {
  flex: none;
  padding: 1px 6px;
  border-radius: 4px;
  background: var(--tint);
  color: var(--brown);
  font-size: 0.74rem;
  font-weight: 700;
}
.party.d small {
  background: #eceeed;
  color: var(--ink-2);
}
.party b {
  overflow: hidden;
  text-overflow: ellipsis;
  white-space: nowrap;
  font-weight: 650;
  color: var(--ink-2);
}
.parties i {
  color: var(--muted);
  font-size: 0.76rem;
  font-style: normal;
  font-weight: 700;
}
.foot {
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 12px;
  margin-top: auto;
  padding: 0 22px 20px;
  color: var(--muted);
  font-size: 0.88rem;
}
.go {
  display: flex;
  align-items: center;
  gap: 6px;
  color: var(--brown);
  font-weight: 700;
}
.go svg {
  transition: translate 0.2s;
}
.case-card:is(:hover, :focus-visible) .go svg {
  translate: 4px;
}
</style>

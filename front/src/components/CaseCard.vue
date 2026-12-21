<script setup>
import { computed } from "vue";
import StatusBadge from "./StatusBadge.vue";
import AppIcon from "./ui/AppIcon.vue";
import CategoryMark from "./CategoryMark.vue";
import CourtCharacter from "./court/CourtCharacter.vue";
import { CATEGORIES, formatDate, personName } from "@/utils/format";
import { caseDestination, caseAction } from "@/api/cases";
const props = defineProps({
  c: { type: Object, required: true },
  mine: Boolean,
});
const to = computed(() => caseDestination(props.c, props.mine));
const consult = computed(() => props.c.type === "CONSULT");
const voting = computed(
  () =>
    props.c.status === "DELIBERATING" &&
    new Date(props.c.voteDeadline).getTime() > Date.now(),
);
const ended = computed(() => ["SENTENCED", "CLOSED"].includes(props.c.status));
/** 분야마다 다른 방 - 벽 색 · 무늬 (모르는 분야는 생활) */
const cat = computed(() =>
  CATEGORIES.includes(props.c.category) ? props.c.category : "생활",
);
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
  <RouterLink :to="to" class="case-card" :data-cat="cat">
    <div :class="['scene', { ended, consult }]" aria-hidden="true">
      <CourtCharacter v-for="role in cast" :key="role" :role="role" />
      <CategoryMark :name="c.category" />
    </div>
    <div class="labels">
      <StatusBadge
        :status="c.status"
        summary
        :consultation-only="consult"
      /><span class="cat-chip">{{ c.category }}</span>
    </div>
    <h3>{{ c.title }}</h3>
    <p class="parties">
      <template v-for="([role, name], i) in parties" :key="role"
        ><i v-if="i" aria-hidden="true">vs</i
        ><span :class="['party', role === '피고' ? 'd' : 'p']"
          ><small>{{ role }}</small
          ><b>{{ name }}</b></span
        ></template
      >
    </p>
    <div class="foot">
      <span>{{ meta }}</span><span class="go"
        >{{
          mine
            ? caseAction(c)
            : ended
              ? "결과 보기"
              : voting
                ? "배심원 참여"
                : "구경하기"
        }}<AppIcon name="arrow" :size="18"
      /></span>
    </div>
  </RouterLink>
</template>
<style scoped>
/*
 * 분야별 방 - --wall(벽) · --floor(바닥) · --soft(끝난 재판 · 상담의 밝은 벽), 무늬는 mask 로 그려 색만 바꿉니다.
 * 모두 낮은 채도로 맞춰 사이트의 녹색 · 황동과 어울리게 했습니다.
 */
.case-card {
  --wall: #2f5c4a;
  --floor: #1b3a2d;
  --soft: #e3ece6;
  --pat: url("data:image/svg+xml,%3Csvg xmlns='http://www.w3.org/2000/svg' width='46' height='60'%3E%3Crect x='5' y='6' width='36' height='46' rx='2' fill='none' stroke='%23000' stroke-width='2'/%3E%3C/svg%3E");
  --pat-size: 46px 60px;
}
.case-card[data-cat="연애"] {
  --wall: #8e4a5c;
  --floor: #67303f;
  --soft: #f4e4e8;
  --pat: url("data:image/svg+xml,%3Csvg xmlns='http://www.w3.org/2000/svg' width='34' height='34'%3E%3Cpath d='M17 25c-5-3.5-7-6-7-8.5 0-2 1.6-3.5 3.5-3.5 1.4 0 2.6.8 3.5 2 .9-1.2 2.1-2 3.5-2 1.9 0 3.5 1.5 3.5 3.5 0 2.5-2 5-7 8.5z'/%3E%3C/svg%3E");
  --pat-size: 34px 34px;
}
.case-card[data-cat="직장"] {
  --wall: #34506e;
  --floor: #21364c;
  --soft: #e3e9f1;
  --pat: repeating-linear-gradient(90deg, #000 0 2px, transparent 2px 16px);
  --pat-size: auto;
}
.case-card[data-cat="음식"] {
  --wall: #a0573a;
  --floor: #763c25;
  --soft: #f6e7dd;
  --pat: url("data:image/svg+xml,%3Csvg xmlns='http://www.w3.org/2000/svg' width='24' height='24'%3E%3Crect width='12' height='24' opacity='.55'/%3E%3Crect width='24' height='12' opacity='.55'/%3E%3C/svg%3E");
  --pat-size: 24px 24px;
}
.case-card[data-cat="돈"] {
  --wall: #75612a;
  --floor: #54451b;
  --soft: #f3edda;
  --pat: url("data:image/svg+xml,%3Csvg xmlns='http://www.w3.org/2000/svg' width='30' height='30'%3E%3Ccircle cx='8' cy='8' r='5' fill='none' stroke='%23000' stroke-width='2'/%3E%3Ccircle cx='23' cy='23' r='5' fill='none' stroke='%23000' stroke-width='2'/%3E%3C/svg%3E");
  --pat-size: 30px 30px;
}
.case-card[data-cat="가족"] {
  --wall: #6c4a36;
  --floor: #4c3324;
  --soft: #f0e6dd;
  --pat: url("data:image/svg+xml,%3Csvg xmlns='http://www.w3.org/2000/svg' width='26' height='26'%3E%3Cpath d='M13 4l5 9-5 9-5-9z'/%3E%3C/svg%3E");
  --pat-size: 26px 26px;
}
.case-card[data-cat="친구"] {
  --wall: #2b6a6d;
  --floor: #1c4b4e;
  --soft: #dfeeee;
  --pat: url("data:image/svg+xml,%3Csvg xmlns='http://www.w3.org/2000/svg' width='38' height='32'%3E%3Cpath d='M7 6h15a3 3 0 0 1 3 3v6a3 3 0 0 1-3 3h-9l-4 3.5V18H7a3 3 0 0 1-3-3V9a3 3 0 0 1 3-3z'/%3E%3C/svg%3E");
  --pat-size: 38px 32px;
}
.case-card[data-cat="이웃"] {
  --wall: #874a3b;
  --floor: #613226;
  --soft: #f2e4df;
  --pat: url("data:image/svg+xml,%3Csvg xmlns='http://www.w3.org/2000/svg' width='32' height='16'%3E%3Cpath d='M0 0h32v1.5H0zM0 8h32v1.5H0zM16 1h1.5v7H16zM0 9h1.5v7H0z'/%3E%3C/svg%3E");
  --pat-size: 32px 16px;
}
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
  background: linear-gradient(var(--wall) 78%, var(--floor) 78%);
  --pat-ink: #ffffff13;
}
/* 벽 무늬 - 바닥 위까지만 */
.scene::before {
  content: "";
  position: absolute;
  inset: 0 0 22%;
  background: var(--pat-ink);
  -webkit-mask: var(--pat) 0 0 / var(--pat-size) repeat;
  mask: var(--pat) 0 0 / var(--pat-size) repeat;
  transition: translate 0.6s var(--ease);
}
.case-card:is(:hover, :focus-visible) .scene::before {
  translate: 0 -4px;
}
.scene > * {
  position: relative;
}
.scene .character {
  width: 118px;
  margin-bottom: -10px;
}
/* 끝난 재판 · 상담은 같은 방의 밝은 벽 */
.scene:is(.ended, .consult) {
  background: linear-gradient(
    var(--soft) 78%,
    color-mix(in srgb, var(--soft), var(--wall) 22%) 78%
  );
  --pat-ink: color-mix(in srgb, var(--wall) 11%, transparent);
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
  --mark-2: color-mix(in srgb, var(--wall) 45%, #fff);
  --mark-line: var(--wall);
}
/* 목록에 많이 놓이므로 가리킬 때만 움직입니다. */
.case-card :deep(.character *) {
  animation-play-state: paused;
}
.case-card:is(:hover, :focus-visible) :deep(.character *) {
  animation-play-state: running;
}
.cat-chip {
  padding: 2px 9px;
  border-radius: 999px;
  background: var(--soft);
  color: var(--wall);
  font-weight: 700;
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

<script setup>
import { computed } from "vue";
import { tierOf } from "@/utils/jury";

/** 배심원 등급 배지 - 토론창 · 랭킹 · 결과 카드에서 같은 모양으로 씁니다. */
const props = defineProps({
  elo: [Number, String],
  showScore: Boolean,
  size: { type: String, default: "sm" },
});
const tier = computed(() => tierOf(props.elo));
</script>

<template>
  <span
    :class="['tier', `tier-${tier.key}`, `tier-${size}`]"
    :title="`${tier.name} · 논리력 ${elo}`"
    ><span class="gem" aria-hidden="true" />{{
      size === "sm" ? tier.short : tier.name
    }}<b v-if="showScore">{{ elo }}</b></span
  >
</template>

<style scoped>
.tier {
  display: inline-flex;
  align-items: center;
  gap: 5px;
  border-radius: 99px;
  padding: 2px 9px 2px 7px;
  font-size: 0.74rem;
  font-weight: 700;
  line-height: 1.5;
  white-space: nowrap;
  border: 1px solid transparent;
}
.tier-md {
  font-size: 0.86rem;
  padding: 4px 12px 4px 9px;
}
.tier b {
  font-variant-numeric: tabular-nums;
  font-weight: 800;
  opacity: 0.8;
}
.gem {
  width: 8px;
  height: 8px;
  rotate: 45deg;
  border-radius: 2px;
  background: currentColor;
}
.tier-md .gem {
  width: 10px;
  height: 10px;
}
.tier-trainee {
  color: #6c7671;
  background: #eef1ef;
}
.tier-juror {
  color: #315b49;
  background: #e5eee9;
}
.tier-senior {
  color: #1f6a5a;
  background: #dcefe9;
  border-color: #b9ddd3;
}
.tier-chief {
  color: #7a5b1f;
  background: #f6ecd6;
  border-color: #e5d0a2;
}
.tier-foreman {
  color: #fff;
  background: linear-gradient(120deg, #8a6a2c, #c9a55b 45%, #8a6a2c);
  background-size: 200% 100%;
  animation: shine 3.2s linear infinite;
}
.tier-foreman .gem {
  background: #fff6dc;
  box-shadow: 0 0 6px #fff3c4;
}
@keyframes shine {
  to {
    background-position: -200% 0;
  }
}
@media (prefers-reduced-motion: reduce) {
  .tier-foreman {
    animation: none;
  }
}
</style>

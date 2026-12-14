<script setup>
import { onBeforeUnmount, ref, watch } from "vue";
import CourtCharacter from "./CourtCharacter.vue";

/** 캐릭터가 한 번에 하나만 물어보는 화면. 접수 · 입장 · 초대 · 로그인에서 함께 씁니다. */
const props = defineProps({
  role: { type: String, default: "J" },
  title: { type: String, required: true },
  hint: String,
  step: Number,
  steps: Number,
});
const talking = ref(false);
let timer;
watch(
  () => props.title,
  () => {
    talking.value = true;
    clearTimeout(timer);
    timer = setTimeout(() => (talking.value = false), 1300);
  },
  { immediate: true },
);
onBeforeUnmount(() => clearTimeout(timer));
</script>
<template>
  <div class="ask">
    <div class="ask-stage">
      <p v-if="steps" class="progress">
        <span class="sr-only">{{ steps }}단계 중 {{ step }}단계</span
        ><i
          v-for="n in steps"
          :key="n"
          :class="{ on: n <= step }"
          aria-hidden="true"
        />
      </p>
      <div class="speaker">
        <CourtCharacter :role="role" :talking="talking" />
      </div>
      <div :key="title" class="bubble">
        <h1>{{ title }}</h1>
        <p v-if="hint">{{ hint }}</p>
      </div>
    </div>
    <div class="ask-body"><slot /></div>
  </div>
</template>
<style scoped>
.ask {
  width: min(720px, 100%);
  margin-inline: auto;
  border-radius: 24px;
  overflow: hidden;
  background: #fff;
  box-shadow: 0 0 0 1px var(--line);
}
.ask-stage {
  position: relative;
  display: grid;
  grid-template-columns: 168px 1fr;
  align-items: end;
  gap: 26px;
  min-height: 214px;
  overflow: hidden;
  padding: 40px 36px 0 28px;
  background: linear-gradient(#24493a 84%, #14291f 84%);
}
.progress {
  position: absolute;
  inset: 18px 28px auto;
  display: flex;
  gap: 6px;
}
.progress i {
  flex: 1;
  height: 6px;
  border-radius: 6px;
  background: #ffffff2b;
  transition: background 0.3s;
}
.progress i.on {
  background: #ecd6ac;
}
.speaker {
  margin-bottom: 0;
}
.bubble {
  position: relative;
  align-self: center;
  justify-self: start;
  padding: 18px 24px;
  border-radius: 20px;
  background: #fff;
  animation: pop-in 0.3s var(--ease) both;
}
.bubble::before {
  content: "";
  position: absolute;
  right: 100%;
  top: 50%;
  margin-top: -8px;
  border: solid transparent;
  border-width: 9px 15px 9px 0;
  border-right-color: #fff;
}
.bubble h1 {
  font-size: 1.6rem;
  line-height: 1.35;
  text-wrap: balance;
}
.bubble p {
  margin-top: 5px;
  color: var(--ink-2);
}
.ask-body {
  padding: 34px 36px 36px;
}
@keyframes pop-in {
  from {
    opacity: 0;
    transform: translateX(-10px) scale(0.95);
  }
}
@media (max-width: 640px) {
  .ask {
    border-radius: 20px;
  }
  .ask-stage {
    grid-template-columns: 96px 1fr;
    gap: 16px;
    min-height: 168px;
    padding: 36px 16px 0 10px;
  }
  .progress {
    inset: 14px 16px auto;
  }
  .bubble {
    padding: 13px 16px;
    margin-bottom: 26px;
  }
  .bubble h1 {
    font-size: 1.22rem;
  }
  .bubble p {
    font-size: 0.9rem;
  }
  .ask-body {
    padding: 24px 20px 22px;
  }
}
</style>

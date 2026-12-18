<script setup>
import { computed, onBeforeUnmount, onMounted, ref } from "vue";
import http from "@/api/http";
import AppButton from "@/components/ui/AppButton.vue";
import CourtCharacter from "./CourtCharacter.vue";
import { ROUND } from "@/utils/format";
import { stripMarkdown as md } from "@/utils/richText";

/**
 * 작전 회의 - 휴정 때 내 변호사가 판세를 귓속말하고 다음 변론의 작전 3가지를 제안합니다.
 * 하나를 고르거나, 변호사의 질문에 답해 사실을 더 알려 주거나, 그냥 맡깁니다. 상대는 내 작전을 볼 수 없습니다.
 */
const props = defineProps({
  id: { type: [String, Number], required: true },
  side: { type: String, required: true },
  /** 서버의 작전 회의 상태 (round, ready, opponentReady, opponentAi, opensAt) */
  huddle: { type: Object, required: true },
});
const emit = defineEmits(["started"]);
const plan = ref(null),
  loading = ref(true),
  busy = ref(false),
  error = ref(""),
  picked = ref(-1),
  note = ref(""),
  now = ref(Date.now());
let timer;
const ready = computed(() => props.huddle.ready);
const next = computed(() => ROUND[props.huddle.round + 1]);
const opensAt = computed(() =>
  props.huddle.opensAt ? new Date(props.huddle.opensAt).getTime() : 0,
);
const waitLeft = computed(() =>
  Math.max(0, Math.ceil((opensAt.value - now.value) / 1000)),
);
const instruction = computed(() => {
  const order = plan.value?.options?.[picked.value]?.order || "";
  const told = note.value.trim();
  if (!told) return order;
  return order ? `${order}\n추가로 알려 드려요: ${told}` : told;
});

async function load() {
  loading.value = true;
  error.value = "";
  try {
    plan.value = await http.post(`/cases/${props.id}/huddle`);
  } catch (e) {
    error.value = e.message;
  } finally {
    loading.value = false;
  }
}
async function send(text) {
  if (busy.value) return;
  busy.value = true;
  error.value = "";
  try {
    const res = await http.post(`/cases/${props.id}/arguments/instruction`, {
      instruction: text || null,
    });
    emit("started", !res.waiting);
  } catch (e) {
    error.value = e.message;
  } finally {
    busy.value = false;
  }
}
async function startNow() {
  if (busy.value) return;
  busy.value = true;
  error.value = "";
  try {
    const res = await http.post(`/cases/${props.id}/arguments/next`);
    if (res.waiting) error.value = "아직 상대를 조금 더 기다려야 해요.";
    emit("started", !res.waiting);
  } catch (e) {
    error.value = e.message;
  } finally {
    busy.value = false;
  }
}
onMounted(() => {
  if (!ready.value) load();
  else loading.value = false;
  timer = setInterval(() => (now.value = Date.now()), 1000);
});
onBeforeUnmount(() => clearInterval(timer));
</script>

<template>
  <section class="huddle" aria-label="작전 회의">
    <header>
      <span class="avatar"
        ><CourtCharacter :role="side" :talking="loading"
      /></span>
      <div>
        <small>휴정 · 작전 회의</small>
        <b>{{ next }} 전에, 내 변호사가 귓속말해요</b>
      </div>
    </header>

    <template v-if="ready">
      <p class="whisper">
        {{
          huddle.opponentReady || huddle.opponentAi
            ? "작전을 전했어요. 곧 다음 변론이 시작돼요."
            : "작전을 전했어요. 상대가 작전을 짜는 중이에요."
        }}
      </p>
      <div v-if="!huddle.opponentReady && !huddle.opponentAi" class="waiting">
        <span v-if="waitLeft > 600">상대를 기다리고 있어요.</span
        ><span v-else-if="waitLeft > 0"
          >{{ Math.floor(waitLeft / 60) }}:{{
            String(waitLeft % 60).padStart(2, "0")
          }}
          뒤에는 기다리지 않고 시작할 수 있어요.</span
        ><AppButton
          v-else
          variant="secondary"
          size="sm"
          :loading="busy"
          trailing="arrow"
          @click="startNow"
          >기다리지 않고 시작</AppButton
        >
      </div>
    </template>

    <div v-else-if="loading" class="thinking" role="status">
      <i v-for="n in 3" :key="n" />변호사가 기록을 넘겨보고 있어요
    </div>

    <template v-else-if="plan">
      <p class="whisper">“{{ md(plan.read) }}”</p>
      <div class="options" role="radiogroup" aria-label="작전 고르기">
        <button
          v-for="(o, i) in plan.options"
          :key="i"
          type="button"
          role="radio"
          :aria-checked="picked === i"
          :class="{ picked: picked === i }"
          @click="picked = picked === i ? -1 : i"
        >
          <b>{{ md(o.title) }}</b>
          <span>{{ md(o.order) }}</span>
        </button>
      </div>
      <label class="ask">
        <span>{{ plan.question || "변호사에게 더 알려 줄 것이 있나요?" }}</span>
        <textarea
          v-model="note"
          class="textarea"
          rows="2"
          maxlength="150"
          placeholder="알려 주면 다음 변론에 넣을게요. (선택)"
        />
      </label>
      <div class="actions">
        <AppButton
          :disabled="!instruction"
          :loading="busy"
          trailing="arrow"
          @click="send(instruction)"
          >이 작전으로 가요</AppButton
        ><AppButton variant="ghost" :disabled="busy" @click="send(null)"
          >변호사에게 맡기기</AppButton
        >
      </div>
      <small class="private">상대는 내 작전을 볼 수 없어요.</small>
    </template>
    <p v-if="error" class="error" role="alert">
      {{ error }}
      <button v-if="!plan && !ready" class="text-link" @click="load">
        다시 불러오기
      </button>
    </p>
  </section>
</template>

<style scoped>
.huddle {
  width: 100%;
  display: grid;
  gap: 12px;
  padding: 16px 18px 18px;
  border-radius: 12px;
  background: var(--gold-soft);
  text-align: left;
  animation: lift 0.35s var(--ease);
}
header {
  display: flex;
  align-items: center;
  gap: 12px;
}
.avatar {
  width: 46px;
  height: 46px;
  flex: none;
  border-radius: 50%;
  overflow: hidden;
  background: var(--tint);
}
header small {
  display: block;
  color: var(--gold);
  font-size: 0.78rem;
  font-weight: 800;
  letter-spacing: 0.04em;
}
header b {
  font-size: 1rem;
}
.whisper {
  color: var(--ink);
  font-size: 1.02rem;
  font-weight: 600;
  line-height: 1.55;
}
.options {
  display: grid;
  grid-template-columns: repeat(3, 1fr);
  gap: 9px;
}
.options button {
  display: grid;
  align-content: start;
  gap: 4px;
  padding: 12px 14px;
  border: 1.5px solid var(--line-strong);
  border-radius: 10px;
  background: #fff;
  color: var(--ink);
  text-align: left;
  transition:
    transform 0.15s var(--ease),
    border-color 0.15s;
}
.options button:hover {
  transform: translateY(-2px);
  border-color: var(--green);
}
.options b {
  color: var(--brown);
  font-size: 0.95rem;
}
.options span {
  color: var(--ink-2);
  font-size: 0.86rem;
  line-height: 1.45;
}
.options .picked {
  border-color: var(--brown);
  background: var(--brown);
  color: #fff;
}
.options .picked b,
.options .picked span {
  color: #fff;
}
.ask {
  display: grid;
  gap: 6px;
  font-size: 0.92rem;
  font-weight: 700;
}
.ask .textarea {
  min-height: 56px;
  font-weight: 400;
}
.actions {
  display: flex;
  flex-wrap: wrap;
  gap: 8px;
}
.private,
.waiting {
  color: var(--muted);
  font-size: 0.82rem;
}
.waiting {
  display: flex;
  align-items: center;
  gap: 10px;
  font-size: 0.9rem;
}
.thinking {
  display: flex;
  align-items: center;
  gap: 6px;
  color: var(--ink-2);
  font-weight: 600;
}
.thinking i {
  width: 8px;
  height: 8px;
  border-radius: 50%;
  background: var(--gold);
  animation: wait 0.9s ease-in-out infinite alternate;
}
.thinking i:nth-child(2) {
  animation-delay: 0.2s;
}
.thinking i:nth-child(3) {
  animation-delay: 0.4s;
  margin-right: 6px;
}
@keyframes wait {
  to {
    transform: translateY(-5px);
    opacity: 0.45;
  }
}
@keyframes lift {
  from {
    transform: translateY(8px);
    opacity: 0;
  }
}
@media (max-width: 760px) {
  .options {
    grid-template-columns: 1fr;
  }
}
@media (prefers-reduced-motion: reduce) {
  .huddle,
  .thinking i {
    animation: none;
  }
}
</style>

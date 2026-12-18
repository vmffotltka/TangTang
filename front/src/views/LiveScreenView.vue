<script setup>
import { computed, onBeforeUnmount, onMounted, ref, watch } from "vue";
import { useRoute } from "vue-router";
import QRCode from "qrcode";
import BrandWordmark from "@/components/BrandWordmark.vue";
import CategoryMark from "@/components/CategoryMark.vue";
import { useAuthStore } from "@/stores/auth";
import {
  CHOICES,
  choiceLabel,
  closeLive,
  deliberatingCases,
  openLiveCase,
  watchLive,
} from "@/api/live";

/** 발표 화면 - 프로젝터에 띄웁니다. 진행 버튼은 관리자에게만 보입니다. */
const route = useRoute();
const auth = useAuthStore();
const code = computed(() => String(route.params.code).toUpperCase());
const joinUrl = computed(() => `${window.location.origin}/live/${code.value}`);
const qr = ref("");
const state = ref(null);
const connected = ref(false);
const cases = ref([]);
const selected = ref("");
const busy = ref(false);
const error = ref("");
const showBars = ref(false);
let stop = null;

const phase = computed(() => state.value?.phase || "LOBBY");
const current = computed(() => state.value?.case || null);
const result = computed(() => state.value?.result || null);
const isHost = computed(() => auth.isAdmin);
const voteRate = computed(() => {
  const j = state.value?.jurors || 0;
  return j
    ? Math.min(100, Math.round(((state.value?.votes || 0) / j) * 100))
    : 0;
});
const bars = computed(() => {
  const t = result.value?.tally || {};
  const total = (t.P || 0) + (t.D || 0) + (t.SETTLE || 0);
  return CHOICES.map((c) => ({
    ...c,
    n: t[c.key] || 0,
    pct: total ? Math.round(((t[c.key] || 0) / total) * 100) : 0,
    ai: result.value?.ruling === c.key,
    top: result.value?.audience === c.key,
  }));
});

async function loadCases() {
  if (!isHost.value) return;
  try {
    const page = await deliberatingCases();
    cases.value = page.items || [];
    if (!cases.value.some((c) => String(c.caseId) === selected.value))
      selected.value = cases.value[0] ? String(cases.value[0].caseId) : "";
  } catch (e) {
    error.value = e.message;
  }
}

async function act(fn) {
  busy.value = true;
  error.value = "";
  try {
    await fn();
  } catch (e) {
    error.value = e.message;
  } finally {
    busy.value = false;
  }
}
const open = () =>
  act(async () => {
    await openLiveCase(code.value, Number(selected.value));
    await loadCases();
  });
const close = () => act(() => closeLive(code.value));

function fullscreen() {
  if (document.fullscreenElement) document.exitFullscreen();
  else document.documentElement.requestFullscreen?.();
}

// 공개 순간: 막대를 0 에서 채우기
watch(phase, (p, before) => {
  if (p === "REVEALED" && before !== "REVEALED") {
    showBars.value = false;
    setTimeout(() => (showBars.value = true), 120);
  }
  if (p !== "VOTING") loadCases();
});

onMounted(async () => {
  const svg = await QRCode.toString(joinUrl.value, {
    type: "svg",
    margin: 1,
    errorCorrectionLevel: "M",
    color: { dark: "#142c23", light: "#ffffff" },
  });
  qr.value = `data:image/svg+xml;charset=utf-8,${encodeURIComponent(svg)}`;
  stop = watchLive(
    code.value,
    (s) => {
      const first = !state.value;
      state.value = s;
      connected.value = true;
      if (first && s.phase === "REVEALED") showBars.value = true;
    },
    () => (connected.value = false),
  );
  loadCases();
});
onBeforeUnmount(() => stop?.());
</script>

<template>
  <div class="stage">
    <header class="top">
      <BrandWordmark inverse />
      <p class="title">라이브 배심</p>
      <ul class="stats" aria-live="polite">
        <li>
          <strong>{{ state?.jurors ?? 0 }}</strong> 명 입장
        </li>
        <li v-if="phase === 'VOTING'">
          <strong>{{ state?.votes ?? 0 }}</strong> 표
        </li>
        <li :class="['link', { off: !connected }]">
          {{
            connected ? `실시간 연결 ${state?.listeners ?? 0}` : "다시 연결 중…"
          }}
        </li>
      </ul>
      <button class="ghost" type="button" @click="fullscreen">전체 화면</button>
    </header>

    <div class="body">
      <!-- 입장 안내 -->
      <aside class="join">
        <img v-if="qr" class="qr" :src="qr" :alt="`입장 QR 코드: ${joinUrl}`" />
        <p class="join-code">{{ code }}</p>
        <p class="join-url">{{ joinUrl }}</p>
        <p class="join-hint">
          휴대폰 카메라로 찍고 이름만 적으면 배심원석에 앉습니다.
        </p>
      </aside>

      <main class="main">
        <!-- 대기 -->
        <section v-if="!current || phase === 'LOBBY'" class="lobby">
          <p class="eyebrow">AI 판사 vs 발표장 민심</p>
          <h1>QR 을 찍고<br />배심원석에 앉으세요</h1>
          <p class="big-count">
            <strong>{{ state?.jurors ?? 0 }}</strong> 명 입장
          </p>
        </section>

        <template v-else>
          <article class="case">
            <p class="eyebrow">
              <CategoryMark :name="current.category" />
              {{ current.caseNo || "사건" }} · {{ current.category }}
            </p>
            <h1>{{ current.title }}</h1>
            <p class="summary">{{ current.summary }}</p>
          </article>

          <section v-if="phase === 'VOTING'" class="voting">
            <div class="counter">
              <strong>{{ state.votes }}</strong>
              <span>표 / {{ state.jurors }}명</span>
            </div>
            <div class="meter" aria-hidden="true">
              <span :style="{ width: `${voteRate}%` }" />
            </div>
            <p class="blind">공개 전까지 누가 어느 쪽인지는 가려집니다</p>
            <TransitionGroup name="op" tag="ul" class="opinions">
              <li
                v-for="o in state.opinions || []"
                :key="`${o.name}-${o.opinion}`"
              >
                <strong>{{ o.name }}</strong> {{ o.opinion }}
              </li>
            </TransitionGroup>
          </section>

          <section v-else-if="phase === 'JUDGING'" class="judging">
            <div class="gavel" aria-hidden="true">⚖</div>
            <h2>투표 마감 · AI 판사가 판결문을 쓰는 중…</h2>
            <p>{{ state.votes }}표가 모였습니다</p>
          </section>

          <section
            v-else-if="phase === 'REVEALED' && result"
            class="verdict-reveal"
          >
            <p :class="['banner', { match: result.matched }]">
              {{
                result.audience == null
                  ? "발표장 표가 없습니다"
                  : result.matched
                    ? "민심과 AI 판결이 같았습니다"
                    : "민심과 AI 판결이 엇갈렸습니다"
              }}
            </p>
            <div class="bars">
              <div
                v-for="b in bars"
                :key="b.key"
                :class="['bar-row', b.key.toLowerCase(), { ai: b.ai }]"
              >
                <span class="label">{{ b.label }}</span>
                <span class="track"
                  ><span
                    class="fill"
                    :style="{ width: showBars ? `${b.pct}%` : '0%' }"
                /></span>
                <span class="num">{{ b.n }}표 · {{ b.pct }}%</span>
                <span v-if="b.ai" class="ai-tag">AI 판사</span>
              </div>
            </div>
            <p v-if="result.orderText" class="order">
              <span>주문</span> {{ result.orderText }}
            </p>
          </section>

          <section v-else-if="phase === 'FAILED'" class="judging">
            <h2>{{ state.error || "판결을 내리지 못했습니다." }}</h2>
          </section>
        </template>

        <!-- 족집게 배심원 -->
        <section
          v-if="state?.top?.length && phase !== 'VOTING' && phase !== 'JUDGING'"
          class="podium"
        >
          <h2>족집게 배심원 TOP 3</h2>
          <p class="podium-note">
            {{ state.rounds }}건 중 AI 판결을 맞힌 수 · 같으면 더 빨리 고른 사람
          </p>
          <ol>
            <li
              v-for="(t, i) in state.top"
              :key="t.memberId"
              :class="`rank-${i + 1}`"
            >
              <span class="medal">{{ i + 1 }}</span>
              <strong>{{ t.name }}</strong>
              <span>{{ t.hits }}/{{ state.rounds }} 적중</span>
            </li>
          </ol>
        </section>
      </main>
    </div>

    <!-- 진행자 -->
    <footer v-if="isHost" class="host">
      <template v-if="phase === 'VOTING'">
        <button class="btn primary" :disabled="busy" @click="close">
          마감 · 공개
        </button>
      </template>
      <template v-else-if="phase === 'FAILED'">
        <button class="btn primary" :disabled="busy" @click="close">
          다시 판결하기
        </button>
      </template>
      <template v-else-if="phase !== 'JUDGING'">
        <label for="live-case">띄울 사건 (심리 중인 공개 사건)</label>
        <select id="live-case" v-model="selected">
          <option v-if="!cases.length" value="">
            심리 중인 공개 사건이 없습니다
          </option>
          <option v-for="c in cases" :key="c.caseId" :value="String(c.caseId)">
            {{ c.caseNo || c.caseId }} · {{ c.title }}
          </option>
        </select>
        <button class="btn primary" :disabled="busy || !selected" @click="open">
          {{ current ? "다음 사건 띄우기" : "사건 띄우기" }}
        </button>
      </template>
      <span v-else class="host-wait">판결 중…</span>
      <p v-if="error" class="error" role="alert">{{ error }}</p>
    </footer>
  </div>
</template>

<style scoped>
.stage {
  min-height: 100vh;
  display: flex;
  flex-direction: column;
  background:
    radial-gradient(120% 80% at 80% 0%, #24493a 0, transparent 60%),
    var(--night);
  color: #f4efe4;
}
.top {
  display: flex;
  align-items: center;
  gap: 20px;
  padding: 18px 36px;
  border-bottom: 1px solid #ffffff14;
}
.title {
  margin: 0;
  color: var(--gold-2);
  font-weight: 700;
  letter-spacing: 0.08em;
}
.stats {
  display: flex;
  gap: 18px;
  list-style: none;
  margin: 0 0 0 auto;
  padding: 0;
  color: #cfd8d2;
}
.stats strong {
  color: #fff;
  font-size: 1.25rem;
  font-variant-numeric: tabular-nums;
}
.link::before {
  content: "";
  display: inline-block;
  width: 8px;
  height: 8px;
  border-radius: 50%;
  background: #6fcf97;
  margin-right: 6px;
}
.link.off::before {
  background: #e0a46b;
}
.ghost {
  font: inherit;
  background: transparent;
  color: #cfd8d2;
  border: 1px solid #ffffff2a;
  border-radius: 999px;
  padding: 6px 14px;
}
.body {
  flex: 1;
  display: grid;
  grid-template-columns: minmax(260px, 30%) 1fr;
  gap: 36px;
  padding: 24px 36px;
}
.join {
  align-self: start;
  background: #fff;
  color: var(--ink);
  border-radius: 22px;
  padding: 22px;
  text-align: center;
  box-shadow: 0 0 0 6px #a9916633;
}
.qr {
  width: 100%;
  height: auto;
  display: block;
}
.join-code {
  font-size: 2.6rem;
  font-weight: 800;
  letter-spacing: 0.16em;
  margin: 10px 0 0;
  color: var(--brown-2);
}
.join-url {
  margin: 4px 0 8px;
  font-size: 0.9rem;
  color: var(--muted);
  word-break: break-all;
}
.join-hint {
  margin: 0;
  color: var(--ink-2);
}
.main {
  min-width: 0;
  display: grid;
  gap: 18px;
  align-content: start;
}
.eyebrow {
  display: flex;
  gap: 8px;
  align-items: center;
  color: var(--gold-2);
  margin: 0 0 10px;
  font-size: 1.05rem;
}
.eyebrow :deep(.category-mark) {
  width: 24px;
  height: 24px;
}
h1 {
  font-size: clamp(2rem, 3.4vw, 3.3rem);
  line-height: 1.2;
  margin: 0 0 14px;
  color: #fff;
}
h2 {
  margin: 0;
  font-size: clamp(1.3rem, 2vw, 1.9rem);
  color: #fff;
}
.summary {
  font-size: clamp(1.1rem, 1.5vw, 1.4rem);
  line-height: 1.65;
  color: #dfe6e1;
  margin: 0;
  max-width: 62ch;
}
.lobby .big-count {
  font-size: 1.6rem;
  color: #cfd8d2;
}
.big-count strong {
  font-size: 5rem;
  color: var(--gold-2);
  font-variant-numeric: tabular-nums;
}
.counter {
  display: flex;
  align-items: baseline;
  gap: 14px;
}
.counter strong {
  font-size: clamp(4rem, 8vw, 7rem);
  line-height: 1;
  color: var(--gold-2);
  font-variant-numeric: tabular-nums;
}
.counter span {
  font-size: 1.5rem;
  color: #cfd8d2;
}
.meter {
  height: 12px;
  border-radius: 999px;
  background: #ffffff14;
  overflow: hidden;
  margin: 14px 0 8px;
}
.meter span {
  display: block;
  height: 100%;
  background: linear-gradient(90deg, var(--gold), var(--gold-2));
  transition: width 0.5s var(--ease);
}
.blind {
  color: #9fb0a7;
  margin: 0 0 14px;
}
.opinions {
  list-style: none;
  padding: 0;
  margin: 0;
  display: grid;
  gap: 8px;
}
.opinions li {
  background: #ffffff0f;
  border-radius: 12px;
  padding: 10px 14px;
  font-size: 1.1rem;
  color: #e8eee9;
}
.opinions strong {
  color: var(--gold-2);
  margin-right: 8px;
}
.op-enter-from {
  opacity: 0;
  transform: translateY(-8px);
}
.op-enter-active,
.op-move {
  transition: all 0.4s var(--ease);
}
.op-leave-active {
  display: none;
}
.judging {
  text-align: center;
  padding: 30px 0;
}
.judging p {
  color: #cfd8d2;
  font-size: 1.2rem;
}
.gavel {
  font-size: 4.5rem;
  color: var(--gold-2);
  animation: swing 1.1s ease-in-out infinite;
  transform-origin: 50% 80%;
}
@keyframes swing {
  50% {
    transform: rotate(-14deg);
  }
}
.banner {
  font-size: clamp(1.5rem, 2.4vw, 2.2rem);
  font-weight: 800;
  margin: 0 0 18px;
  color: #f2d7b5;
}
.banner.match {
  color: var(--gold-2);
}
.bars {
  display: grid;
  gap: 14px;
}
.bar-row {
  display: grid;
  grid-template-columns: 7.5em 1fr 9em 5.5em;
  align-items: center;
  gap: 14px;
  font-size: 1.3rem;
}
.label {
  font-weight: 700;
}
.track {
  height: 34px;
  border-radius: 10px;
  background: #ffffff12;
  overflow: hidden;
}
.fill {
  display: block;
  height: 100%;
  border-radius: 10px;
  transition: width 1.6s var(--ease);
}
.p .fill {
  background: #7fa898;
}
.d .fill {
  background: #a3aaa7;
}
.settle .fill {
  background: #c9b07f;
}
.bar-row.ai .track {
  box-shadow: 0 0 0 3px var(--gold-2);
}
.num {
  font-variant-numeric: tabular-nums;
  color: #dfe6e1;
}
.ai-tag {
  background: var(--gold-2);
  color: var(--night);
  font-weight: 800;
  font-size: 0.95rem;
  border-radius: 999px;
  padding: 4px 10px;
  text-align: center;
}
.order {
  margin: 18px 0 0;
  font-size: 1.15rem;
  color: #dfe6e1;
  line-height: 1.6;
}
.order span {
  color: var(--gold-2);
  font-weight: 700;
  margin-right: 8px;
}
.podium {
  border-top: 1px solid #ffffff1f;
  padding-top: 14px;
}
.podium-note {
  color: #9fb0a7;
  margin: 4px 0 10px;
}
.podium ol {
  list-style: none;
  padding: 0;
  margin: 0;
  display: grid;
  grid-template-columns: repeat(3, 1fr);
  gap: 14px;
}
.podium li {
  background: #ffffff0f;
  border-radius: 16px;
  padding: 12px 16px;
  display: grid;
  grid-template-columns: auto 1fr;
  column-gap: 12px;
  align-items: center;
  font-size: 1.1rem;
}
.podium li > span:last-child {
  grid-column: 2;
  color: #cfd8d2;
}
.podium li.rank-1 {
  background: #a9916633;
  box-shadow: inset 0 0 0 2px var(--gold-2);
}
.medal {
  grid-row: span 2;
  width: 34px;
  height: 34px;
  border-radius: 50%;
  display: grid;
  place-items: center;
  background: var(--gold-2);
  color: var(--night);
  font-weight: 800;
}
.podium strong {
  font-size: 1.4rem;
  color: #fff;
}
.host {
  display: flex;
  align-items: center;
  gap: 12px;
  flex-wrap: wrap;
  padding: 14px 36px;
  background: #0d1f18;
  border-top: 1px solid #ffffff14;
}
.host label {
  color: #9fb0a7;
}
.host select {
  font: inherit;
  color: var(--ink);
  background: #fff;
  min-width: 320px;
  max-width: 50vw;
  padding: 8px 10px;
  border-radius: 10px;
}
.host-wait {
  color: #cfd8d2;
}
.error {
  color: #f3b9a5;
  margin: 0;
}
@media (max-width: 900px) {
  .body {
    grid-template-columns: 1fr;
  }
  .join {
    max-width: 320px;
  }
  .bar-row {
    grid-template-columns: 5.5em 1fr 7em;
  }
  .ai-tag {
    grid-column: 2;
  }
  .podium ol {
    grid-template-columns: 1fr;
  }
}
@media (prefers-reduced-motion: reduce) {
  .gavel {
    animation: none;
  }
  .fill,
  .meter span {
    transition: none;
  }
}
</style>

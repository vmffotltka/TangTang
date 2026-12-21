<script setup>
import {
  computed,
  onBeforeUnmount,
  onMounted,
  reactive,
  ref,
  watch,
} from "vue";
import { useRoute } from "vue-router";
import BrandWordmark from "@/components/BrandWordmark.vue";
import CategoryMark from "@/components/CategoryMark.vue";
import { useAuthStore } from "@/stores/auth";
import {
  CHOICES,
  castVote,
  choiceLabel,
  joinLive,
  myLiveScore,
  watchLive,
} from "@/api/live";

/** 청중 휴대폰 - QR 로 들어와 이름만 적고 배심원이 됩니다. */
const route = useRoute();
const auth = useAuthStore();
const code = computed(() => String(route.params.code).toUpperCase());
const KEY = computed(() => `court.live.${code.value}`);

const saved = (() => {
  try {
    return JSON.parse(localStorage.getItem(KEY.value) || "null");
  } catch {
    return null;
  }
})();
const me = reactive({
  name: saved?.name || "",
  joined: !!saved?.joined && auth.loggedIn,
  votes: saved?.votes || {},
});
const nameInput = ref("");
const state = ref(null);
const connected = ref(true);
const busy = ref(false);
const error = ref("");
const pick = ref("");
const opinion = ref("");
const score = ref(null);
let stop = null;

function persist() {
  localStorage.setItem(
    KEY.value,
    JSON.stringify({ name: me.name, joined: me.joined, votes: me.votes }),
  );
}

async function join() {
  busy.value = true;
  error.value = "";
  try {
    let res;
    try {
      res = await joinLive(code.value, nameInput.value);
    } catch (e) {
      if (e.status !== 401) throw e;
      auth.clear(); // 오래된 로그인 - 손님으로 다시
      res = await joinLive(code.value, nameInput.value);
    }
    if (res.accessToken) auth.save(res.accessToken, res.member);
    me.name = res.name;
    me.joined = true;
    persist();
    listen();
  } catch (e) {
    error.value = e.message;
  } finally {
    busy.value = false;
  }
}

function listen() {
  stop?.();
  stop = watchLive(
    code.value,
    (s) => {
      state.value = s;
      connected.value = true;
    },
    () => (connected.value = false),
  );
}

const current = computed(() => state.value?.case || null);
const myChoice = computed(() =>
  current.value ? me.votes[current.value.caseId] : null,
);
const now = ref(Date.now());
const seconds = computed(() =>
  Math.ceil(
    (new Date(current.value?.voteDeadline).getTime() - now.value) / 1000,
  ),
);
let tick;
const phase = computed(() => state.value?.phase || "LOBBY");
const result = computed(() => state.value?.result || null);
const hit = computed(
  () => result.value?.ruling && myChoice.value === result.value.ruling,
);

function choose(key) {
  pick.value = key;
  const hints = CHOICES.map((c) => c.hint);
  if (!opinion.value || hints.includes(opinion.value))
    opinion.value = CHOICES.find((c) => c.key === key).hint;
}

async function submit() {
  if (!pick.value || !current.value) return;
  busy.value = true;
  error.value = "";
  const caseId = current.value.caseId;
  try {
    await castVote(caseId, pick.value, opinion.value.trim() || "한 표!");
    me.votes[caseId] = pick.value;
    persist();
  } catch (e) {
    if (/이미 투표/.test(e.message)) {
      me.votes[caseId] = me.votes[caseId] || pick.value;
      persist();
    } else error.value = e.message;
  } finally {
    busy.value = false;
  }
}

// 공개되면 내 누적 점수
watch(
  () => [phase.value, state.value?.rounds],
  async ([p]) => {
    if (p !== "REVEALED" || !me.joined) return;
    try {
      score.value = await myLiveScore(code.value);
    } catch {
      score.value = null;
    }
  },
);
// 사건이 바뀌면 선택 초기화
watch(
  () => current.value?.caseId,
  () => {
    pick.value = "";
    opinion.value = "";
    error.value = "";
  },
);

onMounted(() => {
  tick = setInterval(() => (now.value = Date.now()), 1000);
  if (me.joined) listen();
});
onBeforeUnmount(() => {
  clearInterval(tick);
  stop?.();
});
</script>

<template>
  <div class="live-phone">
    <header class="bar">
      <BrandWordmark inverse />
      <span class="code">라이브 배심 · {{ code }}</span>
    </header>

    <!-- 입장 -->
    <section v-if="!me.joined" class="panel entry">
      <p class="eyebrow">발표장 배심원석</p>
      <h1>배심원으로 입장하세요</h1>
      <p class="lead">
        화면에 뜨는 사건을 보고 원고 · 피고 · 화해 중에 고르면, AI 판사의 판결과
        함께 공개됩니다. AI 판결을 가장 많이, 빨리 맞힌 세 사람이 "족집게
        배심원"이 됩니다.
      </p>
      <form @submit.prevent="join">
        <label for="live-name">화면에 보일 이름 (선택, 12자 이내)</label>
        <input
          id="live-name"
          v-model="nameInput"
          maxlength="12"
          autocomplete="nickname"
          placeholder="비워 두면 별명이 자동으로 정해져요"
        />
        <button class="btn primary big" :disabled="busy">
          {{ busy ? "입장 중…" : "배심원석에 앉기" }}
        </button>
      </form>
      <p v-if="error" class="error" role="alert">{{ error }}</p>
    </section>

    <template v-else>
      <p class="who">
        <strong>{{ me.name }}</strong> 배심원
        <span v-if="!connected" class="offline">· 다시 연결 중…</span>
      </p>

      <section
        v-if="!state || phase === 'LOBBY' || !current"
        class="panel wait"
      >
        <div class="pulse" aria-hidden="true" />
        <h1>곧 사건이 열립니다</h1>
        <p class="lead">진행자가 사건을 띄우면 여기에 나타나요.</p>
      </section>

      <template v-else>
        <article class="panel case">
          <p class="eyebrow">
            <CategoryMark :name="current.category" />
            {{ current.caseNo || "사건" }}
          </p>
          <h1>{{ current.title }}</h1>
          <p class="summary">{{ current.summary }}</p>
          <a
            class="more"
            :href="`/cases/${current.caseId}`"
            target="_blank"
            rel="noopener"
            >변론 전체 보기 ↗</a
          >
        </article>

        <!-- 투표 -->
        <section
          v-if="phase === 'VOTING' && !myChoice"
          class="panel vote"
          :class="{ urgent: seconds > 0 && seconds <= 60 }"
        >
          <p v-if="seconds <= 0" role="status">투표가 마감됐어요.</p>
          <template v-else>
            <strong v-if="seconds <= 60" role="timer"
              >투표 마감까지 {{ seconds }}초</strong
            >
            <h2>누구 손을 들어 줄까요?</h2>
            <div class="choices" role="radiogroup" aria-label="평결">
              <button
                v-for="c in CHOICES"
                :key="c.key"
                type="button"
                role="radio"
                :aria-checked="pick === c.key"
                :class="['choice', c.key.toLowerCase(), { on: pick === c.key }]"
                @click="choose(c.key)"
              >
                {{ c.label }}
              </button>
            </div>
            <label for="live-opinion">한 줄 의견</label>
            <input
              id="live-opinion"
              v-model="opinion"
              maxlength="100"
              placeholder="고르면 채워져요. 고쳐 써도 됩니다"
            />
            <button
              class="btn primary big"
              :disabled="!pick || busy"
              @click="submit"
            >
              {{ busy ? "보내는 중…" : "이 평결로 투표" }}
            </button>
          </template>
          <p v-if="error" class="error" role="alert">{{ error }}</p>
        </section>

        <section v-else-if="phase === 'VOTING'" class="panel done">
          <p class="eyebrow">투표 완료</p>
          <h2>{{ choiceLabel(myChoice) }}</h2>
          <p class="lead">
            다른 배심원의 선택은 공개 전까지 가려져요. 화면을 봐 주세요!
          </p>
        </section>

        <section v-else-if="phase === 'JUDGING'" class="panel wait">
          <div class="pulse" aria-hidden="true" />
          <h2>AI 판사가 판결문을 쓰는 중…</h2>
          <p v-if="myChoice" class="lead">
            내 평결: <strong>{{ choiceLabel(myChoice) }}</strong>
          </p>
        </section>

        <section
          v-else-if="phase === 'REVEALED' && result"
          class="panel result"
        >
          <p :class="['verdict-stamp', { hit }]">
            {{
              myChoice
                ? hit
                  ? "족집게! AI 판결과 같아요"
                  : "AI 판결과 달라요"
                : "이번엔 투표하지 않았어요"
            }}
          </p>
          <dl>
            <div>
              <dt>AI 판사</dt>
              <dd>{{ choiceLabel(result.ruling) }}</dd>
            </div>
            <div>
              <dt>발표장 다수</dt>
              <dd>
                {{ result.audience ? choiceLabel(result.audience) : "-" }}
              </dd>
            </div>
            <div v-if="myChoice">
              <dt>내 평결</dt>
              <dd>{{ choiceLabel(myChoice) }}</dd>
            </div>
          </dl>
          <p v-if="score" class="score">
            {{ score.rounds }}건 중
            <strong>{{ score.hits }}건</strong> 적중<template v-if="score.rank">
              · 현재 <strong>{{ score.rank }}위</strong></template
            >
          </p>
        </section>

        <section v-else class="panel wait">
          <h2>판결을 다시 내리는 중이에요</h2>
          <p class="lead">잠시만 기다려 주세요.</p>
        </section>

        <section
          v-if="phase === 'VOTING' && state.opinions?.length"
          class="panel opinions"
        >
          <h2>배심원의 이야기</h2>
          <p v-for="item in state.opinions" :key="item.name">
            <strong>{{ item.name }}</strong> {{ item.opinion }}
          </p>
        </section>
      </template>
    </template>
  </div>
</template>

<style scoped>
.live-phone {
  min-height: 100vh;
  padding: 0 16px 40px;
  background: linear-gradient(
    180deg,
    var(--night) 0,
    var(--night) 150px,
    var(--paper) 150px
  );
  max-width: 560px;
  margin: 0 auto;
}
.bar {
  display: flex;
  align-items: center;
  justify-content: space-between;
  padding: 16px 2px;
  color: #fff;
}
.code {
  font-size: 0.85rem;
  letter-spacing: 0.06em;
  color: var(--gold-2);
}
.who {
  color: var(--gold-2);
  margin: 4px 2px 12px;
}
.who strong {
  color: #fff;
}
.offline {
  color: #f3c9a5;
}
.panel {
  background: var(--card);
  border-radius: var(--radius);
  box-shadow: var(--shadow-lift);
  padding: 22px 20px;
  margin-bottom: 14px;
}
.eyebrow :deep(.category-mark) {
  width: 18px;
  height: 18px;
}
.eyebrow {
  display: flex;
  gap: 6px;
  align-items: center;
  color: var(--muted);
  font-size: 0.85rem;
  margin: 0 0 6px;
}
h1 {
  font-size: 1.45rem;
  line-height: 1.35;
  margin: 0 0 8px;
}
h2 {
  font-size: 1.2rem;
  margin: 0 0 12px;
}
.lead,
.summary {
  color: var(--ink-2);
  line-height: 1.6;
  margin: 0;
}
.more {
  display: inline-block;
  margin-top: 10px;
  font-size: 0.9rem;
}
.opinions p {
  margin-top: 12px;
  overflow-wrap: anywhere;
}
.vote.urgent {
  outline: 2px solid #c62630;
  box-shadow: 0 0 0 6px #c6263026;
}
.vote [role="timer"] {
  color: #ae2026;
}
form,
.vote {
  display: grid;
  gap: 10px;
}
.entry form {
  margin-top: 18px;
}
label {
  font-size: 0.88rem;
  color: var(--muted);
}
input {
  font: inherit;
  font-size: 1.05rem;
  padding: 13px 14px;
  border: 1px solid var(--line-strong);
  border-radius: var(--radius-sm);
}
.big {
  min-height: 54px;
  font-size: 1.08rem;
}
.choices {
  display: grid;
  grid-template-columns: repeat(3, 1fr);
  gap: 8px;
  margin-bottom: 6px;
}
.choice {
  font: inherit;
  font-weight: 700;
  min-height: 74px;
  border-radius: var(--radius-sm);
  border: 2px solid var(--line);
  background: var(--surface);
  color: var(--ink);
  transition:
    transform var(--fast) var(--ease),
    border-color var(--fast);
}
.choice:active {
  transform: scale(0.97);
}
.choice.on.p {
  border-color: var(--p);
  background: var(--p-soft);
}
.choice.on.d {
  border-color: var(--d);
  background: var(--d-soft);
}
.choice.on.settle {
  border-color: var(--gold);
  background: var(--gold-soft);
}
.done h2 {
  font-size: 1.6rem;
  color: var(--brown);
}
.wait {
  text-align: center;
  padding: 34px 20px;
}
.pulse {
  width: 18px;
  height: 18px;
  margin: 0 auto 16px;
  border-radius: 50%;
  background: var(--gold);
  animation: pulse 1.4s ease-in-out infinite;
}
@keyframes pulse {
  50% {
    transform: scale(1.6);
    opacity: 0.4;
  }
}
.verdict-stamp {
  font-size: 1.3rem;
  font-weight: 800;
  text-align: center;
  padding: 14px;
  border-radius: var(--radius-sm);
  background: var(--d-soft);
  color: var(--ink-2);
  margin: 0 0 14px;
}
.verdict-stamp.hit {
  background: var(--gold-soft);
  color: #7a5c1f;
  border: 2px solid var(--gold);
}
dl {
  display: grid;
  gap: 8px;
  margin: 0;
}
dl div {
  display: flex;
  justify-content: space-between;
  border-bottom: 1px solid var(--line);
  padding-bottom: 8px;
}
dt {
  color: var(--muted);
}
dd {
  margin: 0;
  font-weight: 700;
}
.score {
  margin: 14px 0 0;
  text-align: center;
  font-size: 1.05rem;
}
.error {
  color: #a33a2b;
  margin: 8px 0 0;
}
@media (prefers-reduced-motion: reduce) {
  .pulse {
    animation: none;
  }
}
</style>

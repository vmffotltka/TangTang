<script setup>
import { computed, ref, watch } from "vue";
import http from "@/api/http";
import AppButton from "@/components/ui/AppButton.vue";
import AppIcon from "@/components/ui/AppIcon.vue";
import CourtCharacter from "./CourtCharacter.vue";
import JuryEloResult from "./JuryEloResult.vue";
import JuryTier from "./JuryTier.vue";
import { remaining, rulingLabel } from "@/utils/format";
import { stakes } from "@/utils/jury";

/** 배심원석 - 세 장의 카드 중 하나를 고르고 이유를 적어 제출합니다. */
const props = defineProps({
  trial: { type: Object, required: true },
  closed: Boolean,
  guestEntry: Boolean,
  loggedIn: Boolean,
  nickname: String,
  busy: Boolean,
  now: Number,
  urgent: Boolean,
  seconds: Number,
  /** 지금까지 들어온 표 수 - 누가 어디에 투표했는지는 마감 뒤에 공개합니다 */
  count: { type: Number, default: 0 },
});
const emit = defineEmits(["submit", "close"]);
const choice = ref(""),
  opinion = ref("");
const CHOICES = {
  P: { label: "원고 승", hint: "원고의 말이 맞아요" },
  SETTLE: { label: "화해 권고", hint: "서로 한 발씩 양보해요" },
  D: { label: "피고 승", hint: "피고의 말이 맞아요" },
};
const c = computed(() => props.trial.case);
const giftDispute = computed(() =>
  props.trial.arguments?.some((a) =>
    a.grounds?.some((g) => g.type === "COURT" && g.ref === "2010다5878"),
  ),
);
const open = computed(() => c.value.status === "DELIBERATING" && !props.closed);
const left = computed(() =>
  props.seconds > 0 && props.seconds <= 60
    ? `${props.seconds}초 남음`
    : props.now && remaining(c.value.voteDeadline),
);
// 내 논리력 · 순위 (투표 전후) 와 선고 뒤 내 표의 결과
const standing = ref(null),
  result = ref(null);
async function loadStanding() {
  if (!props.loggedIn || props.trial.mySide) return;
  try {
    if (c.value.status === "SENTENCED" && props.trial.myVote)
      result.value = await http.get(`/cases/${c.value.caseId}/my-jury`);
    else if (open.value) standing.value = await http.get("/rankings/me");
  } catch {
    // 점수 표시는 부가 정보라 실패해도 투표는 그대로 됩니다.
  }
}
watch(
  () => [props.loggedIn, c.value.status, !!props.trial.myVote],
  loadStanding,
  { immediate: true },
);
const stake = computed(() => standing.value && stakes(standing.value.elo));
const toRanked = computed(() =>
  standing.value && standing.value.rank == null
    ? Math.max(0, standing.value.minVotes - standing.value.votes)
    : 0,
);
const canSubmit = computed(
  () =>
    open.value &&
    !props.trial.mySide &&
    !props.trial.myVote &&
    (props.trial.canVote || props.guestEntry),
);
const waiting = computed(() => {
  if (c.value.status === "SENTENCED") return "배심원 투표가 종료되었습니다.";
  if (c.value.status === "CLOSED") return "판결 없이 종료된 재판입니다.";
  if (props.closed || c.value.status === "JUDGING")
    return "의견 수렴을 마치고 판결을 기다립니다.";
  if (props.trial.mySide) return "당사자는 배심원 투표에 참여할 수 없습니다.";
  if (c.value.status !== "DELIBERATING")
    return "변론이 끝나면 배심원 투표가 열립니다.";
  return props.loggedIn
    ? "이 재판의 배심원 투표에는 참여할 수 없습니다."
    : "참여하면 별명이 자동으로 정해져요. 같은 별명으로 투표하고 글을 쓸 수 있어요.";
});
</script>

<template>
  <section id="jury" class="jury" :class="{ urgent }">
    <header>
      <div>
        <h2>배심원의 판단</h2>
        <p v-if="open" class="vote-count" role="status" aria-live="polite">
          지금까지 <b>{{ count }}명</b>이 투표했어요 · 결과는 마감 뒤에 공개돼요
        </p>
        <p v-if="nickname" class="juror-name">
          <strong>{{ nickname }}</strong> 배심원으로 참여 중
        </p>
        <p v-if="guestEntry && canSubmit" class="juror-name">
          로그인 없이 투표할 수 있어요. 첫 투표나 댓글에 자동 별명이 붙어요.
        </p>
        <p v-if="canSubmit">
          {{
            giftDispute
              ? "선물을 보관하기로 약속했나요? 선물을 고를 때와 팔 때, 서로의 입장을 얼마나 생각했나요?"
              : "당신이라면 누구의 손을 들어주시겠어요?"
          }}
        </p>
      </div>
      <span v-if="open" class="deadline"
        ><AppIcon name="clock" :size="16" />{{ left }}</span
      >
    </header>
    <div v-if="standing && stake && open" class="standing">
      <div class="me">
        <JuryTier :elo="standing.elo" size="md" />
        <span class="elo"
          >논리력 <b>{{ standing.elo }}</b></span
        ><span v-if="standing.rank" class="rank"
          >{{ standing.rank }}위 / {{ standing.jurors }}명</span
        ><span v-else-if="standing.guest" class="rank"
          >손님 배심원 · 가입하면 랭킹에 올라요</span
        ><span v-else class="rank"
          >투표 {{ toRanked }}번 더 하면 랭킹 등재</span
        >
      </div>
      <p class="stakes">
        다수 의견을 맞히면
        <b class="plus">+{{ stake.winMin }}~{{ stake.winMax }}</b
        >, 틀리면
        <b class="minus">최대 −{{ stake.loseMax }}</b>
        <span class="muted"
          >· 의견이 팽팽한 사건일수록 맞힐 때 크게 올라요</span
        >
      </p>
    </div>
    <JuryEloResult
      v-if="result?.voted && c.status === 'SENTENCED'"
      class="result"
      :result="result"
      compact
    />
    <div v-else-if="trial.myVote" class="my-vote">
      <div class="stamp">
        <span aria-hidden="true">탕!</span
        ><strong>{{ rulingLabel(trial.myVote.choice) }}</strong>
      </div>
      <div>
        <span class="small muted">제출한 의견</span>
        <p>{{ trial.myVote.opinion }}</p>
        <p class="small muted">
          다른 배심원의 선택은 선고 후 공개되고, 그때 논리력 점수가 바로
          정산됩니다.
        </p>
      </div>
    </div>
    <form
      v-else-if="canSubmit"
      @submit.prevent="emit('submit', { choice, opinion })"
    >
      <fieldset>
        <legend class="sr-only">배심원 판단 선택</legend>
        <label
          v-for="(item, key) in CHOICES"
          :key="key"
          :class="['choice', { selected: choice === key }]"
          ><input
            v-model="choice"
            class="pick"
            type="radio"
            name="verdict-choice"
            :value="key"
            required /><span
            :class="['portrait', `portrait-${key}`]"
            aria-hidden="true"
            ><CourtCharacter
              v-for="side in key === 'SETTLE' ? ['P', 'D'] : [key]"
              :key="side"
              :role="side"
              :pose="choice === key ? 'win' : 'idle'" /></span
          ><strong>{{ item.label }}</strong
          ><small aria-hidden="true">{{ item.hint }}</small
          ><AppIcon
            v-if="choice === key"
            class="picked"
            name="check"
            :size="18"
        /></label>
      </fieldset>
      <Transition name="open">
        <div v-if="choice" class="reason">
          <label class="field"
            ><span>판단 이유</span
            ><textarea
              v-model="opinion"
              class="textarea"
              rows="2"
              maxlength="100"
              placeholder="한 줄이면 충분해요. 그렇게 생각한 이유를 남겨주세요."
              required
            /></label
          ><AppButton type="submit" :disabled="!opinion.trim()" :loading="busy"
            >배심원 의견 제출</AppButton
          >
        </div>
      </Transition>
      <p class="small muted">
        다른 배심원의 선택은 선고 후 공개됩니다. 한 번 제출하면 바꿀 수
        없습니다.
      </p>
    </form>
    <div v-else class="waiting">
      <p>{{ waiting }}</p>
      <div
        v-if="trial.mySide === 'P' && open && c.type === 'PUBLIC'"
        class="row"
      >
        <AppButton
          v-if="seconds > 60"
          variant="secondary"
          size="sm"
          :disabled="busy"
          @click="emit('close', true)"
          >1분 뒤 마감</AppButton
        >
        <AppButton size="sm" :disabled="busy" @click="emit('close', false)"
          >지금 투표 마감</AppButton
        >
      </div>
    </div>
  </section>
</template>

<style scoped>
.jury {
  scroll-margin-top: 90px;
  background: #fff;
  border: 1px solid var(--line);
  border-radius: var(--radius);
  padding: 28px 32px;
}
.jury.urgent {
  border-color: #c62630;
  box-shadow: 0 0 0 4px #c6263026;
}
.urgent .deadline {
  color: #fff;
  background: #ae2026;
}
header {
  display: flex;
  flex-wrap: wrap;
  justify-content: space-between;
  align-items: flex-start;
  gap: 14px;
}
h2 {
  font-size: 1.4rem;
  font-weight: 700;
}
header p {
  color: var(--muted);
}
.vote-count {
  margin-top: 4px;
  color: var(--muted, #6b6b6b);
}
.vote-count b {
  color: var(--ink, inherit);
  font-variant-numeric: tabular-nums;
}
.deadline {
  display: flex;
  align-items: center;
  gap: 6px;
  white-space: nowrap;
  background: var(--gold-soft);
  color: #6d5a33;
  border-radius: 99px;
  padding: 5px 14px;
  font-size: 0.88rem;
  font-weight: 650;
}
form {
  display: grid;
  gap: 16px;
  margin-top: 20px;
}
fieldset {
  min-width: 0;
  border: 0;
  padding: 0;
  margin: 0;
  display: grid;
  grid-template-columns: repeat(3, 1fr);
  gap: 14px;
}
.choice {
  position: relative;
  display: grid;
  justify-items: center;
  overflow: hidden;
  padding-bottom: 16px;
  border: 2px solid var(--line);
  border-radius: 12px;
  background: var(--surface);
  cursor: pointer;
  text-align: center;
  transition:
    transform 0.2s var(--ease),
    border-color 0.2s;
}
.choice:hover {
  transform: translateY(-4px);
}
/* 카드 전체가 라디오 버튼입니다. */
.pick {
  position: absolute;
  inset: 0;
  z-index: 1;
  width: 100%;
  height: 100%;
  margin: 0;
  opacity: 0;
  cursor: pointer;
}
.choice:focus-within {
  border-color: var(--green);
}
.choice.selected {
  border-color: var(--brown);
  background: var(--seal-soft);
}
.portrait {
  display: flex;
  justify-content: center;
  align-items: flex-end;
  width: 100%;
  height: 132px;
  overflow: hidden;
  margin-bottom: 12px;
  background: linear-gradient(#315b4917, #315b4930);
}
.portrait .character {
  width: 126px;
  flex: none;
}
.portrait-SETTLE .character {
  width: 104px;
  margin-inline: -10px;
}
.choice strong {
  font-size: 1.14rem;
}
.choice small {
  color: var(--muted);
  font-size: 0.86rem;
}
.picked {
  position: absolute;
  top: 10px;
  right: 10px;
  padding: 4px;
  width: 28px;
  height: 28px;
  border-radius: 50%;
  background: var(--brown);
  color: #fff;
}
.reason {
  display: grid;
  grid-template-columns: 1fr auto;
  gap: 14px;
  align-items: end;
}
.open-enter-active {
  transition:
    opacity 0.25s,
    transform 0.25s var(--ease);
}
.open-enter-from {
  opacity: 0;
  transform: translateY(-8px);
}
.my-vote {
  display: flex;
  align-items: center;
  gap: 26px;
  margin-top: 18px;
}
.stamp {
  display: grid;
  place-content: center;
  flex: none;
  width: 118px;
  height: 118px;
  border: 4px double var(--brown);
  border-radius: 50%;
  color: var(--brown);
  text-align: center;
  rotate: -9deg;
  line-height: 1.25;
  animation: stamp 0.45s var(--ease) both;
}
.stamp span {
  font-size: 1.5rem;
  font-weight: 900;
}
.standing {
  display: grid;
  gap: 8px;
  margin-top: 16px;
  padding: 14px 18px;
  border-radius: 14px;
  background: linear-gradient(100deg, #fbf6ea, #f3f7f4);
  border: 1px solid #ece0c3;
}
.standing .me {
  display: flex;
  flex-wrap: wrap;
  align-items: center;
  gap: 8px 14px;
}
.standing .elo b {
  font-size: 1.15rem;
  font-variant-numeric: tabular-nums;
  color: var(--brown);
}
.standing .rank {
  font-size: 0.86rem;
  color: var(--muted);
}
.stakes {
  font-size: 0.9rem;
}
.stakes .plus {
  color: #9a7631;
}
.stakes .minus {
  color: var(--muted);
}
.stakes .muted {
  margin-left: 4px;
}
.result {
  margin-top: 18px;
}
.waiting {
  display: flex;
  align-items: center;
  justify-content: space-between;
  flex-wrap: wrap;
  gap: 12px;
  margin-top: 10px;
  color: var(--muted);
}
@keyframes stamp {
  from {
    transform: scale(2.2);
    opacity: 0;
  }
}
@media (max-width: 640px) {
  .jury {
    padding: 22px 18px;
  }
  fieldset {
    gap: 8px;
  }
  .portrait {
    height: 92px;
    margin-bottom: 9px;
  }
  .portrait .character {
    width: 90px;
  }
  .portrait-SETTLE .character {
    width: 70px;
  }
  .choice strong {
    font-size: 1rem;
  }
  .choice small {
    display: none;
  }
  .reason {
    grid-template-columns: 1fr;
  }
  .my-vote {
    gap: 18px;
  }
  .stamp {
    width: 96px;
    height: 96px;
  }
}
@media (prefers-reduced-motion: reduce) {
  .stamp {
    animation: none;
  }
}
</style>

<script setup>
import { computed, onMounted, onBeforeUnmount, ref } from "vue";
import { useRoute, useRouter } from "vue-router";
import http from "@/api/http";
import { SIDE, personName, remaining } from "@/utils/format";
import PageLayout from "@/layouts/PageLayout.vue";
import AppButton from "@/components/ui/AppButton.vue";
import AppIcon from "@/components/ui/AppIcon.vue";
import AsyncState from "@/components/ui/AsyncState.vue";
import CaseNavigation from "@/components/CaseNavigation.vue";
import AccessReceipt from "@/components/AccessReceipt.vue";
import CourtCharacter from "@/components/court/CourtCharacter.vue";
const router = useRouter();
const id = useRoute().params.id,
  data = ref(null),
  loading = ref(true),
  error = ref(""),
  copyMessage = ref(""),
  starting = ref(false),
  startError = ref("");
let timer,
  pending = false;
const c = computed(() => data.value?.case),
  mine = computed(() =>
    data.value?.statements?.find((s) => s.side === data.value.mySide),
  ),
  preparing = computed(() => ["FILED", "CONSULTING"].includes(c.value?.status));
const confirmed = (side) =>
  !!data.value?.statements?.find((s) => s.side === side)?.confirmed;
const people = computed(() =>
  ["P", "D"].map((side) => {
    const absent = side === "D" && !c.value.defendantId;
    return {
      side,
      absent,
      me: data.value.mySide === side,
      name: absent
        ? "아직 안 왔어요"
        : personName(
            side === "P"
              ? c.value.plaintiffNickname
              : c.value.defendantNickname,
          ),
      state: confirmed(side) ? "준비 완료" : absent ? "초대 대기" : "준비 중",
    };
  }),
);
/** 지금 할 일 하나만 크게 안내합니다. */
const now = computed(() => {
  const base = `/cases/${id}`;
  if (c.value.status === "CLOSED")
    return {
      title: "합의로 재판을 종료했습니다.",
      action: "재판 기록 보기",
      to: base,
    };
  if (c.value.status === "SENTENCED")
    return {
      title: "판결이 나왔어요!",
      action: "판결문 보기",
      to: `${base}/verdict`,
    };
  if (!preparing.value)
    return { title: "재판이 열렸어요!", action: "법정 입장하기", to: base };
  if (mine.value?.confirmed)
    return {
      title: "내 준비는 끝! 상대를 기다리고 있어요",
      action: "제출한 진술서 보기",
      to: `${base}/statement`,
    };
  return {
    title: "내 변호사가 기다리고 있어요",
    action: "AI 변호사 선임하기",
    to: `${base}/consult`,
  };
});
const inviteUrl = computed(() =>
  c.value?.inviteCode ? `${location.origin}/invite/${c.value.inviteCode}` : "",
);
async function load() {
  if (pending) return;
  pending = true;
  error.value = "";
  try {
    data.value = await http.get(`/cases/${id}`);
    if (data.value.case.type === "CONSULT") {
      await router.replace(`/consultations/${id}`);
      return;
    }
    if (!data.value.mySide)
      error.value = "이 대기실은 사건 당사자만 이용할 수 있습니다.";
  } catch (e) {
    error.value = e.message;
  } finally {
    loading.value = false;
    pending = false;
  }
}
/** 그대로 보내면 되는 초대 메시지 - 링크만 덩그러니 보내지 않도록 */
const inviteText = computed(
  () =>
    `[탕탕] ${personName(c.value.plaintiffNickname)}님이 「${c.value.title}」 재판을 열었어요. 가입 없이 링크만 누르면 내 입장도 말할 수 있어요.`,
);
/** 휴대폰이면 카카오톡 · 문자 공유 창을, 아니면 메시지째 복사합니다. */
async function share() {
  copyMessage.value = "";
  if (navigator.share) {
    try {
      await navigator.share({
        title: "탕탕 재판 초대",
        text: inviteText.value,
        url: inviteUrl.value,
      });
      return;
    } catch (e) {
      if (e?.name === "AbortError") return;
    }
  }
  try {
    await navigator.clipboard.writeText(
      `${inviteText.value}\n${inviteUrl.value}`,
    );
    copyMessage.value = "초대 메시지를 복사했어요. 메신저에 붙여 넣으세요.";
  } catch {
    copyMessage.value =
      "자동 복사가 되지 않았습니다. 아래 링크를 선택해 복사해주세요.";
  }
}
/** 상대가 오지 않아도 AI 국선변호인과 바로 재판을 시작합니다. */
const canStartAlone = computed(
  () =>
    data.value?.mySide === "P" &&
    preparing.value &&
    !c.value.defendantId &&
    !!mine.value?.confirmed,
);
async function startAlone() {
  if (starting.value) return;
  if (
    !confirm(
      "상대 대신 AI 국선변호인이 상대 입장을 맡아요. 시작하면 초대 링크로는 더 참여할 수 없어요. 바로 시작할까요?",
    )
  )
    return;
  starting.value = true;
  startError.value = "";
  try {
    await http.post(`/cases/${id}/defender`);
    await router.push(`/cases/${id}`);
  } catch (e) {
    startError.value = e.message;
    await load();
  } finally {
    starting.value = false;
  }
}
onMounted(() => {
  load();
  timer = setInterval(() => {
    if (!document.hidden && preparing.value) load();
  }, 10000);
});
onBeforeUnmount(() => clearInterval(timer));
</script>
<template>
  <PageLayout
    ><AsyncState :loading="loading" :error="error" retry @retry="load"
      ><template v-if="c && data.mySide"
        ><CaseNavigation :id="id" :status="c.status" @changed="load" />
        <section class="lobby">
          <header>
            <p>{{ c.title }}</p>
            <h1>{{ now.title }}</h1>
            <AppButton :to="now.to" variant="gold" size="lg" trailing="arrow">{{
              now.action
            }}</AppButton>
          </header>
          <div
            v-for="p in people"
            :key="p.side"
            :class="['person', p.side, { absent: p.absent }]"
          >
            <CourtCharacter :role="p.side" />
            <div class="podium">
              <small>{{ SIDE[p.side] }}{{ p.me ? " · 나" : "" }}</small>
              <b>{{ p.name }}</b>
              <span :class="{ ready: p.state === '준비 완료' }">{{
                p.state
              }}</span>
            </div>
          </div>
        </section>
        <section
          v-if="inviteUrl && preparing && !c.defendantId"
          class="card invite"
        >
          <div>
            <h2>상대를 초대하세요</h2>
            <p>상대는 가입 없이 링크만 누르면 돼요.</p>
            <p v-if="c.responseDeadline">
              {{ remaining(c.responseDeadline) }} · 그때까지 안 오면 AI가 대신
              변론해요.
            </p>
          </div>
          <AppButton icon="share" @click="share">초대 보내기</AppButton>
          <input
            :value="inviteUrl"
            readonly
            class="input"
            aria-label="초대 링크"
            @focus="$event.target.select()"
          />
          <p v-if="copyMessage" class="copy-message" role="status">
            {{ copyMessage }}
          </p>
          <div v-if="canStartAlone" class="alone">
            <p>
              기다리기 싫다면 상대 자리는 AI 국선변호인에게 맡기고 지금 시작할
              수 있어요.
            </p>
            <AppButton
              variant="secondary"
              :loading="starting"
              trailing="arrow"
              @click="startAlone"
              >상대 없이 바로 시작</AppButton
            >
            <p v-if="startError" class="error" role="alert">{{ startError }}</p>
          </div>
        </section>
        <AccessReceipt :case-id="id" />
        <RouterLink
          v-if="
            data.mySide === 'P' &&
            preparing &&
            !data.statements?.some((s) => s.confirmed)
          "
          :to="`/cases/${id}/edit`"
          class="text-link"
          ><AppIcon name="document" :size="17" />사건 내용 고치기</RouterLink
        ></template
      ></AsyncState
    ></PageLayout
  >
</template>
<style scoped>
.lobby {
  --seat: clamp(124px, 18vw, 214px);
  position: relative;
  display: grid;
  grid-template-columns: auto 1fr auto;
  align-items: end;
  gap: 24px;
  padding: 44px 44px 0;
  margin-bottom: 18px;
  border-radius: 24px;
  overflow: hidden;
  color: #fff;
  background:
    radial-gradient(ellipse 40% 70% at 50% 40%, #fff3d421, transparent 74%),
    linear-gradient(#1f4234 72%, #14291f 72%);
}
.lobby header {
  grid-area: 1 / 2;
  align-self: center;
  padding-bottom: 44px;
  text-align: center;
}
.lobby header p {
  color: #cfdfd6;
  font-weight: 600;
}
.lobby h1 {
  margin: 6px 0 24px;
  font-size: clamp(1.55rem, 2.9vw, 2.3rem);
  text-wrap: balance;
}
.person {
  grid-row: 1;
  width: var(--seat);
}
.person.P {
  grid-column: 1;
}
.person.D {
  grid-column: 3;
}
.absent .character {
  filter: brightness(0);
  opacity: 0.32;
}
.podium {
  position: relative;
  display: grid;
  justify-items: center;
  width: 116%;
  margin-left: -8%;
  padding: 10px 10px 16px;
  border-top: 6px solid var(--gold-2);
  border-radius: 8px 8px 0 0;
  background: #2b5445;
  line-height: 1.4;
}
.podium small {
  color: #cfdfd6;
}
.podium b {
  max-width: 100%;
  font-size: 1.05rem;
  white-space: nowrap;
  overflow: hidden;
  text-overflow: ellipsis;
}
.podium span {
  margin-top: 6px;
  padding: 2px 12px;
  border-radius: 999px;
  background: #ffffff1f;
  font-size: 0.85rem;
  font-weight: 700;
}
.podium .ready {
  background: #ecd6ac;
  color: #1b3328;
}
.invite {
  display: grid;
  grid-template-columns: minmax(0, 1fr) auto;
  align-items: center;
  gap: 8px 20px;
  padding: 20px 24px;
  margin-bottom: 14px;
}
.invite h2 {
  font-size: 1.15rem;
}
.invite p {
  color: var(--muted);
  font-size: 0.88rem;
}
.invite .input {
  grid-column: 1 / -1;
  color: var(--ink-2);
  font-size: 0.86rem;
}
.copy-message {
  grid-column: 1 / -1;
  font-weight: 600;
}
.alone {
  grid-column: 1 / -1;
  display: flex;
  flex-wrap: wrap;
  align-items: center;
  justify-content: space-between;
  gap: 10px 16px;
  padding-top: 14px;
  border-top: 1px solid var(--line);
}
.alone .error {
  flex-basis: 100%;
}
@media (max-width: 800px) {
  .lobby {
    --seat: min(38vw, 190px);
    grid-template-columns: 1fr 1fr;
    justify-items: center;
    gap: 10px;
    padding: 34px 16px 0;
    border-radius: 20px;
  }
  .lobby header {
    grid-area: 1 / 1 / auto / -1;
    padding-bottom: 18px;
  }
  .person {
    grid-row: 2;
  }
  .person.D {
    grid-column: 2;
  }
  .invite {
    grid-template-columns: 1fr;
    gap: 12px;
    padding: 20px;
  }
}
</style>

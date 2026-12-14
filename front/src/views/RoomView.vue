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
  copyMessage = ref("");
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
async function copy() {
  try {
    await navigator.clipboard.writeText(inviteUrl.value);
    copyMessage.value = "초대 링크를 복사했습니다.";
  } catch {
    copyMessage.value =
      "자동 복사가 되지 않았습니다. 아래 링크를 선택해 복사해주세요.";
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
            <p v-if="c.responseDeadline">
              {{ remaining(c.responseDeadline) }} · 시간이 지나면 AI가 대신
              변론할 수 있어요
            </p>
          </div>
          <input
            :value="inviteUrl"
            readonly
            class="input"
            aria-label="초대 링크"
            @focus="$event.target.select()"
          /><AppButton icon="copy" @click="copy">링크 복사</AppButton>
          <p v-if="copyMessage" class="copy-message" role="status">
            {{ copyMessage }}
          </p>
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
  grid-template-columns: auto minmax(0, 1fr) auto;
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
  color: var(--ink-2);
}
.copy-message {
  grid-column: 1 / -1;
  font-weight: 600;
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

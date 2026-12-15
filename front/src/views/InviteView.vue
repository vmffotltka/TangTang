<script setup>
import { computed, onMounted, ref } from "vue";
import { useRoute, useRouter } from "vue-router";
import { useAuthStore } from "@/stores/auth";
import http from "@/api/http";
import { personName, remaining } from "@/utils/format";
import PageLayout from "@/layouts/PageLayout.vue";
import AppIcon from "@/components/ui/AppIcon.vue";
import AppButton from "@/components/ui/AppButton.vue";
import AsyncState from "@/components/ui/AsyncState.vue";
import CategoryMark from "@/components/CategoryMark.vue";
import AskScene from "@/components/court/AskScene.vue";
import PinField from "@/components/PinField.vue";
const pin = ref("");
const valid = computed(() => /^[0-9]{4}$/.test(pin.value));
/** 재판이 이미 시작됐거나 끝난 초대 - 참여할 수 없으니 안내만 합니다. */
const closed = computed(
  () =>
    invite.value &&
    !invite.value.accepted &&
    !["FILED", "CONSULTING"].includes(invite.value.status),
);
const route = useRoute(),
  router = useRouter(),
  auth = useAuthStore(),
  invite = ref(null),
  error = ref(""),
  actionError = ref(""),
  loading = ref(true),
  busy = ref(false);
async function load() {
  loading.value = true;
  error.value = "";
  try {
    invite.value = await http.get(`/invites/${route.params.code}`);
  } catch (e) {
    error.value = e.message;
  } finally {
    loading.value = false;
  }
}
async function accept() {
  if (!valid.value || busy.value) return;
  busy.value = true;
  actionError.value = "";
  try {
    const result = await auth.joinCase(route.params.code, pin.value);
    pin.value = "";
    router.replace(`/cases/${result.case.caseId}/room`);
  } catch (e) {
    actionError.value = e.message;
  } finally {
    busy.value = false;
  }
}
onMounted(load);
</script>
<template>
  <PageLayout
    ><AsyncState :loading="loading" :error="error" retry @retry="load"
      ><AskScene
        v-if="invite"
        :title="`${personName(invite.plaintiffNickname)}님이 재판을 신청했어요`"
        hint="당신의 이야기도 들려주세요."
      >
        <div class="invitation-body">
          <article class="claim">
            <CategoryMark :name="invite.category" />
            <div>
              <h2>{{ invite.title }}</h2>
              <p class="pre">{{ invite.summary }}</p>
            </div>
          </article>
          <template v-if="invite.accepted">
            <p class="info-box">
              참여가 완료된 초대입니다. 내 입장번호와 비밀번호로 들어가세요.
            </p>
            <AppButton to="/enter" size="lg" trailing="arrow"
              >내 재판 입장</AppButton
            >
          </template>
          <template v-else-if="closed">
            <p class="info-box">
              이 재판은 이미
              {{
                invite.status === "SENTENCED" || invite.status === "CLOSED"
                  ? "끝났어요"
                  : "시작됐어요"
              }}. 상대 자리는 AI 국선변호인이 맡았습니다.
            </p>
            <AppButton
              :to="`/cases/${invite.caseId}`"
              size="lg"
              trailing="arrow"
              >재판 구경하기</AppButton
            >
          </template>
          <form v-else class="stack" @submit.prevent="accept">
            <p class="ask-pin">
              가입은 필요 없어요. 다시 들어올 때 쓸 숫자 4자리만 정해 주세요.
            </p>
            <div class="pins">
              <PinField v-model="pin" visible autocomplete="off" />
            </div>
            <p v-if="actionError" class="error" role="alert">
              {{ actionError }}
            </p>
            <AppButton
              type="submit"
              class="block"
              size="lg"
              :loading="busy"
              :disabled="!valid"
              trailing="arrow"
              >참여하고 AI 변호사 선임하기</AppButton
            >
          </form>
          <p
            v-if="invite.responseDeadline && !invite.accepted && !closed"
            class="deadline"
          >
            <AppIcon name="clock" :size="16" />{{
              remaining(invite.responseDeadline)
            }}
          </p>
        </div>
      </AskScene></AsyncState
    ></PageLayout
  >
</template>
<style scoped>
.invitation-body {
  display: grid;
  gap: 26px;
}
.claim {
  display: flex;
  gap: 20px;
  padding: 22px 24px;
  border-radius: var(--radius);
  background: var(--surface);
}
.claim .category-mark {
  flex: none;
  width: 48px;
  height: 48px;
  --mark: #dcbd82;
}
.claim h2 {
  font-size: 1.25rem;
}
.claim p {
  margin-top: 4px;
  color: var(--ink-2);
}
.ask-pin {
  font-weight: 700;
}
.pins {
  max-width: 260px;
}
.deadline {
  display: flex;
  align-items: center;
  justify-content: center;
  gap: 7px;
  color: var(--muted);
  font-size: 0.92rem;
}
</style>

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
const pin = ref(""),
  confirmation = ref("");
const valid = computed(
  () => /^[0-9]{4}$/.test(pin.value) && pin.value === confirmation.value,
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
    confirmation.value = "";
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
          <form v-else class="stack" @submit.prevent="accept">
            <p class="ask-pin">다시 들어올 때 쓸 비밀번호를 정해주세요.</p>
            <div class="pins">
              <PinField v-model="pin" />
              <PinField v-model="confirmation" label="비밀번호 확인" />
            </div>
            <p
              v-if="confirmation.length === 4 && pin !== confirmation"
              class="error"
            >
              비밀번호가 일치하지 않습니다.
            </p>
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
            v-if="invite.responseDeadline && !invite.accepted"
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
  display: grid;
  grid-template-columns: 1fr 1fr;
  gap: 16px;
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

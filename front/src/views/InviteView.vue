<script setup>
import { computed, onMounted, ref } from "vue";
import { useRoute, useRouter } from "vue-router";
import { useAuthStore } from "@/stores/auth";
import http from "@/api/http";
import { formatDate } from "@/utils/format";
import PageLayout from "@/layouts/PageLayout.vue";
import AppIcon from "@/components/ui/AppIcon.vue";
import AppButton from "@/components/ui/AppButton.vue";
import AsyncState from "@/components/ui/AsyncState.vue";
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
  <PageLayout narrow
    ><AsyncState :loading="loading" :error="error" retry @retry="load"
      ><article v-if="invite" class="invitation">
        <div class="invitation-top">
          <AppIcon name="scale" :size="32" />
          <p class="eyebrow">AN INVITATION TO COURT</p>
          <h1>재판 참여 초대</h1>
          <p>
            {{ invite.plaintiffNickname }}님이 함께 판단을 받아보자고
            초대했어요.
          </p>
        </div>
        <div class="invitation-body">
          <div class="row">
            <span class="badge outline">{{ invite.category }}</span><span
              class="muted small"
              >{{ invite.caseNo }}</span
            >
          </div>
          <h2>{{ invite.title }}</h2>
          <p class="pre case-description">{{ invite.summary }}</p>
          <div class="invite-info">
            <div>
              <AppIcon name="chat" :size="19" />
              <p>자신의 AI 변호사와 따로 상담합니다.</p>
            </div>
            <div>
              <AppIcon name="lock" :size="19" />
              <p>개인 상담 내용은 상대방에게 보이지 않습니다.</p>
            </div>
            <div>
              <AppIcon name="document" :size="19" />
              <p>진술서를 직접 확인한 뒤 제출합니다.</p>
            </div>
          </div>
          <p v-if="invite.responseDeadline" class="deadline">
            <AppIcon name="clock" :size="14" />응답 기한
            {{ formatDate(invite.responseDeadline, true) }}
          </p>
          <template v-if="invite.accepted">
            <p class="info-box">
              참여가 완료된 초대입니다. 본인의 입장번호와 비밀번호로 이어서
              진행하세요.
            </p>
            <AppButton to="/enter" size="lg" trailing="arrow"
              >내 재판 입장</AppButton
            >
          </template>
          <form v-else class="stack" @submit.prevent="accept">
            <PinField v-model="pin" />
            <PinField v-model="confirmation" label="비밀번호 확인" />
            <p class="small muted">
              이메일 없이 참여할 수 있습니다. 참여 후 피고 전용 입장번호가
              발급됩니다.
            </p>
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
          <RouterLink to="/" class="later">지금은 돌아가기</RouterLink>
        </div>
      </article></AsyncState
    ></PageLayout
  >
</template>
<style scoped>
.invitation {
  width: min(100%, 610px);
  margin: auto;
  background: white;
  border: 1px solid var(--line);
  border-radius: 13px;
  overflow: hidden;
}
.invitation-top {
  padding: 38px 30px;
  text-align: center;
  background: var(--metal-surface);
  color: var(--brown);
  border-bottom: 1px solid var(--line);
}
.invitation-top > svg {
  margin: auto;
}
.invitation-top .eyebrow {
  font-size: 0.58rem;
  margin: 16px 0 14px;
  color: var(--muted);
}
.invitation-top h1 {
  font-size: 1.9rem;
  font-weight: 550;
  line-height: 1.65;
}
.invitation-top > p:last-child {
  font-size: 0.8rem;
  color: var(--muted);
  margin-top: 17px;
}
.invitation-body {
  display: grid;
  gap: 20px;
  padding: 32px;
}
.invitation-body h2 {
  font-family: var(--serif);
  font-size: 1.2rem;
  line-height: 1.7;
}
.case-description {
  font-size: 0.88rem;
  color: var(--ink-2);
}
.invite-info {
  border-block: 1px solid var(--line);
  padding: 22px 0;
  display: grid;
  gap: 13px;
}
.invite-info > div {
  display: flex;
  align-items: center;
  gap: 12px;
  color: var(--muted);
}
.invite-info p {
  font-size: 0.8rem;
  color: var(--ink-2);
}
.deadline {
  display: flex;
  align-items: center;
  gap: 7px;
  font-size: 0.74rem;
  color: var(--muted);
}
.later {
  text-align: center;
  font-size: 0.79rem;
  color: var(--muted);
}
@media (max-width: 640px) {
  .invitation-body {
    padding: 24px;
  }
  .invitation-top {
    padding: 30px 22px;
  }
  .invitation-top h1 {
    font-size: 1.65rem;
  }
}
</style>

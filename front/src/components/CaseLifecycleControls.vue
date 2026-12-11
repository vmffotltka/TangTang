<script setup>
import { computed, onBeforeUnmount, onMounted, ref, watch } from "vue";
import { useRouter } from "vue-router";
import { useAuthStore } from "@/stores/auth";
import http from "@/api/http";
import AppButton from "./ui/AppButton.vue";
import AppDialog from "./ui/AppDialog.vue";
const props = defineProps({ id: [String, Number] });
const emit = defineEmits(["changed"]);
const auth = useAuthStore(),
  router = useRouter();
const state = ref(null),
  error = ref(""),
  notice = ref(""),
  busy = ref(false);
const action = ref(""),
  dialogOpen = ref(false);
let pending = false,
  timer,
  requestId;
const label = computed(() => (state.value?.consultationOnly ? "상담" : "재판"));
const dialogs = computed(() => ({
  delete: {
    title: `${label.value}을 삭제할까요?`,
    confirm: "삭제하기",
    text: state.value?.consultationOnly
      ? "상담 내용과 입장번호를 더 이상 사용할 수 없습니다."
      : "상대방이 아직 참여하지 않은 재판입니다. 삭제하면 기록과 초대 링크, 입장번호를 사용할 수 없습니다.",
  },
  request: {
    title: "재판 종료를 요청할까요?",
    confirm: "종료 요청하기",
    text: "상대방이 동의하면 재판이 종료됩니다. 동의 전까지는 계속 진행할 수 있습니다.",
  },
  accept: {
    title: "재판 종료에 동의할까요?",
    confirm: "동의하고 종료",
    text: "양측의 동의로 재판을 종료합니다. 상담과 변론은 멈추고, 지금까지의 기록은 보관됩니다.",
  },
  finish: {
    title: "상담을 마칠까요?",
    confirm: "상담 종료하기",
    text: "상담을 종료하면 새 메시지를 보낼 수 없습니다. 기존 대화는 입장번호로 다시 확인할 수 있습니다.",
  },
}));
async function load() {
  if (!auth.loggedIn || pending || busy.value || dialogOpen.value) return;
  pending = true;
  try {
    const previous = state.value?.status;
    state.value = await http.get(`/cases/${props.id}/lifecycle`);
    if (previous && previous !== state.value.status)
      emit("changed", state.value.status);
  } catch (e) {
    error.value = e.message;
  } finally {
    pending = false;
  }
}
function ask(kind) {
  error.value = "";
  action.value = kind;
  requestId = state.value?.requestId;
  dialogOpen.value = true;
}
async function perform(kind) {
  if (busy.value) return;
  busy.value = true;
  error.value = "";
  notice.value = "";
  const base = `/cases/${props.id}`;
  try {
    if (kind === "delete") {
      await http.delete(base);
      auth.forgetCase(props.id);
      dialogOpen.value = false;
      await router.replace(auth.loggedIn ? "/my-cases" : "/");
      return;
    }
    const rid = kind === "accept" ? requestId : state.value.requestId;
    if (kind === "request")
      state.value = await http.post(`${base}/closure-requests`);
    if (kind === "accept" || kind === "reject")
      state.value = await http.post(
        `${base}/closure-requests/${rid}/response`,
        { accept: kind === "accept" },
      );
    if (kind === "cancel")
      state.value = await http.delete(`${base}/closure-requests/${rid}`);
    if (kind === "finish")
      state.value = await http.post(`${base}/consult/complete`);
    dialogOpen.value = false;
    notice.value =
      kind === "reject"
        ? "종료 요청을 거절했습니다. 재판을 계속 진행합니다."
        : kind === "cancel"
          ? "종료 요청을 취소했습니다."
          : "";
    emit("changed", state.value.status);
  } catch (e) {
    error.value = e.message;
    dialogOpen.value = false;
  } finally {
    busy.value = false;
    await load();
  }
}
watch(
  () => props.id,
  () => {
    state.value = null;
    load();
  },
  { immediate: true },
);
onMounted(() => {
  timer = setInterval(() => {
    if (!document.hidden) load();
  }, 5000);
});
onBeforeUnmount(() => clearInterval(timer));
</script>
<template>
  <section
    v-if="state?.available || error"
    class="case-management"
    :aria-label="`${label} 관리`"
  >
    <div
      v-if="state?.status === 'CLOSED'"
      class="management-message"
      role="status"
    >
      {{
        state.consultationOnly
          ? "상담이 종료되었습니다. 대화 기록은 계속 확인할 수 있습니다."
          : "양측의 동의로 재판이 종료되었습니다. 기존 기록은 계속 확인할 수 있습니다."
      }}
    </div>
    <div v-else-if="state?.requestId" class="closure-pending">
      <p role="status">
        {{
          state.requestedByMe
            ? "재판 종료를 요청했습니다. 상대방의 동의를 기다리고 있습니다."
            : "상대방이 재판 종료를 요청했습니다."
        }}
      </p>
      <div class="row">
        <AppButton
          v-if="state.requestedByMe"
          size="sm"
          variant="secondary"
          :loading="busy"
          @click="perform('cancel')"
          >종료 요청 취소</AppButton
        >
        <template v-if="state.canRespond">
          <AppButton
            size="sm"
            variant="secondary"
            :disabled="busy"
            @click="perform('reject')"
            >계속 진행하기</AppButton
          >
          <AppButton size="sm" :disabled="busy" @click="ask('accept')"
            >종료에 동의</AppButton
          >
        </template>
      </div>
    </div>
    <div v-else class="management-actions">
      <AppButton
        v-if="state?.canDelete"
        variant="ghost"
        size="sm"
        :disabled="busy"
        @click="ask('delete')"
        >{{ label }} 삭제</AppButton
      >
      <AppButton
        v-if="state?.canRequestClose"
        variant="ghost"
        size="sm"
        :disabled="busy"
        @click="ask('request')"
        >재판 종료 요청</AppButton
      >
      <AppButton
        v-if="state?.canFinishConsultation"
        variant="secondary"
        size="sm"
        :disabled="busy"
        @click="ask('finish')"
        >상담 종료</AppButton
      >
    </div>
    <p v-if="notice" class="small muted" role="status">{{ notice }}</p>
    <p v-if="error" class="error" role="alert">
      {{ error }}
      <button
        class="text-link"
        @click="
          error = '';
          load();
        "
      >
        다시 확인
      </button>
    </p>
    <AppDialog
      v-model="dialogOpen"
      :title="dialogs[action]?.title"
      :confirm-label="dialogs[action]?.confirm"
      :busy="busy"
      @confirm="perform(action)"
    >
      <p>{{ dialogs[action]?.text }}</p>
    </AppDialog>
  </section>
</template>
<style scoped>
.case-management {
  margin: -8px 0 24px;
}
.management-actions {
  display: flex;
  justify-content: flex-end;
  gap: 10px;
}
.closure-pending,
.management-message {
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 20px;
  border: 1px solid var(--metal-line);
  border-radius: 8px;
  padding: 18px 22px;
  background: var(--metal-grain), var(--metal-surface);
  font-size: 0.85rem;
}
.closure-pending .row {
  flex: none;
}
@media (max-width: 640px) {
  .closure-pending {
    align-items: flex-start;
    flex-direction: column;
  }
}
</style>

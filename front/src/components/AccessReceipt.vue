<script setup>
import { computed, onMounted, ref } from "vue";
import { useAuthStore } from "@/stores/auth";
import AppButton from "./ui/AppButton.vue";
const props = defineProps({
  caseId: [String, Number],
  consultationOnly: Boolean,
});
const auth = useAuthStore();
const message = ref("");
const access = computed(() =>
  auth.access &&
  (!props.caseId || String(auth.access.caseId) === String(props.caseId))
    ? auth.access
    : null,
);
const number = computed(() =>
  access.value?.entryNumber?.replace(/(\d{5})(\d{5})/, "$1 $2"),
);
const isConsultation = computed(
  () => props.consultationOnly || access.value?.type === "CONSULT",
);
onMounted(() => {
  if (auth.isGuest && !auth.access) auth.loadAccess().catch(() => {});
});
async function copy() {
  try {
    await navigator.clipboard.writeText(access.value.entryNumber);
    message.value = "입장번호를 복사했습니다.";
  } catch {
    message.value = "아래 번호를 선택해 복사해주세요.";
  }
}
</script>
<template>
  <section
    v-if="access"
    class="access-receipt"
    :aria-label="isConsultation ? '내 상담 입장번호' : '내 재판 입장번호'"
  >
    <div>
      <p class="small">
        {{
          isConsultation
            ? "내 상담 입장번호"
            : `내 재판 입장번호 · ${access.side === "P" ? "원고" : "피고"}`
        }}
      </p>
      <strong>{{ number }}</strong>
      <p class="muted small">
        이 번호와 설정한 비밀번호 4자리로 다시 입장할 수 있습니다.<template
          v-if="!isConsultation"
        >
          상대방에게는 초대 링크만 전달하세요.</template
        >
      </p>
      <p v-if="message" class="small" role="status">{{ message }}</p>
    </div>
    <AppButton variant="secondary" icon="copy" @click="copy"
      >번호 복사</AppButton
    >
  </section>
</template>
<style scoped>
.access-receipt {
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 24px;
  padding: 24px 28px;
  margin-bottom: 28px;
  border: 1px solid var(--metal-line);
  background: var(--metal-grain), var(--metal-surface);
  box-shadow: var(--metal-inset);
  border-radius: 9px;
}
.access-receipt strong {
  display: block;
  font-size: 1.8rem;
  letter-spacing: 0.09em;
  font-variant-numeric: tabular-nums;
  font-weight: 550;
  margin: 5px 0;
  user-select: all;
}
.access-receipt .btn {
  flex: none;
}
@media (max-width: 640px) {
  .access-receipt {
    align-items: flex-start;
    flex-direction: column;
    padding: 22px;
    gap: 15px;
  }
}
</style>

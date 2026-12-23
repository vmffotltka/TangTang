<script setup>
import { computed, ref } from "vue";
import http from "@/api/http";
import AppButton from "@/components/ui/AppButton.vue";
import AppDialog from "@/components/ui/AppDialog.vue";

/** 당사자에게만 보이는 공개 설정 - 둘 다 동의해야 공개되고, 거두는 것은 혼자서도 할 수 있습니다. */
const props = defineProps({
  id: { type: [String, Number], required: true },
  jury: { type: Object, required: true },
  status: { type: String, required: true },
});
const emit = defineEmits(["changed"]);
const declined = ref(false);
const busy = ref(false),
  error = ref(""),
  asking = ref(false);
const message = computed(() => {
  const { published, mine, opponentAgreed, canChange } = props.jury;
  if (published)
    return {
      title: "모두에게 공개된 재판이에요",
      text:
        props.status === "DELIBERATING"
          ? "배심원들이 투표하고 있어요."
          : "누구나 이 재판을 볼 수 있어요.",
    };
  if (!canChange)
    return {
      title: "우리끼리만 보는 재판이에요",
      text: "배심원 없이 AI 판사가 판결해요.",
    };
  if (mine && opponentAgreed)
    return {
      title:
        props.status === "ARGUING"
          ? "모두에게 공개돼요"
          : "변론이 시작되면 모두에게 공개돼요",
      text: "둘 다 동의했어요. 방청객이 변론을 지켜보고, 변론이 끝나면 배심원 투표가 열려요.",
    };
  if (mine)
    return {
      title: "상대의 동의를 기다려요",
      text: "변론이 끝날 때까지 동의하지 않으면 우리끼리만 봐요.",
    };
  if (declined.value)
    return {
      title: "배심원 투표에 동의하지 않았어요",
      text: "변론이 끝날 때까지 바꿀 수 있어요.",
    };
  return {
    title: opponentAgreed
      ? "상대가 배심원 투표를 선택했어요. 동의하시나요?"
      : "배심원을 불러볼까요?",
    text: "둘 다 동의하면 다른 사람들이 보고 투표할 수 있어요.",
  };
});
async function change(open) {
  if (busy.value) return;
  busy.value = true;
  error.value = "";
  try {
    emit("changed", await http.put(`/cases/${props.id}/jury`, { open }));
    declined.value = !open && props.jury.opponentAgreed;
  } catch (e) {
    error.value = e.message;
  } finally {
    busy.value = false;
    asking.value = false;
  }
}
</script>

<template>
  <section class="consent" aria-label="공개 설정">
    <div>
      <h2>{{ message.title }}</h2>
      <p>{{ message.text }}</p>
      <p v-if="error" class="error" role="alert">{{ error }}</p>
    </div>
    <template v-if="jury.canChange">
      <AppButton
        v-if="jury.published"
        variant="secondary"
        size="sm"
        :disabled="busy"
        @click="asking = true"
        >비공개로 바꾸기</AppButton
      ><AppButton
        v-else-if="jury.mine"
        variant="secondary"
        size="sm"
        :loading="busy"
        @click="change(false)"
        >동의 취소</AppButton
      >
      <div v-else-if="jury.opponentAgreed && !declined" class="row">
        <AppButton size="sm" :loading="busy" @click="change(true)"
          >동의해요</AppButton
        >
        <AppButton
          size="sm"
          variant="secondary"
          :disabled="busy"
          @click="change(false)"
          >동의하지 않아요</AppButton
        >
      </div>
      <AppButton v-else size="sm" :loading="busy" @click="change(true)"
        >배심원 부르기</AppButton
      >
    </template>
    <AppDialog
      v-model="asking"
      title="비공개로 바꿀까요?"
      confirm-label="비공개로 바꾸기"
      :busy="busy"
      @confirm="change(false)"
      ><p>
        이제 두 사람만 볼 수 있어요. 다시 공개할 수는 없어요.
        <template v-if="status === 'DELIBERATING'"
          >투표도 지금 끝나고 바로 판결해요.</template
        >
      </p></AppDialog
    >
  </section>
</template>

<style scoped>
.consent {
  display: flex;
  align-items: center;
  justify-content: space-between;
  flex-wrap: wrap;
  gap: 12px 20px;
  padding: 20px 26px;
  border-radius: var(--radius);
  background: var(--gold-soft);
}
h2 {
  font-size: 1.15rem;
}
p {
  color: var(--ink-2);
}
</style>

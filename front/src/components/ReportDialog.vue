<script setup>
import { ref, watch } from "vue";
import http from "@/api/http";
import AppDialog from "./ui/AppDialog.vue";
const props = defineProps({
  modelValue: Boolean,
  targetType: String,
  targetId: [String, Number],
});
const emit = defineEmits(["update:modelValue", "submitted"]);
const reason = ref(""),
  error = ref(""),
  busy = ref(false);
watch(
  () => props.modelValue,
  (value) => {
    if (value) {
      reason.value = "";
      error.value = "";
    }
  },
);
async function submit() {
  if (!reason.value.trim()) {
    error.value = "신고 사유를 입력해주세요.";
    return;
  }
  busy.value = true;
  error.value = "";
  try {
    await http.post("/reports", {
      targetType: props.targetType,
      targetId: Number(props.targetId),
      reason: reason.value.trim(),
    });
    emit("update:modelValue", false);
    emit("submitted");
  } catch (e) {
    error.value = e.message;
  } finally {
    busy.value = false;
  }
}
</script>
<template>
  <AppDialog
    :model-value="modelValue"
    title="신고하기"
    confirm-label="신고 제출"
    :busy="busy"
    @update:model-value="$emit('update:modelValue', $event)"
    @confirm="submit"
    ><label class="field"
      ><span>신고 사유</span
      ><textarea
        v-model="reason"
        class="textarea"
        rows="4"
        maxlength="300"
        placeholder="검토가 필요한 내용을 알려주세요."
      />
    </label>
    <p v-if="error" class="error" role="alert">{{ error }}</p></AppDialog
  >
</template>

<script setup>
import { ref, watch, nextTick, onBeforeUnmount, useId } from "vue";
import AppButton from "./AppButton.vue";
const props = defineProps({
  modelValue: Boolean,
  title: String,
  confirmLabel: { type: String, default: "확인" },
  busy: Boolean,
});
const emit = defineEmits(["update:modelValue", "confirm"]);
const dialog = ref(null);
const titleId = useId();
watch(
  () => props.modelValue,
  async (value) => {
    await nextTick();
    if (value && !dialog.value.open) dialog.value.showModal();
    else if (!value && dialog.value.open) dialog.value.close();
  },
);
function close() {
  if (!props.busy) emit("update:modelValue", false);
}
onBeforeUnmount(() => dialog.value?.close());
</script>
<template>
  <dialog
    ref="dialog"
    class="app-dialog"
    :aria-labelledby="titleId"
    @cancel.prevent="close"
    @click="(e) => e.target === dialog && close()"
  >
    <h2 :id="titleId">{{ title }}</h2>
    <div class="dialog-body"><slot /></div>
    <div class="row dialog-actions">
      <AppButton variant="secondary" :disabled="busy" @click="close"
        >취소</AppButton
      ><AppButton :loading="busy" @click="$emit('confirm')">{{
        confirmLabel
      }}</AppButton>
    </div>
  </dialog>
</template>

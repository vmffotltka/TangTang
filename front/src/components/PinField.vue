<script setup>
defineProps({
  modelValue: { type: String, default: "" },
  label: { type: String, default: "비밀번호 4자리" },
  autocomplete: { type: String, default: "new-password" },
});
const emit = defineEmits(["update:modelValue"]);
function input(event) {
  const value = event.target.value.replace(/[^0-9]/g, "").slice(0, 4);
  event.target.value = value;
  emit("update:modelValue", value);
}
</script>
<template>
  <label class="field"
    ><span>{{ label }}</span>
    <input
      class="input pin-input"
      :value="modelValue"
      @input="input"
      type="password"
      inputmode="numeric"
      pattern="[0-9]{4}"
      minlength="4"
      maxlength="4"
      :autocomplete="autocomplete"
      placeholder="숫자 4자리"
      required
    />
  </label>
</template>
<style scoped>
.pin-input {
  max-width: 320px;
  letter-spacing: 0.18em;
  font-variant-numeric: tabular-nums;
}
.pin-input::placeholder {
  letter-spacing: normal;
}
</style>

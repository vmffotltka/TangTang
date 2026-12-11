<script setup>
import { RouterLink } from "vue-router";
import AppIcon from "./AppIcon.vue";
defineProps({
  to: [String, Object],
  variant: { type: String, default: "primary" },
  size: { type: String, default: "md" },
  icon: String,
  trailing: String,
  loading: Boolean,
  disabled: Boolean,
  type: { type: String, default: "button" },
});
</script>
<template>
  <component
    :is="to && !disabled && !loading ? RouterLink : 'button'"
    :to="to && !disabled && !loading ? to : undefined"
    :type="to && !disabled && !loading ? undefined : type"
    :disabled="disabled || loading"
    :aria-busy="loading || undefined"
    :class="['btn', variant, size]"
  >
    <span v-if="loading" class="button-spinner" aria-hidden="true" /><AppIcon
      v-else-if="icon"
      :name="icon"
      :size="18"
    /><slot /><AppIcon
      v-if="trailing"
      :name="trailing"
      :size="17"
      :class="['button-trailing', { 'is-arrow': trailing === 'arrow' }]"
    />
  </component>
</template>

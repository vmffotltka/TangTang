<script setup>
import { CHARGE_ICON_PATH, CHARGER_AVAILABLE_COLOR, CHARGER_BUSY_COLOR } from '@/utils/charger'

// 색 원 안에 번개 (목록, 범례)
defineProps({
  available: { type: Boolean, default: true },
  size: { type: Number, default: 22 },
})
</script>

<template>
  <span class="type-icon" :style="{ '--type-color': available ? CHARGER_AVAILABLE_COLOR : CHARGER_BUSY_COLOR, '--type-size': `${size}px` }" aria-hidden="true">
    <svg viewBox="0 0 16 16" fill="#fff"><path :d="CHARGE_ICON_PATH" /></svg>
  </span>
</template>

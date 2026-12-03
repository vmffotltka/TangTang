<script setup>
import TypeIcon from './TypeIcon.vue'
import { typeColor, typeName } from '@/utils/contentTypes'

defineProps({ typeId: { type: [String, Number], default: null } })
</script>

<template>
  <span class="type-badge" :style="{ '--type-color': typeColor(typeId) }">
    <TypeIcon :type-id="typeId" :size="18" :show-title="false" />{{ typeName(typeId) }}
  </span>
</template>

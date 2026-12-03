<script setup>
import { computed } from 'vue'
import { typeColor, typeIconPaths, typeName } from '@/utils/contentTypes'

// 유형 색 원 안의 흰색 아이콘 (목록 · 범례 · 카드)
const props = defineProps({
  typeId: { type: [String, Number], default: null },
  size: { type: Number, default: 22 },
  showTitle: { type: Boolean, default: true },
})
const style = computed(() => ({ '--type-color': typeColor(props.typeId), '--type-size': `${props.size}px` }))
</script>

<template>
  <span class="type-icon" :style="style" :title="showTitle ? typeName(typeId) : null" aria-hidden="true">
    <!-- 아이콘 도형은 코드에 있는 고정 SVG (사용자 입력 아님) -->
    <svg viewBox="0 0 16 16" fill="#fff" v-html="typeIconPaths(typeId)"></svg>
  </span>
</template>

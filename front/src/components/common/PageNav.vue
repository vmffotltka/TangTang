<script setup>
import { computed } from 'vue'

// 페이지 번호 (서버 PageNavigation: currentPage, startPage, endPage, first, last)
const props = defineProps({ page: { type: Object, required: true } })
const emit = defineEmits(['go'])

const numbers = computed(() => {
  const list = []
  for (let p = props.page.startPage; p <= props.page.endPage; p++) list.push(p)
  return list
})
</script>

<template>
  <nav v-if="page.totalPage > 1" aria-label="페이지 이동">
    <ul class="pagination justify-content-center">
      <li class="page-item" :class="{ disabled: page.first }">
        <button type="button" class="page-link" aria-label="이전 페이지" :disabled="page.first" @click="emit('go', page.currentPage - 1)">&laquo;</button>
      </li>
      <li v-for="p in numbers" :key="p" class="page-item" :class="{ active: p === page.currentPage }">
        <button type="button" class="page-link" :aria-current="p === page.currentPage ? 'page' : null" @click="emit('go', p)">{{ p }}</button>
      </li>
      <li class="page-item" :class="{ disabled: page.last }">
        <button type="button" class="page-link" aria-label="다음 페이지" :disabled="page.last" @click="emit('go', page.currentPage + 1)">&raquo;</button>
      </li>
    </ul>
  </nav>
</template>

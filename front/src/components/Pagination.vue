<script setup>
import { computed } from "vue";

const props = defineProps({ page: Number, size: Number, total: Number });
const emit = defineEmits(["change"]);
const last = computed(() =>
  Math.max(1, Math.ceil((props.total || 0) / (props.size || 10))),
);
const pages = computed(() => {
  const start = Math.max(1, Math.min(props.page - 2, last.value - 4));
  return Array.from({ length: Math.min(5, last.value) }, (_, i) => start + i);
});
</script>

<template>
  <nav v-if="last > 1" class="row pager" aria-label="페이지">
    <button
      class="btn sm"
      :disabled="page <= 1"
      @click="emit('change', page - 1)"
    >
      이전
    </button>
    <button
      v-for="p in pages"
      :key="p"
      :aria-current="p === page ? 'page' : undefined"
      :class="['btn sm', { primary: p === page }]"
      @click="emit('change', p)"
    >
      {{ p }}
    </button>
    <button
      class="btn sm"
      :disabled="page >= last"
      @click="emit('change', page + 1)"
    >
      다음
    </button>
  </nav>
</template>

<style scoped>
.pager {
  justify-content: center;
  margin-top: 24px;
}
</style>

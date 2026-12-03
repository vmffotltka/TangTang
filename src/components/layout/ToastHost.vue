<script setup>
import { useUiStore } from '@/stores/ui'

const ui = useUiStore()
</script>

<template>
  <!-- 화면 오른쪽 아래 알림 (저장 · 삭제 · 오류 안내) -->
  <div class="toast-container position-fixed bottom-0 end-0 p-3" aria-live="polite" aria-atomic="true">
    <TransitionGroup name="toast-fade">
      <div v-for="t in ui.toasts" :key="t.id" class="toast show et-toast" :class="`et-toast-${t.type}`" role="status">
        <div class="d-flex">
          <div class="toast-body">
            {{ t.message }}
            <RouterLink v-if="t.link" :to="t.link.to" class="fw-semibold ms-1" @click="ui.dismiss(t.id)">{{ t.link.label }}</RouterLink>
          </div>
          <button type="button" class="btn-close me-2 m-auto" aria-label="알림 닫기" @click="ui.dismiss(t.id)"></button>
        </div>
      </div>
    </TransitionGroup>
  </div>
</template>

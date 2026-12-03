<script setup>
import { useRoute } from 'vue-router'

// 아직 Vue 로 옮기지 않은 화면 (2단계에서 전환)
const route = useRoute()
</script>

<template>
  <main class="container py-5 text-center" style="max-width: 640px">
    <h2 class="page-title">{{ route.meta.title }}</h2>
    <p class="text-secondary">이 화면은 Vue 로 옮기는 중이에요. 곧 다시 열릴 예정입니다.</p>
    <div class="d-flex gap-2 justify-content-center mt-4">
      <RouterLink to="/attraction" class="btn btn-primary">지역별 관광지 보기</RouterLink>
      <RouterLink to="/" class="btn btn-outline-secondary">홈으로</RouterLink>
    </div>
  </main>
</template>

<script setup>
import { onMounted, onBeforeUnmount } from 'vue'
import { useRouter } from 'vue-router'
import AppHeader from '@/components/AppHeader.vue'
import { useAuthStore } from '@/stores/auth'

const auth = useAuthStore()
const router = useRouter()

// 토큰이 만료되면(401) 로그아웃 상태로 돌리고 로그인 화면으로
function onUnauthorized() {
  if (!auth.loggedIn) return
  auth.clear()
  router.push({ name: 'login', query: { redirect: router.currentRoute.value.fullPath } })
}
onMounted(() => window.addEventListener('court:unauthorized', onUnauthorized))
onBeforeUnmount(() => window.removeEventListener('court:unauthorized', onUnauthorized))
</script>

<template>
  <AppHeader />
  <main class="page">
    <RouterView v-slot="{ Component, route }">
      <component :is="Component" :key="route.fullPath" />
    </RouterView>
  </main>
  <footer class="site-footer">
    <div class="container">
      <p><strong>사소한 분쟁 재판소</strong> · SSAFY 최종 관통 프로젝트</p>
      <p class="muted">판결은 재미를 위한 시뮬레이션이며 법적 효력이 없습니다.</p>
    </div>
  </footer>
</template>

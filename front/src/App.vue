<script setup>
import { onMounted, onBeforeUnmount, ref } from 'vue'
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

// 화면을 옮기는 동안 위쪽에 얇은 진행 막대를 보여 줍니다.
const progress = ref('idle') // idle | loading | done
let doneTimer = null
const offBefore = router.beforeEach(() => {
  clearTimeout(doneTimer)
  progress.value = 'loading'
})
const offAfter = router.afterEach(() => {
  progress.value = 'done'
  doneTimer = setTimeout(() => (progress.value = 'idle'), 400)
})

onMounted(() => window.addEventListener('court:unauthorized', onUnauthorized))
onBeforeUnmount(() => {
  window.removeEventListener('court:unauthorized', onUnauthorized)
  offBefore()
  offAfter()
})
</script>

<template>
  <div :class="['route-progress', progress]" aria-hidden="true" />
  <AppHeader />
  <main class="page">
    <RouterView v-slot="{ Component, route }">
      <Transition name="route" mode="out-in">
        <component :is="Component" :key="route.fullPath" />
      </Transition>
    </RouterView>
  </main>
  <footer class="site-footer">
    <div class="container footer">
      <span class="brand-mini" aria-hidden="true">판</span>
      <div>
        <p><strong>사소한 분쟁 재판소</strong> · SSAFY 최종 관통 프로젝트</p>
        <p class="muted">판결은 재미를 위한 시뮬레이션이며 법적 효력이 없습니다.</p>
      </div>
    </div>
  </footer>
</template>

<style>
.route-progress { position: fixed; top: 0; left: 0; height: 3px; width: 0; z-index: 50; background: linear-gradient(90deg, var(--seal), #d0574f); box-shadow: 0 0 8px rgba(168, 50, 45, 0.5); opacity: 0; pointer-events: none; }
.route-progress.loading { opacity: 1; width: 75%; transition: width 2.4s cubic-bezier(0.1, 0.7, 0.2, 1); }
.route-progress.done { opacity: 0; width: 100%; transition: width 0.2s ease, opacity 0.3s ease 0.15s; }
.footer { display: flex; gap: 14px; align-items: center; }
.brand-mini { width: 32px; height: 32px; flex: none; border-radius: 50%; border: 2px solid var(--seal); color: var(--seal); display: grid; place-items: center; font-family: var(--serif); font-weight: 800; font-size: 0.9rem; transform: rotate(-8deg); opacity: 0.8; }
</style>

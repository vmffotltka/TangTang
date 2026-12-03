<script setup>
import { computed } from 'vue'
import { useRoute } from 'vue-router'
import AppHeader from '@/components/layout/AppHeader.vue'
import AppFooter from '@/components/layout/AppFooter.vue'
import ToastHost from '@/components/layout/ToastHost.vue'
import AuthModals from '@/components/auth/AuthModals.vue'
import PhotoLightbox from '@/components/common/PhotoLightbox.vue'

const route = useRoute()
// 지도 화면은 지도가 화면을 채우도록 바닥글을 숨김
const showFooter = computed(() => !route.meta.fullBleed)
</script>

<template>
  <AppHeader />
  <RouterView />
  <AppFooter v-if="showFooter" />
  <AuthModals />
  <ToastHost />
  <PhotoLightbox />
</template>

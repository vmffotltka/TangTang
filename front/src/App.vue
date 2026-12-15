<script setup>
import { onMounted, onBeforeUnmount, ref } from "vue";
import { useRoute, useRouter } from "vue-router";
import AppHeader from "@/components/AppHeader.vue";
import BrandWordmark from "@/components/BrandWordmark.vue";
import { useAuthStore } from "@/stores/auth";
const auth = useAuthStore(),
  router = useRouter(),
  route = useRoute();
const progress = ref("idle");
let doneTimer = null;
function onUnauthorized() {
  if (!auth.loggedIn) return;
  const destination = auth.isGuest ? "enter" : "login";
  auth.clear();
  router.push({
    name: destination,
    query: { redirect: router.currentRoute.value.fullPath },
  });
}
const offBefore = router.beforeEach(() => {
  clearTimeout(doneTimer);
  progress.value = "loading";
});
const offAfter = router.afterEach(() => {
  progress.value = "done";
  doneTimer = setTimeout(() => (progress.value = "idle"), 300);
});
onMounted(() => window.addEventListener("court:unauthorized", onUnauthorized));
onBeforeUnmount(() => {
  window.removeEventListener("court:unauthorized", onUnauthorized);
  offBefore();
  offAfter();
  clearTimeout(doneTimer);
});
</script>
<template>
  <a class="skip-link" href="#main-content">본문 바로가기</a>
  <div :class="['route-progress', progress]" aria-hidden="true" />
  <AppHeader />
  <main
    id="main-content"
    :class="['page', { 'is-home': route.name === 'home' }]"
  >
    <RouterView v-slot="{ Component, route: current }"
      ><Transition name="route" mode="out-in"
        ><component :is="Component" :key="current.fullPath" /></Transition
    ></RouterView>
  </main>
  <footer class="site-footer">
    <div class="container">
      <div class="footer-top">
        <RouterLink to="/" aria-label="탕탕 홈"><BrandWordmark /></RouterLink>
        <nav aria-label="바로가기">
          <RouterLink to="/notices">공지</RouterLink
          ><RouterLink to="/qna">문의</RouterLink
          ><RouterLink v-if="!auth.loggedIn" to="/login"
            >회원 로그인</RouterLink
          >
        </nav>
        <p>AI 모의재판입니다. 실제 법원의 판결과 달리 법적 효력이 없습니다.</p>
      </div>
      <address class="team">
        <span>SSAFY 16기 자바 전공 10반</span>
        <span
          >유현서 (팀장) ·
          <a href="mailto:vmffotltka1@gmail.com">vmffotltka1@gmail.com</a></span
        >
        <span
          >김보빈 (팀원) ·
          <a href="mailto:vvin506@naver.com">vvin506@naver.com</a></span
        >
      </address>
    </div>
  </footer>
</template>
<style>
.route-progress {
  position: fixed;
  top: 0;
  left: 0;
  z-index: 100;
  height: 3px;
  background: var(--gold);
  opacity: 0;
  width: 0;
  pointer-events: none;
}
.route-progress.loading {
  opacity: 1;
  width: 70%;
  transition: width 2s;
}
.route-progress.done {
  width: 100%;
  opacity: 0;
  transition:
    width 0.2s,
    opacity 0.3s;
}
.site-footer {
  border-top: 1px solid var(--line);
  padding: 26px 0 30px;
  font-size: 0.88rem;
  color: var(--muted);
}
.footer-top {
  display: flex;
  align-items: center;
  flex-wrap: wrap;
  gap: 12px 32px;
}
.site-footer nav {
  display: flex;
  flex-wrap: wrap;
  gap: 6px 22px;
  color: var(--ink-2);
  font-weight: 600;
}
.site-footer nav a:hover,
.team a:hover {
  color: var(--brown);
  text-decoration: underline;
  text-underline-offset: 4px;
}
/* 만든 사람 */
.team {
  display: flex;
  flex-wrap: wrap;
  gap: 4px 22px;
  margin-top: 16px;
  padding-top: 14px;
  border-top: 1px dashed var(--line);
  font-size: 0.8rem;
  font-style: normal;
}
.team span:first-child {
  color: var(--ink-2);
  font-weight: 700;
}
.site-footer .brand-wordmark {
  font-size: 1.25rem;
}
.footer-top p {
  margin-left: auto;
  font-size: 0.8rem;
}
@media (max-width: 1000px) {
  .footer-top p {
    margin-left: 0;
  }
}
</style>

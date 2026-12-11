<script setup>
import { onMounted, onBeforeUnmount, ref } from "vue";
import { useRoute, useRouter } from "vue-router";
import AppHeader from "@/components/AppHeader.vue";
import AppIcon from "@/components/ui/AppIcon.vue";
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
    :class="[
      'page',
      {
        'is-home': route.name === 'home',
        'is-auth': ['login', 'signup'].includes(route.name),
      },
    ]"
  >
    <RouterView v-slot="{ Component, route: current }"
      ><Transition name="route" mode="out-in"
        ><component :is="Component" :key="current.fullPath" /></Transition
    ></RouterView>
  </main>
  <footer class="site-footer">
    <div class="container footer-top">
      <div class="footer-brand">
        <div>
          <AppIcon name="scale" :size="24" /><strong><BrandWordmark /></strong>
        </div>
        <p>AI가 여는 법정.</p>
        <span>AI와 함께 준비하는 변론과 판결</span>
      </div>
      <div class="footer-links">
        <div>
          <b>법정</b><RouterLink to="/cases">공개 재판</RouterLink
          ><RouterLink to="/consultations/new">AI 상담</RouterLink
          ><RouterLink to="/my-cases">내 기록</RouterLink
          ><RouterLink to="/precedents">판결 기록</RouterLink>
        </div>
        <div>
          <b>안내</b><RouterLink to="/notices">공지사항</RouterLink
          ><RouterLink to="/boards">방청석 이야기</RouterLink
          ><RouterLink to="/qna">문의하기</RouterLink>
        </div>
      </div>
    </div>
    <div class="container footer-bottom">
      <span>© TANGTANG. AI DISPUTE COURT.</span>
      <p>AI 모의재판 서비스이며 실제 법원의 판결과 법적 효력이 다릅니다.</p>
    </div>
  </footer>
</template>
<style>
.route-progress {
  position: fixed;
  top: 0;
  left: 0;
  z-index: 100;
  height: 2px;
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
  background: var(--metal-surface);
  padding: 48px 0 22px;
}
.footer-top {
  display: flex;
  justify-content: space-between;
  gap: 30px;
}
.footer-brand > div {
  display: flex;
  align-items: center;
  gap: 12px;
  color: var(--brown);
}
.footer-brand strong {
  font-family: var(--serif);
  font-size: 1.4rem;
}
.footer-brand p {
  margin-top: 12px;
  font-size: 0.9rem;
}
.footer-brand > span {
  display: block;
  font-size: 0.76rem;
  color: var(--muted);
  margin-top: 4px;
}
.footer-links {
  display: flex;
  gap: 75px;
}
.footer-links > div {
  display: grid;
  gap: 7px;
  font-size: 0.78rem;
  color: var(--ink-2);
}
.footer-links b {
  font-size: 0.73rem;
  margin-bottom: 5px;
  color: var(--muted);
  font-weight: 500;
}
.footer-bottom {
  display: flex;
  justify-content: space-between;
  gap: 14px;
  border-top: 1px solid var(--metal-line);
  padding-top: 20px;
  margin-top: 40px;
  font-size: 0.66rem;
  color: var(--muted);
}
.footer-bottom > span {
  letter-spacing: 0.08em;
}
@media (max-width: 600px) {
  .site-footer {
    padding-top: 32px;
  }
  .footer-links {
    gap: 28px;
  }
  .footer-brand > span {
    max-width: 150px;
  }
  .footer-bottom {
    flex-direction: column;
    gap: 5px;
    margin-top: 28px;
  }
}
</style>

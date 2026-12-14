<script setup>
import { computed, onBeforeUnmount, onMounted, ref, watch } from "vue";
import { useRoute, useRouter } from "vue-router";
import { useAuthStore } from "@/stores/auth";
import AppIcon from "./ui/AppIcon.vue";
import AppButton from "./ui/AppButton.vue";
import BrandWordmark from "./BrandWordmark.vue";
import GavelMark from "./GavelMark.vue";
const auth = useAuthStore(),
  route = useRoute(),
  router = useRouter();
const open = ref(false),
  scrolled = ref(false),
  gavel = ref(null);
const dark = computed(
  () => route.name === "home" && !scrolled.value && !open.value,
);
const links = computed(() => [
  { to: "/cases", label: "재판 구경" },
  { to: "/consultations/new", label: "AI 상담" },
  auth.loggedIn
    ? { to: "/my-cases", label: "내 기록" }
    : { to: "/enter", label: "이어가기" },
]);
watch(
  () => route.fullPath,
  () => {
    open.value = false;
  },
);
function onScroll() {
  scrolled.value = window.scrollY > 28;
}
function escape(e) {
  if (e.key === "Escape") open.value = false;
}
onMounted(() => {
  onScroll();
  window.addEventListener("scroll", onScroll, { passive: true });
  window.addEventListener("keydown", escape);
});
onBeforeUnmount(() => {
  window.removeEventListener("scroll", onScroll);
  window.removeEventListener("keydown", escape);
});
async function logout() {
  try {
    await auth.logout();
  } catch {
    /* Local session is cleared by the store even if the server is unavailable. */
  }
  router.push("/");
}
</script>
<template>
  <header :class="['app-header', { dark, home: route.name === 'home' }]">
    <div class="container header-inner">
      <RouterLink to="/" class="brand" aria-label="탕탕 홈"
        ><BrandWordmark :inverse="dark"
      /></RouterLink>
      <nav class="desktop-nav" aria-label="주 메뉴">
        <RouterLink v-for="l in links" :key="l.to" :to="l.to">{{
          l.label
        }}</RouterLink>
      </nav>
      <div class="header-actions">
        <RouterLink v-if="auth.isAdmin" to="/admin" class="account-link"
          >관리</RouterLink
        ><RouterLink
          v-if="auth.loggedIn && !auth.isGuest"
          to="/me"
          class="account-link"
          ><AppIcon name="user" :size="18" /><span>{{
            auth.member?.nickname
          }}</span></RouterLink
        ><button
          v-if="auth.loggedIn"
          class="icon-button logout"
          aria-label="로그아웃"
          @click="logout"
        >
          <AppIcon name="logout" :size="18" /></button
        ><AppButton
          v-if="!dark && route.name !== 'case-new'"
          to="/cases/new"
          size="sm"
          class="header-new"
          @mouseenter="gavel?.knock()"
          @focus="gavel?.knock()"
          ><GavelMark ref="gavel" />재판 열기</AppButton
        ><button
          class="icon-button mobile-menu"
          :aria-expanded="open"
          aria-controls="mobile-navigation"
          aria-label="메뉴 열기"
          @click="open = !open"
        >
          <AppIcon :name="open ? 'close' : 'menu'" :size="25" />
        </button>
      </div>
    </div>
    <Transition name="menu">
      <nav
        v-if="open"
        id="mobile-navigation"
        class="mobile-navigation"
        aria-label="모바일 메뉴"
      >
        <RouterLink v-for="l in links" :key="l.to" :to="l.to"
          >{{ l.label }}<AppIcon name="chevron" :size="18"
        /></RouterLink>
        <button v-if="auth.loggedIn" @click="logout">로그아웃</button>
      </nav>
    </Transition>
  </header>
</template>
<style scoped>
.app-header {
  --height: 72px;
  position: sticky;
  top: 0;
  z-index: 30;
  height: var(--height);
  background: #f4f5f4;
  transition:
    background 0.25s,
    color 0.25s;
}
.app-header.home {
  margin-bottom: calc(var(--height) * -1);
}
.app-header.dark {
  background: transparent;
  color: #fff;
}
.header-inner {
  display: flex;
  align-items: center;
  height: 100%;
  gap: 44px;
}
.brand {
  flex: none;
  padding-block: 8px;
  font-size: 1.75rem;
}
.desktop-nav {
  display: flex;
  gap: 6px;
  flex: 1;
}
.desktop-nav a {
  padding: 8px 14px;
  border-radius: 999px;
  font-weight: 650;
  transition: background 0.2s;
}
.desktop-nav a:hover {
  background: #23493b14;
}
.desktop-nav a.router-link-exact-active {
  background: var(--tint);
  color: var(--brown);
}
.dark .desktop-nav a:hover {
  background: #ffffff1c;
}
.header-actions {
  display: flex;
  align-items: center;
  gap: 14px;
  margin-left: auto;
}
.header-new {
  padding-left: 10px;
  gap: 6px;
}
.header-new .gavel-mark {
  width: 24px;
  height: 24px;
  --gavel-light: currentColor;
  --gavel-mid: currentColor;
  --gavel-dark: currentColor;
  --band: transparent;
}
.account-link {
  display: flex;
  align-items: center;
  gap: 6px;
  font-size: 0.92rem;
  font-weight: 600;
  max-width: 130px;
  overflow: hidden;
  white-space: nowrap;
}
.icon-button {
  display: grid;
  place-items: center;
  width: 40px;
  height: 40px;
  border: 0;
  border-radius: 50%;
  background: none;
  color: inherit;
}
.icon-button:hover {
  background: #23493b14;
}
.mobile-menu {
  display: none;
}
.mobile-navigation {
  display: grid;
  padding: 6px 22px 18px;
  background: var(--paper);
  box-shadow: 0 18px 24px #142c231c;
}
.mobile-navigation > * {
  display: flex;
  align-items: center;
  justify-content: space-between;
  padding: 15px 2px;
  border: 0;
  border-bottom: 1px solid var(--line);
  background: none;
  font-size: 1.12rem;
  font-weight: 700;
}
.mobile-navigation > :last-child {
  border-bottom: 0;
}
.mobile-navigation > button {
  color: var(--muted);
  font-weight: 600;
}
.menu-enter-active,
.menu-leave-active {
  transition:
    opacity 0.2s,
    transform 0.25s var(--ease);
}
.menu-enter-from,
.menu-leave-to {
  opacity: 0;
  transform: translateY(-8px);
}
@media (max-width: 800px) {
  .app-header {
    --height: 64px;
  }
  .desktop-nav,
  .logout,
  .account-link {
    display: none;
  }
  .mobile-menu {
    display: grid;
    margin-right: -8px;
  }
  .header-actions {
    gap: 6px;
  }
  .brand {
    font-size: 1.6rem;
  }
}
</style>

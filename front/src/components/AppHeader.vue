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
  scrolled = ref(false);
const gavel = ref(null);
const isHome = computed(() => route.name === "home");
const transparent = computed(
  () => isHome.value && !scrolled.value && !open.value,
);
const links = [
  { to: "/consultations/new", label: "AI 상담" },
  { to: "/cases", label: "공개 법정" },
  { to: "/my-cases", label: "내 기록" },
  { to: "/precedents", label: "판결 기록" },
];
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
  <header
    :class="['app-header', { transparent, scrolled, 'home-header': isHome }]"
  >
    <div class="container header-inner">
      <RouterLink
        to="/"
        class="brand"
        aria-label="탕탕 홈"
        @mouseenter="gavel?.knock()"
        @focus="gavel?.knock()"
        ><span class="brand-symbol"><GavelMark ref="gavel" strike /></span
        ><span class="brand-name"
          ><BrandWordmark :inverse="transparent" /><small
            >AI 분쟁 재판소</small
          ></span
        ></RouterLink
      >
      <nav class="desktop-nav" aria-label="주 메뉴">
        <RouterLink v-for="l in links" :key="l.to" :to="l.to">{{
          l.label
        }}</RouterLink><RouterLink to="/#how-it-works">이용 안내</RouterLink>
      </nav>
      <div class="header-actions">
        <template v-if="auth.loggedIn"
          ><RouterLink v-if="auth.isAdmin" to="/admin" class="account-link"
            >관리</RouterLink
          ><RouterLink
            :to="auth.isGuest ? '/my-cases' : '/me'"
            class="account-link"
            ><AppIcon name="user" :size="17" /><span>{{
              auth.isGuest ? "내 기록" : auth.member?.nickname
            }}</span></RouterLink
          ><button
            class="icon-button logout"
            aria-label="로그아웃"
            @click="logout"
          >
            <AppIcon name="logout" :size="17" /></button></template
        ><RouterLink v-else to="/enter" class="account-link"
          >이어가기</RouterLink
        ><AppButton to="/cases/new" variant="metal" size="sm" class="header-new"
          >새 재판 열기<AppIcon name="plus" :size="14" /></AppButton
        ><button
          class="icon-button mobile-menu"
          :aria-expanded="open"
          aria-controls="mobile-navigation"
          aria-label="메뉴 열기"
          @click="open = !open"
        >
          <AppIcon :name="open ? 'close' : 'menu'" :size="23" />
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
          >{{ l.label }}<AppIcon name="chevron" :size="17" /></RouterLink
        ><RouterLink to="/#how-it-works">이용 안내</RouterLink
        ><RouterLink to="/notices">공지사항</RouterLink
        ><RouterLink to="/boards">방청석 이야기</RouterLink
        ><RouterLink to="/qna">문의하기</RouterLink
        ><AppButton to="/cases/new">새 재판 열기</AppButton>
        <AppButton v-if="auth.loggedIn" variant="secondary" @click="logout"
          >로그아웃</AppButton
        >
      </nav>
    </Transition>
  </header>
</template>
<style scoped>
.app-header {
  height: 76px;
  position: sticky;
  top: 0;
  z-index: 30;
  background: #f4f6f4f5;
  border-bottom: 1px solid var(--line);
  transition:
    background 0.25s,
    color 0.25s;
  backdrop-filter: blur(16px);
}
.app-header.home-header {
  margin-bottom: -76px;
}
.app-header.transparent {
  background: transparent;
  color: #fff;
  border-bottom-color: #ffffff18;
  backdrop-filter: none;
}
.header-inner {
  display: flex;
  align-items: center;
  height: 100%;
  gap: 45px;
}
.brand {
  display: flex;
  align-items: center;
  gap: 11px;
  flex: none;
}
.brand-symbol {
  display: grid;
  place-items: center;
  width: 40px;
  height: 40px;
  border: 1px solid var(--metal-line);
  border-radius: 50%;
  color: var(--brown);
  background: var(--metal-silver);
  box-shadow: var(--metal-inset);
}
.brand-symbol :deep(svg) {
  width: 29px;
  height: 29px;
}
.brand-symbol {
  --gavel-light: #b7c8bf;
  --gavel-mid: #315847;
  --gavel-dark: #102d22;
}
.transparent .brand-symbol {
  --gavel-light: #ffffff;
  --gavel-mid: #c5d1ca;
  --gavel-dark: #85978d;
  border-color: #c8d5cc66;
  color: #e0e8e2;
  background: #ffffff08;
  box-shadow: inset 0 1px 0 #ffffff20;
}
.brand-name {
  display: flex;
  flex-direction: column;
  line-height: 1.1;
  font-family: var(--serif);
  font-size: 1.6rem;
  font-weight: 700;
  letter-spacing: 0.02em;
}
.brand-name small {
  margin-top: 6px;
  font-family: var(--sans);
  font-size: 0.58rem;
  font-weight: 450;
  letter-spacing: 0.04em;
  opacity: 0.6;
}
.desktop-nav {
  display: flex;
  align-items: center;
  gap: 30px;
  flex: 1;
}
.desktop-nav a {
  position: relative;
  font-size: 0.82rem;
  font-weight: 450;
  opacity: 0.72;
  transition: opacity 0.2s;
}
.desktop-nav a::after {
  content: "";
  position: absolute;
  bottom: -9px;
  left: 0;
  right: 0;
  height: 1px;
  background: currentColor;
  transform: scaleX(0);
  transform-origin: left;
  transition: transform var(--mid) var(--ease);
}
.desktop-nav a:is(:hover, :focus-visible)::after,
.desktop-nav a.router-link-exact-active:not([href*="#"])::after {
  transform: scaleX(1);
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
.desktop-nav a:hover,
.desktop-nav a.router-link-active {
  opacity: 1;
}
.header-actions {
  display: flex;
  align-items: center;
  gap: 16px;
  margin-left: auto;
}
.account-link {
  display: flex;
  align-items: center;
  gap: 6px;
  font-size: 0.8rem;
  max-width: 110px;
  overflow: hidden;
  white-space: nowrap;
}
.icon-button {
  display: grid;
  place-items: center;
  width: 32px;
  height: 34px;
  border: 0;
  background: none;
  color: inherit;
}
.mobile-menu {
  display: none;
}
.mobile-navigation {
  background: var(--paper);
  padding: 12px 22px 22px;
  display: grid;
  gap: 3px;
  border-bottom: 1px solid var(--line);
  box-shadow: 0 12px 20px #0001;
}
.mobile-navigation > a:not(.btn) {
  display: flex;
  align-items: center;
  justify-content: space-between;
  padding: 12px 2px;
  font-size: 0.94rem;
}
.mobile-navigation .btn {
  margin-top: 12px;
}
.scrolled {
  box-shadow: 0 3px 15px #263c2c05;
}
@media (max-width: 1000px) {
  .header-inner {
    gap: 25px;
  }
  .desktop-nav {
    gap: 20px;
  }
  .header-actions {
    gap: 12px;
  }
}
@media (max-width: 800px) {
  .desktop-nav {
    display: none;
  }
  .mobile-menu {
    display: grid;
  }
  .logout {
    display: none;
  }
  .header-new {
    display: none;
  }
  .app-header {
    height: 68px;
  }
  .app-header.home-header {
    margin-bottom: -68px;
  }
  .brand-symbol {
    width: 34px;
    height: 34px;
  }
  .brand-name {
    font-size: 1.35rem;
  }
  .brand-name small {
    font-size: 0.53rem;
  }
}
</style>

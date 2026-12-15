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
  more = ref(false),
  moreBox = ref(null),
  gavel = ref(null);
const dark = computed(
  () => route.name === "home" && !scrolled.value && !open.value,
);
/* 핵심 기능은 앞에 크게, 둘러볼 거리는 뒤에 작게, 게시판은 커뮤니티로 묶음 */
const links = computed(() => [
  { to: "/cases", label: "재판 구경" },
  { to: "/consultations/new", label: "AI 상담" },
  auth.loggedIn
    ? { to: "/my-cases", label: "내 기록" }
    : { to: "/enter", label: "이어가기" },
]);
const extras = [
  { to: "/precedents", label: "판결 기록" },
  { to: "/rankings", label: "랭킹" },
];
const community = [
  { to: "/boards", label: "방청석 이야기" },
  { to: "/notices", label: "공지" },
  { to: "/qna", label: "문의" },
];
const communityActive = computed(() =>
  community.some((c) => route.path.startsWith(c.to)),
);
watch(
  () => route.fullPath,
  () => {
    open.value = false;
    more.value = false;
  },
);
function outside(e) {
  if (more.value && !moreBox.value?.contains(e.target)) more.value = false;
}
function onScroll() {
  scrolled.value = window.scrollY > 28;
}
function escape(e) {
  if (e.key !== "Escape") return;
  open.value = false;
  more.value = false;
}
onMounted(() => {
  onScroll();
  window.addEventListener("scroll", onScroll, { passive: true });
  window.addEventListener("keydown", escape);
  document.addEventListener("pointerdown", outside);
});
onBeforeUnmount(() => {
  window.removeEventListener("scroll", onScroll);
  window.removeEventListener("keydown", escape);
  document.removeEventListener("pointerdown", outside);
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
        <RouterLink v-for="l in links" :key="l.to" :to="l.to" class="main">{{
          l.label
        }}</RouterLink>
        <span class="divider" aria-hidden="true" />
        <RouterLink v-for="l in extras" :key="l.to" :to="l.to" class="sub">{{
          l.label
        }}</RouterLink>
        <div ref="moreBox" class="more">
          <button
            :class="['sub', { active: communityActive }]"
            :aria-expanded="more"
            aria-controls="community-menu"
            @click="more = !more"
          >
            커뮤니티<AppIcon name="down" :size="15" />
          </button>
          <Transition name="menu">
            <div v-if="more" id="community-menu" class="more-menu">
              <RouterLink v-for="l in community" :key="l.to" :to="l.to">{{
                l.label
              }}</RouterLink>
            </div>
          </Transition>
        </div>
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
        ><RouterLink
          v-if="!auth.loggedIn && route.name !== 'login'"
          to="/login"
          class="account-link"
          >로그인</RouterLink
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
        <RouterLink v-for="l in links" :key="l.to" :to="l.to" class="main"
          >{{ l.label }}<AppIcon name="chevron" :size="18"
        /></RouterLink>
        <p class="group">둘러보기</p>
        <div class="minor">
          <RouterLink
            v-for="l in [...extras, ...community]"
            :key="l.to"
            :to="l.to"
            >{{ l.label }}</RouterLink
          >
        </div>
        <div class="account">
          <RouterLink v-if="auth.loggedIn && !auth.isGuest" to="/me"
            >내 정보</RouterLink
          ><RouterLink v-if="auth.isAdmin" to="/admin">관리</RouterLink
          ><RouterLink v-if="!auth.loggedIn" to="/login">로그인</RouterLink
          ><button v-if="auth.loggedIn" @click="logout">로그아웃</button>
        </div>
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
  gap: 32px;
}
.brand {
  flex: none;
  padding-block: 8px;
  font-size: 1.75rem;
}
.desktop-nav {
  display: flex;
  align-items: center;
  gap: 2px;
  flex: 1;
}
.desktop-nav :is(a, button) {
  display: flex;
  align-items: center;
  gap: 3px;
  padding: 8px 13px;
  border: 0;
  border-radius: 999px;
  background: none;
  color: inherit;
  white-space: nowrap;
  transition:
    background 0.2s,
    opacity 0.2s;
}
/* 핵심 기능 - 굵고 크게 */
.desktop-nav .main {
  font-size: 1.02rem;
  font-weight: 750;
}
/* 둘러볼 거리 - 한 단계 작고 옅게 */
.desktop-nav .sub {
  font-size: 0.9rem;
  font-weight: 600;
  opacity: 0.72;
}
.desktop-nav .sub:is(:hover, .router-link-active, .active, [aria-expanded="true"]) {
  opacity: 1;
}
.desktop-nav .divider {
  width: 1px;
  height: 16px;
  margin-inline: 10px;
  background: currentColor;
  opacity: 0.22;
}
.desktop-nav :is(a, button):hover {
  background: #23493b14;
}
.desktop-nav :is(a.router-link-active, button.active) {
  background: var(--tint);
  color: var(--brown);
}
.dark .desktop-nav :is(a, button):hover {
  background: #ffffff1c;
}
.dark .desktop-nav :is(a.router-link-active, button.active) {
  background: #ffffff24;
  color: inherit;
}
.desktop-nav button svg {
  transition: rotate 0.2s;
}
.desktop-nav button[aria-expanded="true"] svg {
  rotate: 180deg;
}
.more {
  position: relative;
}
.more-menu {
  position: absolute;
  top: calc(100% + 8px);
  left: 0;
  display: grid;
  min-width: 168px;
  padding: 6px;
  border: 1px solid var(--line);
  border-radius: 12px;
  background: #fff;
  color: var(--ink);
  box-shadow: 0 16px 32px #142c2326;
}
.desktop-nav .more-menu a {
  padding: 10px 12px;
  border-radius: 8px;
  font-size: 0.94rem;
  font-weight: 600;
}
.desktop-nav .more-menu a:hover {
  background: var(--paper-2);
}
.desktop-nav .more-menu a.router-link-active {
  background: var(--tint);
  color: var(--brown);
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
.mobile-navigation .group {
  padding: 18px 2px 4px;
  border: 0;
  color: var(--muted);
  font-size: 0.82rem;
  font-weight: 700;
}
.mobile-navigation .minor,
.mobile-navigation .account {
  display: flex;
  flex-wrap: wrap;
  justify-content: flex-start;
  gap: 8px;
  padding: 8px 0 16px;
}
.mobile-navigation .minor a {
  padding: 8px 14px;
  border-radius: 999px;
  background: var(--paper-2);
  font-size: 0.95rem;
  font-weight: 650;
}
.mobile-navigation .account {
  gap: 4px 20px;
  padding: 14px 2px 0;
  border-bottom: 0;
}
.mobile-navigation .account :is(a, button) {
  padding: 4px 0;
  border: 0;
  background: none;
  color: var(--muted);
  font-size: 0.95rem;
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
/* 메뉴가 늘어 좁은 노트북부터 햄버거로 */
@media (max-width: 1080px) {
  .desktop-nav,
  .logout,
  .account-link {
    display: none;
  }
  .mobile-menu {
    display: grid;
    margin-right: -8px;
  }
}
@media (max-width: 800px) {
  .app-header {
    --height: 64px;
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

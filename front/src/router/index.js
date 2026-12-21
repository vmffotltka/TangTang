import { createRouter, createWebHistory } from "vue-router";
import { useAuthStore } from "@/stores/auth";

// 화면 설계 S01 ~ S15
const routes = [
  {
    path: "/cases/:id/edit",
    name: "case-edit",
    component: () => import("@/views/CaseNewView.vue"),
    meta: { auth: true },
  },
  {
    path: "/enter",
    name: "enter",
    component: () => import("@/views/EnterView.vue"),
  },
  { path: "/", name: "home", component: () => import("@/views/HomeView.vue") }, // S01
  {
    path: "/login",
    name: "login",
    component: () => import("@/views/LoginView.vue"),
    meta: { guest: true },
  }, // S02
  {
    path: "/signup",
    name: "signup",
    component: () => import("@/views/SignupView.vue"),
    meta: { guest: true },
  }, // S02
  {
    path: "/cases/new",
    name: "case-new",
    component: () => import("@/views/CaseNewView.vue"),
  }, // S03
  {
    path: "/consultations/new",
    name: "consultation-new",
    component: () => import("@/views/CaseNewView.vue"),
    props: { consultationOnly: true },
  },
  {
    path: "/consultations/:id",
    name: "standalone-consult",
    component: () => import("@/views/ConsultView.vue"),
    meta: { auth: true },
  },
  {
    path: "/my-cases",
    name: "my-cases",
    component: () => import("@/views/MyCasesView.vue"),
    meta: { auth: true },
  },
  {
    path: "/cases/:id/room",
    name: "room",
    component: () => import("@/views/RoomView.vue"),
    meta: { auth: true },
  },
  {
    path: "/invite/:code",
    name: "invite",
    component: () => import("@/views/InviteView.vue"),
  }, // S04
  {
    path: "/cases/:id/consult",
    name: "consult",
    component: () => import("@/views/ConsultView.vue"),
    meta: { auth: true },
  }, // S05
  {
    path: "/cases/:id/statement",
    name: "statement",
    component: () => import("@/views/StatementView.vue"),
    meta: { auth: true },
  }, // S06
  {
    path: "/cases/:id",
    name: "court",
    component: () => import("@/views/CourtView.vue"),
  }, // S07
  {
    path: "/cases/:id/verdict",
    name: "verdict",
    component: () => import("@/views/VerdictView.vue"),
  }, // S08
  {
    path: "/cases",
    name: "cases",
    component: () => import("@/views/CaseListView.vue"),
  }, // S09
  {
    path: "/precedents",
    name: "precedents",
    component: () => import("@/views/PrecedentView.vue"),
  }, // S09 판례 검색 · 주간 판례집
  {
    path: "/live/:code/screen",
    name: "live-screen",
    component: () => import("@/views/LiveScreenView.vue"),
    meta: { bare: true },
  }, // 발표 화면 (라이브 배심)
  {
    path: "/live/:code",
    name: "live-join",
    component: () => import("@/views/LiveJoinView.vue"),
    meta: { bare: true },
  }, // 청중 휴대폰
  {
    path: "/rankings",
    name: "rankings",
    component: () => import("@/views/RankingView.vue"),
  }, // S10
  {
    path: "/me",
    name: "me",
    component: () => import("@/views/MyPageView.vue"),
    meta: { auth: true },
  }, // S11
  {
    path: "/notices",
    name: "notices",
    component: () => import("@/views/PostListView.vue"),
    props: { kind: "notice" },
  }, // S12
  {
    path: "/notices/new",
    name: "notice-new",
    component: () => import("@/views/PostEditView.vue"),
    props: { kind: "notice" },
    meta: { admin: true },
  },
  {
    path: "/notices/:id",
    name: "notice",
    component: () => import("@/views/PostDetailView.vue"),
    props: { kind: "notice" },
  },
  {
    path: "/notices/:id/edit",
    name: "notice-edit",
    component: () => import("@/views/PostEditView.vue"),
    props: { kind: "notice" },
    meta: { admin: true },
  },
  {
    path: "/boards",
    name: "boards",
    component: () => import("@/views/PostListView.vue"),
    props: { kind: "board" },
  }, // S13
  {
    path: "/boards/new",
    name: "board-new",
    component: () => import("@/views/PostEditView.vue"),
    props: { kind: "board" },
    meta: { auth: true },
  },
  {
    path: "/boards/:id",
    name: "board",
    component: () => import("@/views/PostDetailView.vue"),
    props: { kind: "board" },
  },
  {
    path: "/boards/:id/edit",
    name: "board-edit",
    component: () => import("@/views/PostEditView.vue"),
    props: { kind: "board" },
    meta: { auth: true },
  },
  {
    path: "/qna",
    name: "qnas",
    component: () => import("@/views/PostListView.vue"),
    props: { kind: "qna" },
  }, // S15
  {
    path: "/qna/new",
    name: "qna-new",
    component: () => import("@/views/PostEditView.vue"),
    props: { kind: "qna" },
    meta: { auth: true },
  },
  {
    path: "/qna/:id",
    name: "qna",
    component: () => import("@/views/PostDetailView.vue"),
    props: { kind: "qna" },
  },
  {
    path: "/qna/:id/edit",
    name: "qna-edit",
    component: () => import("@/views/PostEditView.vue"),
    props: { kind: "qna" },
    meta: { auth: true },
  },
  {
    path: "/admin",
    name: "admin",
    component: () => import("@/views/AdminView.vue"),
    meta: { admin: true },
  }, // S14
  {
    path: "/:pathMatch(.*)*",
    name: "not-found",
    component: () => import("@/views/NotFoundView.vue"),
  },
];

const router = createRouter({
  history: createWebHistory(),
  routes,
  scrollBehavior: (to, from, saved) =>
    saved || (to.hash ? { el: to.hash, behavior: "smooth" } : { top: 0 }),
});

router.beforeEach((to) => {
  const auth = useAuthStore();
  if ((to.meta.auth || to.meta.admin) && !auth.loggedIn)
    return {
      name: to.meta.admin ? "login" : "enter",
      query: { redirect: to.fullPath },
    };
  if (to.name === "me" && auth.isGuest) return { name: "my-cases" };
  if (to.meta.admin && !auth.isAdmin) return { name: "home" };
  if (to.meta.guest && auth.loggedIn && !auth.isGuest) return { name: "home" };
});

export default router;

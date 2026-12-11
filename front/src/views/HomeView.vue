<script setup>
import { onBeforeUnmount, onMounted, ref } from "vue";
import { useAuthStore } from "@/stores/auth";
import {
  getPublicPreview,
  getMyCases,
  caseDestination,
  caseAction,
} from "@/api/cases";
import AppButton from "@/components/ui/AppButton.vue";
import AppIcon from "@/components/ui/AppIcon.vue";
import SectionHeading from "@/components/ui/SectionHeading.vue";
import AsyncState from "@/components/ui/AsyncState.vue";
import CaseCard from "@/components/CaseCard.vue";
import StatusBadge from "@/components/StatusBadge.vue";
import AnimatedScales from "@/components/AnimatedScales.vue";
const auth = useAuthStore();
const homePage = ref(null),
  heroScene = ref(null),
  sceneProgress = ref(0);
let sceneFrame = 0,
  motionPreference;
function updateScene() {
  sceneFrame = 0;
  if (!homePage.value || !heroScene.value) return;
  sceneProgress.value = motionPreference?.matches
    ? 0
    : Math.min(
        1,
        Math.max(
          0,
          -homePage.value.getBoundingClientRect().top /
            heroScene.value.offsetHeight,
        ),
      );
}
function scheduleScene() {
  if (!sceneFrame) sceneFrame = requestAnimationFrame(updateScene);
}
const cases = ref([]),
  active = ref(null),
  loading = ref(true),
  error = ref(""),
  myError = ref("");
async function load() {
  loading.value = true;
  error.value = "";
  try {
    cases.value = await getPublicPreview(3);
  } catch (e) {
    error.value = e.message;
  } finally {
    loading.value = false;
  }
}
async function loadMine() {
  if (!auth.loggedIn) return;
  myError.value = "";
  try {
    const mine = await getMyCases();
    active.value =
      mine.find((c) => !["SENTENCED", "CLOSED"].includes(c.status)) || null;
  } catch (e) {
    myError.value = e.message;
  }
}
onMounted(() => {
  load();
  loadMine();
  motionPreference = window.matchMedia("(prefers-reduced-motion: reduce)");
  motionPreference.addEventListener("change", scheduleScene);
  window.addEventListener("scroll", scheduleScene, { passive: true });
  window.addEventListener("resize", scheduleScene, { passive: true });
  scheduleScene();
});
onBeforeUnmount(() => {
  cancelAnimationFrame(sceneFrame);
  motionPreference?.removeEventListener("change", scheduleScene);
  window.removeEventListener("scroll", scheduleScene);
  window.removeEventListener("resize", scheduleScene);
});
const steps = [
  {
    icon: "document",
    title: "사건 접수",
    description: "상황을 간단히 적고 상대방을 초대하세요.",
  },
  {
    icon: "chat",
    title: "AI 변호사 선임",
    description: "AI 변호사와 쟁점과 변론을 준비합니다.",
  },
  {
    icon: "scale",
    title: "변론과 AI 판결",
    description: "양측의 변론을 듣고 AI 판결을 확인하세요.",
  },
];
</script>
<template>
  <div
    ref="homePage"
    class="home-page"
    :style="{ '--scene-progress': sceneProgress }"
  >
    <section ref="heroScene" class="court-hero" aria-labelledby="hero-title">
      <div class="hero-backdrop" />
      <div class="container hero-inner">
        <div class="hero-copy">
          <h1 id="hero-title" class="enter">
            <span>AI가 여는 법정,</span><br /><em>근거로 내리는 판결.</em>
          </h1>
          <div class="row hero-actions enter" style="--i: 2">
            <AppButton
              to="/cases/new"
              variant="metal"
              size="lg"
              trailing="arrow"
              >재판 열기</AppButton
            >
            <AppButton
              to="/consultations/new"
              variant="secondary"
              size="lg"
              class="hero-consult"
              trailing="arrow"
              >AI 변호사 상담</AppButton
            >
          </div>
          <RouterLink to="/enter" class="hero-entry-link enter" style="--i: 4"
            >이미 진행 중인 재판이 있으신가요?<AppIcon name="arrow" :size="16"
          /></RouterLink>
        </div>
        <div class="hero-object enter" style="--i: 2">
          <AnimatedScales />
        </div>
      </div>
      <div class="hero-bottom container">
        <a href="#public-cases"
          >공개 재판 둘러보기<AppIcon name="down" :size="14"
        /></a>
      </div>
    </section>
    <div class="home-content">
      <div v-if="auth.loggedIn" class="container resume-area">
        <RouterLink
          v-if="active"
          v-reveal
          :to="caseDestination(active, true)"
          class="resume-card"
          ><span class="resume-icon"
            ><AppIcon name="briefcase" :size="23"
          /></span>
          <div class="resume-content">
            <span class="resume-label">{{
              active.type === "CONSULT"
                ? "이어서 진행할 상담"
                : "이어서 진행할 재판"
            }}</span>
            <h2>{{ active.title }}</h2>
          </div>
          <StatusBadge
            :status="active.status"
            summary
            :consultation-only="active.type === 'CONSULT'" /><span
            class="resume-action"
            >{{ caseAction(active) }}<AppIcon name="arrow" :size="18" /></span
        ></RouterLink>
        <div v-else-if="myError" class="resume-error">
          <p>내 사건을 불러오지 못했습니다.</p>
          <button class="text-link" @click="loadMine">다시 시도</button>
        </div>
      </div>
      <section id="public-cases" class="container section-pad">
        <SectionHeading title="최근 공개 재판" to="/cases" /><AsyncState
          :loading="loading"
          :error="error"
          :empty="!cases.length"
          title="아직 공개된 재판이 없습니다"
          description="공개 재판의 진행 과정과 판결을 이곳에서 확인할 수 있습니다."
          retry
          @retry="load"
          ><div class="grid grid-3">
            <div
              v-for="(c, i) in cases"
              :key="c.caseId"
              v-reveal="i"
              class="motion-card-slot"
            >
              <CaseCard :c="c" />
            </div></div
        ></AsyncState>
      </section>
      <section id="how-it-works" class="how-section">
        <div class="container">
          <div v-reveal class="how-heading">
            <h2>재판 이용 안내</h2>
            <p>사건 접수부터 판결까지.</p>
          </div>
          <div class="how-steps">
            <article v-for="(s, i) in steps" :key="s.title" v-reveal="i">
              <div class="step-top">
                <span>0{{ i + 1 }}</span
                ><AppIcon :name="s.icon" :size="24" />
              </div>
              <h3>{{ s.title }}</h3>
              <p>{{ s.description }}</p>
            </article>
          </div>
        </div>
      </section>
    </div>
  </div>
</template>
<style scoped>
.hero-consult {
  background: #142a2390;
  border-color: #becbc188;
  color: #edf3ef;
  box-shadow: inset 0 1px 0 #ffffff20;
}
.hero-consult:hover {
  background: #1e3c30e8;
  color: white;
}
.court-hero {
  position: sticky;
  top: 0;
  z-index: 0;
  isolation: isolate;
  color: #fff;
  overflow: hidden;
  background: #242824;
}
.home-content {
  position: relative;
  z-index: 3;
  background: var(--paper);
  box-shadow: 0 -20px 60px #10231920;
}
.hero-backdrop {
  position: absolute;
  inset: 0;
  z-index: -2;
  background: url("/images/courtroom-hero.png") center 42% / cover;
  transform: scale(calc(1 + var(--scene-progress) * 0.05));
  filter: blur(calc(var(--scene-progress) * 3px));
  will-change: transform, filter;
}
.hero-backdrop::after {
  content: "";
  position: absolute;
  inset: 0;
  background:
    linear-gradient(90deg, #101b17c4, #101b1760 60%, #101b1770),
    linear-gradient(0deg, #101b1780, transparent 65%);
}
.hero-inner {
  position: relative;
  display: grid;
  grid-template-columns: 1fr 1.1fr;
  align-items: center;
  min-height: min(820px, 92svh);
  padding-top: 80px;
  gap: 0;
  transform: translate3d(0, calc(var(--scene-progress) * -36px), 0);
  opacity: calc(1 - var(--scene-progress) * 0.4);
  will-change: transform, opacity;
}
.hero-copy {
  position: relative;
  z-index: 2;
  padding-block: 50px;
}
.hero-copy h1 {
  font-size: clamp(2.3rem, 3.5vw, 3.1rem);
  font-weight: 500;
  line-height: 1.5;
  letter-spacing: -0.055em;
  margin-bottom: 36px;
}

.hero-copy h1 span {
  color: #e7e8e4;
  background: linear-gradient(165deg, #fff 8%, #d2d6d5 55%, #f4f4ed 85%);
  -webkit-background-clip: text;
  background-clip: text;
  -webkit-text-fill-color: transparent;
}
.hero-copy h1 em {
  font-style: normal;
  color: #d4dfd7;
  background: linear-gradient(125deg, #f3f6f1, #a9bfb0 52%, #e4ede5);
  -webkit-background-clip: text;
  background-clip: text;
  -webkit-text-fill-color: transparent;
}
.hero-actions {
  gap: 12px;
}
.hero-entry-link {
  display: inline-flex;
  align-items: center;
  gap: 12px;
  margin-top: 25px;
  padding-block: 5px;
  color: #d0dbd3;
  font-size: 0.8rem;
  border-bottom: 1px solid #c3d2c544;
}
.hero-entry-link:hover {
  color: #fff;
  border-bottom-color: #d2ded6;
}

.hero-object {
  position: relative;
  width: min(52vw, 670px);
  max-width: 100%;
  justify-self: end;
  align-self: center;
}
.hero-bottom {
  position: absolute;
  left: 0;
  right: 0;
  bottom: 40px;
  display: flex;
  justify-content: flex-start;
  color: #ffffffb0;
  font-size: 0.73rem;
}
.hero-bottom a {
  display: flex;
  align-items: center;
  gap: 10px;
}
.resume-area {
  padding-top: 28px;
}
.resume-card {
  display: flex;
  align-items: center;
  gap: 22px;
  padding: 22px 28px;
  border: 1px solid var(--metal-line);
  border-radius: 9px;
  background: var(--metal-grain), var(--metal-surface);
  box-shadow: var(--metal-inset), var(--shadow);
  transition:
    border-color 0.2s,
    box-shadow 0.2s;
}
.resume-card:hover {
  border-color: #8ba092;
  box-shadow: var(--metal-inset), var(--shadow-lift);
}
.resume-icon {
  display: grid;
  place-items: center;
  width: 44px;
  height: 44px;
  background: var(--metal-silver);
  border: 1px solid var(--metal-line);
  box-shadow: var(--metal-inset);
  color: var(--brown);
  border-radius: 50%;
}
.resume-content {
  flex: 1;
}
.resume-label {
  font-size: 0.82rem;
  color: var(--muted);
}
.resume-card h2 {
  font-family: var(--serif);
  font-size: clamp(1.35rem, 2vw, 1.6rem);
  font-weight: 700;
  margin-top: 5px;
}
.resume-action {
  display: flex;
  align-items: center;
  gap: 10px;
  font-size: 0.9rem;
  font-weight: 550;
  color: var(--brown);
}
.resume-error {
  display: flex;
  justify-content: space-between;
  padding: 18px;
  background: var(--paper-2);
  font-size: 0.8rem;
}
.resume-error button {
  border: 0;
  background: none;
}
.how-section {
  background: var(--metal-surface);
  border-block: 1px solid var(--line);
  padding: 65px 0;
}
.how-section > .container {
  display: grid;
  grid-template-columns: 0.9fr 1.8fr;
  gap: 65px;
  align-items: center;
}
.how-heading h2 {
  font-family: var(--serif);
  font-size: 1.65rem;
  line-height: 1.65;
  font-weight: 550;
}
.how-heading > p:last-child {
  font-size: 0.8rem;
  color: var(--muted);
  margin-top: 18px;
  line-height: 1.9;
}
.how-steps {
  display: grid;
  grid-template-columns: repeat(3, 1fr);
  gap: 24px;
}
.how-steps article {
  padding-left: 22px;
  border-left: 1px solid var(--metal-line);
}
.step-top {
  display: flex;
  align-items: center;
  justify-content: space-between;
  color: var(--ink-2);
  margin-bottom: 28px;
}
.step-top > span {
  font-family: var(--serif);
  font-size: 1.55rem;
  font-weight: 400;
  color: #7c9585;
}
.how-steps h3 {
  font-size: 0.95rem;
}
.how-steps p {
  font-size: 0.78rem;
  color: var(--muted);
  line-height: 1.9;
  margin-top: 9px;
}
@media (max-width: 900px) {
  .hero-inner {
    min-height: 650px;
  }
  .hero-copy h1 {
    font-size: 2.25rem;
  }
  .hero-actions .btn {
    padding-inline: 18px;
    font-size: 0.84rem;
  }
  .how-section > .container {
    grid-template-columns: 1fr;
    gap: 30px;
  }
  .resume-card {
    gap: 16px;
    padding: 20px;
  }
}
@media (max-width: 640px) {
  .hero-inner {
    min-height: auto;
    display: flex;
    flex-direction: column;
    padding-top: 112px;
    gap: 0;
    align-items: center;
  }
  .hero-object {
    width: min(490px, 112%);
    max-width: 100vw;
    align-self: center;
    margin-bottom: 24px;
  }
  .hero-copy {
    padding: 14px 0 18px;
    text-align: center;
    width: 100%;
  }
  .hero-copy h1 {
    font-size: 2.1rem;
    margin-bottom: 24px;
  }
  .hero-actions {
    justify-content: center;
    gap: 10px;
  }
  .hero-actions .btn {
    min-height: 48px;
    padding-inline: 20px;
    font-size: 0.84rem;
  }
  .hero-bottom {
    display: none;
  }
  .hero-backdrop {
    background-position: center 0;
  }
  .hero-backdrop::after {
    background: linear-gradient(0deg, #101b17eb, #101b1760 65%, #101b1760);
  }
  .resume-card {
    flex-wrap: wrap;
    gap: 12px;
    padding: 18px;
  }
  .resume-content {
    width: calc(100% - 60px);
    flex: auto;
  }
  .resume-card > .badge {
    margin-left: 56px;
  }
  .resume-action {
    margin-left: auto;
    font-size: 0.82rem;
  }
  .how-section {
    padding: 40px 0;
  }
  .how-heading h2 {
    font-size: 1.4rem;
  }
  .how-steps {
    grid-template-columns: 1fr;
    gap: 25px;
  }
  .how-steps article {
    position: relative;
    padding: 0 0 22px 52px;
    border: 0;
    border-bottom: 1px solid var(--metal-line);
  }
  .step-top {
    margin: 0;
  }
  .step-top > span {
    position: absolute;
    left: 0;
    top: -4px;
    font-size: 1.35rem;
  }
  .step-top > svg {
    display: none;
  }
}
@media (prefers-reduced-motion: reduce) {
  .court-hero {
    position: relative;
  }
  .hero-backdrop,
  .hero-inner {
    transform: none;
    filter: none;
    opacity: 1;
    will-change: auto;
  }
}
</style>

<script setup>
import PageLayout from "@/layouts/PageLayout.vue";
import AppButton from "@/components/ui/AppButton.vue";
import AppIcon from "@/components/ui/AppIcon.vue";
import VerdictReveal from "@/components/court/VerdictReveal.vue";
import JuryEloResult from "@/components/court/JuryEloResult.vue";
import AppDialog from "@/components/ui/AppDialog.vue";
import AsyncState from "@/components/ui/AsyncState.vue";
import { computed, nextTick, onMounted, ref } from "vue";
import { useRoute } from "vue-router";
import http from "@/api/http";
import { useAuthStore } from "@/stores/auth";
import JuryConsent from "@/components/court/JuryConsent.vue";
import LawList from "@/components/LawList.vue";
import { useCasesStore } from "@/stores/cases";
import { downloadVerdictCard, shareVerdictLink } from "@/utils/shareCard";
const cases = useCasesStore();
import CommentSection from "@/components/CommentSection.vue";
import { formatDate, rulingLabel } from "@/utils/format";
import { stripMarkdown as md } from "@/utils/richText";

const route = useRoute();
const auth = useAuthStore();
const id = route.params.id;
const data = ref(null);
const mySide = ref(null),
  jury = ref(null),
  myJury = ref(null);
const tab = ref(0);
const revealed = ref(false); // 선고 장면이 끝나야 판결문이 열립니다
const error = ref("");
const appealReason = ref("");
const appealMsg = ref("");
const loading = ref(true),
  busy = ref(false),
  confirmOpen = ref(false);

const verdicts = computed(() =>
  [...(data.value?.verdicts || [])].sort((a, b) => b.instance - a.instance),
);
const v = computed(() => verdicts.value[tab.value]);
const c = computed(() => data.value?.case);
const first = computed(() =>
  data.value?.verdicts?.find((x) => x.instance === 1),
);
const canAppeal = computed(
  () =>
    mySide.value &&
    first.value &&
    !data.value.appeal &&
    c.value.status === "SENTENCED" &&
    first.value.ruling !== "SETTLE" &&
    first.value.ruling !== mySide.value,
);
const safeUrl = (value) => {
  try {
    const url = new URL(value);
    return ["https:", "http:"].includes(url.protocol) ? url.href : null;
  } catch {
    return null;
  }
};

async function load() {
  error.value = "";
  try {
    data.value = await http.get(`/cases/${id}/verdict`);
    if (auth.loggedIn) {
      const detail = await cases.fetchCase(id);
      mySide.value = detail.mySide;
      jury.value = detail.jury;
      if (!detail.mySide)
        myJury.value = await http.get(`/cases/${id}/my-jury`).catch(() => null);
    }
  } catch (e) {
    error.value = e.message;
  } finally {
    loading.value = false;
  }
}
/** 판결 이유는 접어 두었다가 - 선고 장면의 버튼으로 열고 닫습니다 */
const reasonsOpen = ref(false);
const replayTo = computed(() => ({
  path: `/cases/${id}`,
  query: { stay: "1" },
}));
async function toggleReasons() {
  reasonsOpen.value = !reasonsOpen.value;
  if (!reasonsOpen.value) return;
  await nextTick();
  document
    .getElementById("judgment-reasons")
    ?.scrollIntoView({ block: "start", behavior: "smooth" });
}
async function appeal() {
  if (busy.value || !appealReason.value.trim()) return;
  busy.value = true;
  error.value = "";
  try {
    await http.post(`/cases/${id}/appeal`, { reason: appealReason.value });
    appealMsg.value =
      c.value.type === "PUBLIC"
        ? "항소가 접수되었습니다. 배심원 투표가 다시 열립니다."
        : "항소가 접수되었습니다. AI 판사가 다시 판단합니다.";
    await load();
  } catch (e) {
    error.value = e.message;
  } finally {
    busy.value = false;
    confirmOpen.value = false;
  }
}
const shareMsg = ref("");
const shareUrl = () => `${location.origin}/cases/${id}/verdict`;
async function shareLink() {
  try {
    const r = await shareVerdictLink({
      title: `탕탕 판결 · ${c.value.title}`,
      text: rulingLabel(v.value.ruling),
      url: shareUrl(),
    });
    shareMsg.value =
      r === "copied"
        ? "공유 링크를 복사했습니다."
        : r === "shared"
          ? "공유했습니다."
          : "";
  } catch {
    shareMsg.value = `공유 링크: ${shareUrl()}`;
  }
}
async function saveCard() {
  try {
    await downloadVerdictCard(
      {
        caseNo: c.value.caseNo,
        category: c.value.category,
        title: c.value.title,
        instance: v.value.instance,
        aiRuling: rulingLabel(v.value.ruling),
        juryRuling: rulingLabel(v.value.jury?.result),
        matched: v.value.isMatched,
        penalty: md(v.value.penalty || ""),
        url: shareUrl().replace(/^https?:\/\//, ""),
      },
      `탕탕-판결-${id}.png`,
    );
    shareMsg.value = "판결문 카드를 저장했습니다.";
  } catch {
    shareMsg.value = "카드를 저장하지 못했습니다. 다시 시도해주세요.";
  }
}
onMounted(load);
</script>

<template>
  <PageLayout
    ><AsyncState
      :loading="loading"
      :error="!data ? error : ''"
      :empty="!v"
      title="아직 판결이 선고되지 않았습니다"
      description="재판 화면에서 현재 진행 상태를 확인할 수 있습니다."
      retry
      @retry="load"
      ><template #action
        ><AppButton :to="`/cases/${id}`" variant="secondary"
          >재판으로 돌아가기</AppButton
        ></template
      ><template v-if="v">
        <header class="verdict-head">
          <h1>{{ c.title }}</h1>
        </header>
        <div v-if="verdicts.length > 1" class="tabs">
          <button
            v-for="(item, i) in verdicts"
            :key="item.instance"
            :class="{ active: tab === i }"
            :aria-pressed="tab === i"
            @click="tab = i"
          >
            {{ item.instance }}심 판결
          </button>
        </div>
        <VerdictReveal
          :verdict="v"
          :title="c.title"
          :replay-to="replayTo"
          :reasons-open="reasonsOpen"
          @read="toggleReasons"
          @revealed="revealed = true"
        />
        <div v-show="revealed" class="after">
          <JuryEloResult v-if="revealed && myJury?.voted" :result="myJury" />
          <article id="judgment" class="judgment-document">
            <header class="judgment-heading">
              <div>
                <span class="judgment-meta"
                  >{{ c.caseNo }} · {{ v.instance }}심 ·
                  {{ formatDate(v.createdAt) }}</span
                >
                <h2>판결문</h2>
              </div>
              <span
                :key="`${v.instance}-${revealed}`"
                :class="['judgment-seal', `seal-${v.ruling}`]"
                aria-hidden="true"
                ><small>선 고</small><b>{{ rulingLabel(v.ruling) }}</b></span
              >
            </header>
            <div class="judgment-order">
              <span class="order-label">주 문</span>
              <p class="pre">{{ md(v.orderText) }}</p>
            </div>
            <section id="judgment-reasons" class="reasons-fold">
              <button
                type="button"
                class="reasons-toggle"
                :aria-expanded="reasonsOpen"
                @click="toggleReasons"
              >
                <h3>왜 이렇게 판단했나요?</h3>
                <span
                  >{{
                    reasonsOpen
                      ? "접기"
                      : `이유 ${v.reasons?.length || 0}가지 펼치기`
                  }}<AppIcon
                    name="down"
                    :size="16"
                    :class="{ flip: reasonsOpen }"
                /></span>
              </button>
              <ol v-show="reasonsOpen" class="judgment-reasons">
                <li v-for="(reason, i) in v.reasons" :key="i">
                  <h4>{{ md(reason.issue) }}</h4>
                  <p class="pre">{{ md(reason.judgment) }}</p>
                </li>
              </ol>
            </section>
            <section v-if="v.penalty" class="mission">
              <h3>탕탕 미션 🎯</h3>
              <p class="pre">{{ md(v.penalty) }}</p>
            </section>
            <footer class="judgment-footer">
              <p class="judgment-footnote">
                AI 모의재판의 결과이며 법적 효력이 없습니다.
              </p>
              <div class="next-actions">
                <AppButton size="sm" icon="bookmark" @click="saveCard"
                  >판결 카드 저장</AppButton
                ><AppButton
                  v-if="c.type === 'PUBLIC'"
                  size="sm"
                  icon="share"
                  variant="secondary"
                  @click="shareLink"
                  >링크 공유</AppButton
                >
              </div>
            </footer>
          </article>
          <p v-if="shareMsg" class="info-box" role="status">{{ shareMsg }}</p>

          <details
            v-if="
              v.citedLaws?.length ||
              v.citedPrecedents?.length ||
              v.publicStats?.length
            "
            class="fold"
          >
            <summary>판단에 참고한 자료</summary>
            <div class="sources">
              <section v-if="v.citedLaws?.length" class="judgment-section">
                <h3>근거 법령</h3>
                <p class="small muted">
                  판결 이유에 인용하고 검색 결과로 확인한 국가법령정보센터
                  조문입니다.
                </p>
                <LawList
                  :laws="v.citedLaws.map((l) => ({ ...l, content: l.excerpt }))"
                />
              </section>
              <section
                v-if="v.citedPrecedents?.length"
                class="judgment-section"
              >
                <h3>참고한 서비스 사례</h3>
                <p class="small muted">탕탕 내 모의재판 기록입니다.</p>
                <div class="row cited-records">
                  <span
                    v-for="record in v.citedPrecedents"
                    :key="record"
                    class="badge outline"
                    >{{ record }}</span
                  >
                </div>
              </section>
              <section v-if="v.publicStats?.length" class="judgment-section">
                <h3>제공된 참고 자료</h3>
                <ul class="source-list">
                  <li v-for="(source, i) in v.publicStats" :key="i">
                    <a
                      v-if="safeUrl(source.url)"
                      :href="safeUrl(source.url)"
                      target="_blank"
                      rel="noopener noreferrer"
                      >{{ source.title }}
                      <AppIcon name="external" :size="12" /></a
                    ><span v-else>{{ source.title }}</span
                    ><small>{{ source.org }} {{ source.period }}</small>
                  </li>
                </ul>
              </section>
            </div>
          </details>
          <p v-if="error" class="error" role="alert">{{ error }}</p>
          <p v-if="appealMsg" class="info-box" role="status">{{ appealMsg }}</p>
          <section v-if="data.appeal" class="card appeal-panel">
            <h3>항소가 접수된 재판이에요</h3>
            <p class="pre">{{ data.appeal.reason }}</p>
            <AppButton
              :to="{ path: `/cases/${id}`, query: { stay: '1' } }"
              variant="secondary"
              size="sm"
              >진행 상황 확인</AppButton
            >
          </section>
          <details v-if="canAppeal" class="fold">
            <summary>판단에 이의가 있나요? (항소 한 번 가능)</summary>
            <div class="appeal-panel">
              <label class="field"
                ><span>항소 사유</span
                ><textarea
                  v-model="appealReason"
                  class="textarea"
                  rows="3"
                  maxlength="300"
                  placeholder="어떤 내용이 다시 검토되어야 하나요?"
                /></label
              ><AppButton
                :disabled="!appealReason.trim() || busy"
                @click="confirmOpen = true"
                >항소장 제출</AppButton
              >
            </div>
          </details>
          <JuryConsent
            v-if="jury?.published"
            :id="id"
            :jury="jury"
            :status="c.status"
            @changed="load"
          />
          <section class="card">
            <CommentSection
              target-type="CASE"
              :target-id="id"
              title="판결에 대한 이야기"
              :limit="3"
              compact
              :guest-entry="
                !auth.loggedIn &&
                c.type === 'PUBLIC' &&
                c.status === 'SENTENCED'
              "
              :join-guest="() => auth.joinPublicCase(id)"
            />
          </section>
        </div>
        <AppDialog
          v-model="confirmOpen"
          title="항소장을 제출할까요?"
          confirm-label="항소장 제출"
          :busy="busy"
          @confirm="appeal"
          ><p>
            항소는 사건당 한 차례 가능합니다.
            {{
              c.type === "PUBLIC"
                ? "접수되면 배심원 투표가 다시 열리고 2심 판단을 받습니다."
                : "접수되면 AI 판사가 다시 판단합니다."
            }}
          </p></AppDialog
        >
      </template></AsyncState
    ></PageLayout
  >
</template>
<style scoped>
.verdict-head {
  margin-bottom: 18px;
  text-align: center;
}
.verdict-head h1 {
  font-size: clamp(1.4rem, 2.6vw, 1.95rem);
}
.tabs {
  margin-inline: auto;
}
.after {
  display: grid;
  gap: 14px;
  width: min(820px, 100%);
  margin-inline: auto;
}
.judgment-document {
  position: relative;
  scroll-margin-top: 92px;
  padding: 28px 32px 22px;
  border-radius: 20px;
  background:
    linear-gradient(90deg, var(--gold-2) 0 4px, transparent 4px), #fff;
  box-shadow: 0 0 0 1px var(--line);
}
.judgment-heading {
  display: flex;
  align-items: flex-start;
  justify-content: space-between;
  gap: 16px;
}
.judgment-meta {
  display: block;
  margin-bottom: 2px;
  color: var(--muted);
  font-size: 0.86rem;
  letter-spacing: 0.01em;
}
.judgment-heading h2 {
  font-family: var(--serif);
  font-size: 1.55rem;
  font-weight: 800;
  letter-spacing: 0.12em;
}
/* 판결 도장 - 선고가 끝나면 쾅 찍힙니다 */
.judgment-seal {
  display: grid;
  place-content: center;
  flex: none;
  width: 92px;
  height: 92px;
  margin: -6px -4px -18px 0;
  border: 3px solid #b8322a;
  border-radius: 50%;
  box-shadow:
    inset 0 0 0 3px #fff,
    inset 0 0 0 4.5px #b8322acc;
  color: #b8322a;
  text-align: center;
  rotate: -12deg;
  opacity: 0.88;
  mix-blend-mode: multiply;
  animation: seal 0.5s 0.15s var(--ease) both;
}
.judgment-seal small {
  font-size: 0.68rem;
  font-weight: 800;
  letter-spacing: 0.3em;
  text-indent: 0.3em;
}
.judgment-seal b {
  font-family: var(--serif);
  font-size: 1.22rem;
  font-weight: 900;
  line-height: 1.15;
  letter-spacing: -0.02em;
}
.seal-SETTLE b {
  font-size: 1.02rem;
}
@keyframes seal {
  from {
    opacity: 0;
    transform: scale(1.9);
  }
  70% {
    opacity: 0.95;
    transform: scale(0.94);
  }
}
.judgment-order {
  display: grid;
  grid-template-columns: auto 1fr;
  align-items: baseline;
  gap: 14px;
  margin: 18px 0 20px;
  padding: 16px 20px;
  border-radius: 14px;
  background: var(--tint);
}
.order-label {
  padding: 3px 9px;
  border-radius: 6px;
  background: var(--brown);
  color: #fff;
  font-size: 0.8rem;
  font-weight: 800;
  letter-spacing: 0.18em;
  white-space: nowrap;
}
.judgment-order p {
  color: var(--brown);
  font-size: 1.12rem;
  font-weight: 750;
  line-height: 1.6;
}
.judgment-document section + section {
  margin-top: 16px;
}
.judgment-document h3 {
  margin-bottom: 10px;
  font-size: 1.08rem;
}
.judgment-document section p {
  color: var(--ink-2);
  font-size: 1rem;
}
.reasons-fold {
  scroll-margin-top: 92px;
  border-block: 1px solid var(--line);
}
.reasons-toggle {
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 12px;
  width: 100%;
  padding: 12px 0;
  border: 0;
  background: none;
  color: inherit;
  font: inherit;
  text-align: left;
  cursor: pointer;
}
.judgment-document .reasons-toggle h3 {
  margin: 0;
}
.reasons-toggle span {
  display: inline-flex;
  align-items: center;
  gap: 4px;
  color: var(--green);
  font-size: 0.9rem;
  font-weight: 650;
  white-space: nowrap;
}
.reasons-toggle .flip {
  rotate: 180deg;
}
.judgment-reasons {
  display: grid;
  gap: 14px;
  margin: 0 0 16px;
  padding: 0;
  list-style: none;
  counter-reset: reason;
}
.judgment-reasons li {
  position: relative;
  padding-left: 38px;
  counter-increment: reason;
}
.judgment-reasons li::before {
  content: counter(reason);
  position: absolute;
  left: 0;
  display: grid;
  place-items: center;
  width: 26px;
  height: 26px;
  border-radius: 50%;
  background: var(--brown);
  color: #fff;
  font-size: 0.85rem;
  font-weight: 800;
}
.judgment-reasons h4 {
  margin-bottom: 2px;
  padding-top: 1px;
  font-size: 1.02rem;
}
.judgment-reasons p {
  line-height: 1.7;
}
.judgment-document .mission {
  display: flex;
  align-items: baseline;
  gap: 12px;
  padding: 12px 16px;
  border: 1.5px dashed var(--gold-2);
  border-radius: 12px;
  background: var(--gold-soft);
}
.judgment-document .mission h3 {
  flex: none;
  margin: 0;
  color: var(--gold);
  font-size: 0.92rem;
}
.judgment-document .mission p {
  color: var(--ink);
  font-size: 1.02rem;
  font-weight: 700;
}
.judgment-footer {
  display: flex;
  align-items: center;
  justify-content: space-between;
  flex-wrap: wrap;
  gap: 10px 16px;
  margin-top: 18px;
}
.judgment-footnote {
  color: var(--muted);
  font-size: 0.82rem;
}
.next-actions {
  display: flex;
  flex-wrap: wrap;
  gap: 8px;
}
@media (prefers-reduced-motion: reduce) {
  .judgment-seal {
    animation: none;
  }
}
.sources {
  display: grid;
  gap: 24px;
}
.sources h3 {
  margin-bottom: 8px;
}
.cited-records {
  margin-top: 10px;
}
.source-list {
  display: grid;
  gap: 10px;
  margin: 0;
  padding: 0;
  list-style: none;
}
.source-list a {
  color: var(--green);
  font-weight: 650;
}
.source-list small {
  display: block;
  color: var(--muted);
}
.appeal-panel {
  display: grid;
  justify-items: start;
  gap: 16px;
}
.appeal-panel .field {
  width: 100%;
}
@media (max-width: 640px) {
  .judgment-document {
    padding: 22px 18px 18px;
    border-radius: 16px;
  }
  .judgment-seal {
    width: 72px;
    height: 72px;
    margin-bottom: -8px;
  }
  .judgment-seal b {
    font-size: 1rem;
  }
  .judgment-order {
    grid-template-columns: 1fr;
    gap: 8px;
    padding: 14px 16px;
  }
  .judgment-order .order-label {
    justify-self: start;
  }
  .judgment-order p {
    font-size: 1.04rem;
  }
  .judgment-document .mission {
    flex-direction: column;
    gap: 4px;
  }
}
</style>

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
const replayTo = computed(() => ({ path: `/cases/${id}`, query: { stay: "1" } }));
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
              <h2>판결문</h2>
              <span>{{ formatDate(v.createdAt) }} · {{ v.instance }}심</span>
            </header>
            <p class="judgment-order pre">{{ md(v.orderText) }}</p>
            <section id="judgment-reasons" class="reasons-fold">
              <button
                type="button"
                class="reasons-toggle"
                :aria-expanded="reasonsOpen"
                @click="toggleReasons"
              >
                <h3>왜 이렇게 판단했나요?</h3>
                <span
                  >{{ reasonsOpen ? "접기" : `이유 ${v.reasons?.length || 0}가지 펼치기`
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
            <p class="judgment-footnote">
              AI 모의재판의 결과이며 법적 효력이 없습니다.
            </p>
          </article>

          <div class="next-actions">
            <AppButton @click="saveCard">판결 카드 저장</AppButton
            ><AppButton
              v-if="c.type === 'PUBLIC'"
              variant="secondary"
              @click="shareLink"
              >링크 공유</AppButton
            >
          </div>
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
  gap: 18px;
  width: min(820px, 100%);
  margin-inline: auto;
}
.judgment-document {
  scroll-margin-top: 92px;
  padding: 40px 46px;
  border-radius: 24px;
  background: #fff;
  box-shadow: 0 0 0 1px var(--line);
}
.judgment-heading {
  display: flex;
  align-items: baseline;
  justify-content: space-between;
  gap: 16px;
}
.judgment-heading h2 {
  font-size: 1.7rem;
  font-weight: 800;
}
.judgment-heading span {
  color: var(--muted);
}
.judgment-order {
  margin: 20px 0 34px;
  padding: 24px 26px;
  border-radius: var(--radius);
  background: var(--tint);
  color: var(--brown);
  font-size: 1.25rem;
  font-weight: 700;
  line-height: 1.6;
}
.judgment-document section + section {
  margin-top: 34px;
}
.judgment-document h3 {
  margin-bottom: 14px;
  font-size: 1.2rem;
}
.judgment-document section p {
  color: var(--ink-2);
  font-size: 1.05rem;
}
.reasons-fold {
  scroll-margin-top: 92px;
}
.reasons-toggle {
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 12px;
  width: 100%;
  margin-bottom: 14px;
  padding: 0;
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
  font-size: 0.92rem;
  font-weight: 650;
  white-space: nowrap;
}
.reasons-toggle .flip {
  rotate: 180deg;
}
.judgment-reasons {
  display: grid;
  gap: 22px;
  margin: 0;
  padding: 0;
  list-style: none;
  counter-reset: reason;
}
.judgment-reasons li {
  position: relative;
  padding-left: 46px;
  counter-increment: reason;
}
.judgment-reasons li::before {
  content: counter(reason);
  position: absolute;
  left: 0;
  display: grid;
  place-items: center;
  width: 32px;
  height: 32px;
  border-radius: 50%;
  background: var(--brown);
  color: #fff;
  font-weight: 800;
}
.judgment-reasons h4 {
  margin-bottom: 4px;
  padding-top: 3px;
  font-size: 1.1rem;
}
.judgment-document .mission {
  padding: 18px 22px;
  border: 1.5px dashed var(--gold-2);
  border-radius: 16px;
  background: var(--gold-soft);
  transform: rotate(-0.6deg);
}
.judgment-document .mission h3 {
  margin-bottom: 6px;
  color: var(--gold);
  font-size: 1.05rem;
}
.judgment-document .mission p {
  color: var(--ink);
  font-size: 1.12rem;
  font-weight: 700;
}
@media (prefers-reduced-motion: reduce) {
  .judgment-document .mission {
    transform: none;
  }
}
.judgment-footnote {
  margin-top: 34px;
  color: var(--muted);
  font-size: 0.85rem;
}
.next-actions {
  display: flex;
  justify-content: center;
  flex-wrap: wrap;
  gap: 12px;
  margin-block: 4px 8px;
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
    padding: 26px 20px;
    border-radius: 20px;
  }
  .judgment-order {
    padding: 18px;
    font-size: 1.12rem;
  }
}
</style>

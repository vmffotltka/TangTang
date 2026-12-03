<script setup>
import { computed, ref, watch } from 'vue'
import { askAiGuide, splitAiSource } from '@/api/ai'

/**
 * 관광지 AI 여행 안내 (Spring AI Planner, F1201~F1206)
 * 질문하면 서버가 필요한 조회(관광지 정보 · 현재 날씨)만 실행하고 그 결과로 답함.
 * 조회가 끝나면 날씨 수치와 실행한 조회를 먼저 보여 주고, 답변은 생성되는 대로 이어서 보여 줌.
 */
const props = defineProps({ contentId: { type: String, required: true } })

const SUGGESTIONS = ['지금 가면 춥지 않을까요?', '어떤 곳인가요?', '주변에 뭐가 있어요?']
const STEP_ICONS = {
  ATTRACTION: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M12 21s-7-6.2-7-11.5A7 7 0 0 1 19 9.5C19 14.8 12 21 12 21z"/><circle cx="12" cy="9.5" r="2.5"/></svg>',
  WEATHER: '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M12 3v1.5M5.6 5.6l1 1M3 12h1.5M17.4 6.6l1-1"/><path d="M8.5 13a3.5 3.5 0 1 1 6.8-1.2"/><path d="M8 20h9a3 3 0 0 0 0-6 4.5 4.5 0 0 0-8.6 1.2A2.4 2.4 0 0 0 8 20z"/></svg>',
}

const question = ref('')
// idle | thinking(조회 중) | streaming(답변 작성 중) | done | error
const status = ref('idle')
const prepared = ref(null) // { plan, resource }
const answer = ref('')
const source = ref('')
const error = ref('')
let requestId = 0

const loading = computed(() => status.value === 'thinking' || status.value === 'streaming')
const buttonLabel = computed(() => (loading.value ? '작성 중' : status.value === 'done' ? '다시 묻기' : status.value === 'error' ? '다시 시도' : '물어보기'))
const paragraphs = computed(() => answer.value.split(/\n{2,}/).filter(Boolean))
const weatherFacts = computed(() => {
  const w = prepared.value?.resource?.weather
  if (!w) return []
  return [w.temp != null && `${w.temp}°C`, w.humidity != null && `습도 ${w.humidity}%`, w.wind != null && `바람 ${w.wind}m/s`].filter(Boolean)
})
const steps = computed(() => prepared.value?.plan?.steps ?? [])

// 다른 관광지를 열면 처음 상태로
watch(() => props.contentId, () => {
  requestId++
  question.value = ''
  status.value = 'idle'
  prepared.value = null
  answer.value = ''
  source.value = ''
  error.value = ''
})

async function ask(text = question.value) {
  if (loading.value) return
  question.value = text
  const id = ++requestId
  const stale = () => id !== requestId
  status.value = 'thinking'
  prepared.value = null
  answer.value = ''
  source.value = ''
  error.value = ''
  try {
    const final = await askAiGuide(
      { contentId: props.contentId, question: text.trim() },
      {
        onPlan: (data) => {
          if (stale()) return
          prepared.value = data
          status.value = 'streaming'
        },
        onDelta: (chunk) => {
          if (!stale()) answer.value += chunk
        },
      },
    )
    if (stale()) return
    prepared.value ??= final
    const [body, src] = splitAiSource(final.answer) // 서버가 출처까지 정리한 최종 답변으로 바꿈
    answer.value = body
    source.value = src
    status.value = 'done'
  } catch (e) {
    if (stale()) return
    error.value = e.message
    status.value = 'error'
  }
}

function onEnter(event) {
  if (event.isComposing) return // 한글 조합 중 Enter 는 무시
  ask()
}
</script>

<template>
  <section class="detail-section detail-ai" :class="{ 'is-loading': loading }" aria-labelledby="detail-ai-title">
    <div class="detail-ai-head">
      <span class="detail-ai-icon" aria-hidden="true">
        <svg viewBox="0 0 24 24" fill="currentColor"><path d="M12 2.5l1.9 5.6 5.6 1.9-5.6 1.9L12 17.5l-1.9-5.6L4.5 10l5.6-1.9L12 2.5zM18.5 14.5l.9 2.6 2.6.9-2.6.9-.9 2.6-.9-2.6-2.6-.9 2.6-.9.9-2.6z" /></svg>
      </span>
      <div class="min-w-0">
        <h3 id="detail-ai-title" class="detail-ai-title">AI 여행 안내</h3>
        <p class="detail-ai-desc">궁금한 점을 적으면 필요한 정보만 조회해 답해드려요. 비워 두면 방문 참고점을 알려드려요.</p>
      </div>
    </div>
    <div class="detail-ai-ask">
      <label for="detail-ai-question" class="visually-hidden">AI에게 물어볼 내용</label>
      <input id="detail-ai-question" v-model="question" type="text" class="detail-ai-input" maxlength="500" autocomplete="off"
        placeholder="예: 지금 가면 춥지 않을까요?" @keydown.enter.prevent="onEnter" />
      <button type="button" class="detail-ai-send" :disabled="loading" @click="ask()">
        <span class="detail-ai-send-label">{{ buttonLabel }}</span>
        <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><path d="M5 12h14M13 6l6 6-6 6" /></svg>
      </button>
    </div>
    <div class="detail-ai-suggest" role="group" aria-label="추천 질문">
      <button v-for="q in SUGGESTIONS" :key="q" type="button" class="detail-ai-chip" :disabled="loading" @click="ask(q)">{{ q }}</button>
    </div>

    <div v-if="status !== 'idle'" class="detail-ai-result" role="status" aria-live="polite" :aria-busy="loading">
      <template v-if="status === 'thinking'">
        <div class="detail-ai-thinking"><span class="detail-ai-dots" aria-hidden="true"><i></i><i></i><i></i></span>필요한 정보를 고르고 조회하는 중이에요</div>
        <div class="detail-ai-skeleton" aria-hidden="true"><span></span><span></span><span></span></div>
      </template>
      <p v-else-if="status === 'error'" class="detail-ai-error">{{ error }}</p>
      <template v-else>
        <div class="detail-ai-answer" :class="status === 'streaming' ? 'is-streaming' : 'is-done'">
          <template v-if="status === 'streaming'"><p>{{ answer }}</p></template>
          <p v-for="(p, i) in paragraphs" v-else :key="i">{{ p }}</p>
        </div>
        <div v-if="weatherFacts.length" class="detail-ai-facts" aria-label="조회한 현재 날씨">
          <span v-for="f in weatherFacts" :key="f">{{ f }}</span>
        </div>
        <div class="detail-ai-meta" :class="{ 'is-empty': !steps.length && !source }">
          <div v-if="steps.length" class="detail-ai-plan">
            <span class="detail-ai-meta-label">실행한 조회</span>
            <template v-for="(s, i) in steps" :key="i">
              <span v-if="i" class="detail-ai-arrow" aria-hidden="true">→</span>
              <!-- 아이콘은 코드에 있는 고정 SVG -->
              <span class="detail-ai-step"><span v-html="STEP_ICONS[s.name] ?? ''"></span>{{ s.label }}</span>
            </template>
            <span v-if="prepared?.plan?.fallback" class="detail-ai-note">기본 계획으로 조회</span>
          </div>
          <p v-if="source" class="detail-ai-source">출처 · {{ source }}</p>
        </div>
      </template>
    </div>
  </section>
</template>

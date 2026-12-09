<script setup>
import { onMounted, ref, watch } from 'vue'
import { getGugunList, getSidoList } from '@/api/regions'

// 시도 · 구군 선택 (회원가입 · 마이페이지 · 지역별 관광지 공용) - v-model:sido, v-model:gugun
const sido = defineModel('sido', { default: '' })
const gugun = defineModel('gugun', { default: '' })
const props = defineProps({
  idPrefix: { type: String, required: true },
  size: { type: String, default: '' }, // 'sm'
  sidoPlaceholder: { type: String, default: '시도 선택' },
  gugunPlaceholder: { type: String, default: '구군 선택 (선택)' },
  errors: { type: Object, default: () => ({}) },
})
const emit = defineEmits(['error'])

const sidoList = ref([])
const gugunList = ref([])
const loadingGugun = ref(false)

/** 선택한 시도 · 구군 이름 (예: 갤러리 검색어) */
function names() {
  return {
    sidoName: sidoList.value.find((s) => s.code === sido.value)?.name ?? '',
    gugunName: gugunList.value.find((g) => g.code === gugun.value)?.name ?? '',
  }
}

/** 코드에서 시도 · 구군을 함께 맞춤 (예: 지도 중심 지역). 구군 목록을 다 받은 뒤 끝남 */
let skipSidoWatch = false
async function setRegion(sidoCode, gugunCode = '') {
  if (sido.value !== sidoCode) {
    skipSidoWatch = true
    sido.value = sidoCode
    await loadGugun(sidoCode, false)
  }
  gugun.value = gugunCode
}
defineExpose({ names, setRegion })

async function loadGugun(code, keep) {
  gugunList.value = []
  if (!keep) gugun.value = ''
  if (!code) return
  loadingGugun.value = true
  try {
    gugunList.value = await getGugunList(code)
    if (keep && !gugunList.value.some((g) => g.code === gugun.value)) gugun.value = ''
  } catch (e) {
    emit('error', `구군 목록을 불러오지 못했습니다. ${e.message}`)
  } finally {
    loadingGugun.value = false
  }
}

onMounted(async () => {
  try {
    sidoList.value = await getSidoList()
  } catch (e) {
    emit('error', `시도 목록을 불러오지 못했습니다. ${e.message}`)
  }
  await loadGugun(sido.value, true) // 마이페이지처럼 처음부터 값이 있는 경우
})

// 사용자가 시도를 바꾸면 구군 목록을 새로 (처음 값 채우기는 onMounted 에서 - 값이 있는 폼은 값을 채운 뒤 이 컴포넌트를 그림)
watch(sido, (code) => {
  if (skipSidoWatch) {
    skipSidoWatch = false
    return
  }
  loadGugun(code, false)
})

const selectClass = props.size === 'sm' ? 'form-select form-select-sm' : 'form-select'
</script>

<template>
  <div class="row g-2">
    <div class="col">
      <label :for="`${idPrefix}-sido`" class="visually-hidden">시도</label>
      <select :id="`${idPrefix}-sido`" v-model="sido" :class="[selectClass, { 'is-invalid': errors.sido }]">
        <option value="">{{ sidoPlaceholder }}</option>
        <option v-for="s in sidoList" :key="s.code" :value="s.code">{{ s.name }}</option>
      </select>
      <div class="invalid-feedback">{{ errors.sido }}</div>
    </div>
    <div class="col">
      <label :for="`${idPrefix}-gugun`" class="visually-hidden">구군</label>
      <select :id="`${idPrefix}-gugun`" v-model="gugun" :class="[selectClass, { 'is-invalid': errors.gugun }]"
        :disabled="!sido || loadingGugun">
        <option value="">{{ loadingGugun ? '불러오는 중...' : gugunPlaceholder }}</option>
        <option v-for="g in gugunList" :key="g.code" :value="g.code">{{ g.name }}</option>
      </select>
      <div class="invalid-feedback">{{ errors.gugun }}</div>
    </div>
  </div>
</template>

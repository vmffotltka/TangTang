<script setup>
import { ref, watch } from 'vue'
import { fetchDetail } from '@/api/attractions'
import { overviewLead } from '@/utils/format'
import { useUiStore } from '@/stores/ui'
import TypeBadge from './TypeBadge.vue'

// 지도 위 관광지 카드 (사진 · 유형 · 주소 · 소개 첫 문단 + 상세보기 + 화면별 버튼)
// action: { label, doneLabel, done }
const props = defineProps({
  attraction: { type: Object, required: true },
  large: { type: Boolean, default: false },
  action: { type: Object, default: null },
})
const emit = defineEmits(['close', 'detail', 'action'])
const ui = useUiStore()

const lead = ref(null) // null: 불러오는 중, '': 없음
const images = ref([])

watch(
  () => props.attraction.contentId,
  async () => {
    const target = props.attraction
    lead.value = null
    images.value = target.image ? [{ src: target.image, caption: target.title }] : []
    try {
      const detail = await fetchDetail(target.contentId)
      if (props.attraction.contentId !== target.contentId) return // 그사이 다른 곳을 열었음
      if (detail.images?.length) {
        images.value = detail.images.map((src, i) => ({ src, caption: `${detail.title} (${i + 1}/${detail.images.length})` }))
      }
      lead.value = overviewLead(detail.overview)
    } catch {
      if (props.attraction.contentId === target.contentId) lead.value = ''
    }
  },
  { immediate: true },
)
</script>

<template>
  <div class="map-info place-card" :class="{ 'is-large': large }">
    <div class="map-info-header">
      <strong :title="attraction.title">{{ attraction.title }}</strong>
      <button type="button" class="btn-close btn-sm" aria-label="정보창 닫기" @click="emit('close')"></button>
    </div>
    <div class="map-info-body">
      <button v-if="attraction.image" type="button" class="zoomable map-info-img" :aria-label="`${attraction.title} 사진 크게 보기`"
        @click="ui.openLightbox(images, 0)">
        <img :src="attraction.image" :alt="attraction.title" />
      </button>
      <div v-else class="map-info-noimg">사진 없음</div>
      <div class="min-w-0">
        <div class="mb-1"><TypeBadge :type-id="attraction.contentTypeId" /></div>
        <p class="place-card-addr">{{ attraction.addr || '주소 정보 없음' }}</p>
        <p v-if="attraction.tel" class="place-card-tel">{{ attraction.tel }}</p>
      </div>
    </div>
    <div v-if="lead !== ''" class="place-card-lead" aria-live="polite">
      <template v-if="lead === null">
        <span class="skeleton skeleton-line"></span>
        <span class="skeleton skeleton-line" style="width: 70%"></span>
      </template>
      <p v-else>{{ lead }}</p>
    </div>
    <div class="map-info-actions">
      <button type="button" class="btn btn-sm btn-outline-secondary" @click="emit('detail')">상세보기</button>
      <button v-if="action" type="button" class="btn btn-sm btn-primary" :disabled="action.done" @click="emit('action')">
        {{ action.done ? action.doneLabel : action.label }}
      </button>
    </div>
  </div>
</template>

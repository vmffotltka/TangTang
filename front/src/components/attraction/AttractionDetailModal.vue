<script setup>
import { computed, nextTick, onBeforeUnmount, onMounted, ref } from 'vue'
import { Modal } from 'bootstrap'
import { fetchDetail } from '@/api/attractions'
import { useUiStore } from '@/stores/ui'
import { hostOf, toOverviewBlocks } from '@/utils/format'
import TypeBadge from './TypeBadge.vue'
import AiGuide from './AiGuide.vue'
import DetailWeather from './DetailWeather.vue'
import DetailReviews from './DetailReviews.vue'

/**
 * 관광지 상세보기 모달 - 사진 슬라이드, 정보, AI 여행 안내, 소개(문단), 후기, 날씨 · 일출일몰
 * open(attraction) 으로 열고, 화면별 버튼(action: { label, doneLabel, done })은 props 로
 */
const props = defineProps({ action: { type: Object, default: null } })
const emit = defineEmits(['action'])
const ui = useUiStore()

const el = ref(null)
const body = ref(null)
let modal = null

const attraction = ref(null)
const detail = ref(null)
const error = ref('')
const slide = ref(0)
const overviewEl = ref(null)
const overviewExpanded = ref(false)
const overviewLong = ref(false)

const images = computed(() => (detail.value?.images ?? []).map((src, i, all) => ({ src, caption: `${detail.value.title} (${i + 1}/${all.length})` })))
const blocks = computed(() => toOverviewBlocks(detail.value?.overview))
const facts = computed(() => {
  const d = detail.value
  if (!d) return []
  return [
    { icon: 'addr', label: '주소', value: d.addr || '정보 없음' },
    d.zipcode && { icon: 'zipcode', label: '우편번호', value: d.zipcode },
    d.tel && { icon: 'tel', label: '전화', value: d.tel },
    d.homepage && { icon: 'homepage', label: '홈페이지', value: `${hostOf(d.homepage)} ↗`, href: d.homepage },
  ].filter(Boolean)
})

// 상세 정보 행 아이콘 (Bootstrap Icons 1.11.3, MIT License)
const ICONS = {
  addr: 'M8 16s6-5.686 6-10A6 6 0 0 0 2 6c0 4.314 6 10 6 10m0-7a3 3 0 1 1 0-6 3 3 0 0 1 0 6',
  zipcode: 'M4 4a3 3 0 0 0-3 3v6h6V7a3 3 0 0 0-3-3m0-1h8a4 4 0 0 1 4 4v6a1 1 0 0 1-1 1H1a1 1 0 0 1-1-1V7a4 4 0 0 1 4-4m2.646 1A4 4 0 0 1 8 7v6h7V7a3 3 0 0 0-3-3z',
  tel: 'M1.885.511a1.745 1.745 0 0 1 2.61.163L6.29 2.98c.329.423.445.974.315 1.494l-.547 2.19a.68.68 0 0 0 .178.643l2.457 2.457a.68.68 0 0 0 .644.178l2.189-.547a1.75 1.75 0 0 1 1.494.315l2.306 1.794c.829.645.905 1.87.163 2.611l-1.034 1.034c-.74.74-1.846 1.065-2.877.702a18.6 18.6 0 0 1-7.01-4.42 18.6 18.6 0 0 1-4.42-7.009c-.362-1.03-.037-2.137.703-2.877z',
  homepage: 'M0 8a8 8 0 1 1 16 0A8 8 0 0 1 0 8m7.5-6.923c-.67.204-1.335.82-1.887 1.855q-.215.403-.395.872c.705.157 1.472.257 2.282.287zM4.249 3.539q.214-.577.481-1.078a7 7 0 0 1 .597-.933A7 7 0 0 0 3.051 3.05q.544.277 1.198.49zM3.509 7.5c.036-1.07.188-2.087.436-3.008a9 9 0 0 1-1.565-.667A6.96 6.96 0 0 0 1.018 7.5zm1.4-2.741a12.3 12.3 0 0 0-.4 2.741H7.5V5.091c-.91-.03-1.783-.145-2.591-.332M8.5 5.09V7.5h2.99a12.3 12.3 0 0 0-.399-2.741c-.808.187-1.681.301-2.591.332zM4.51 8.5c.035.987.176 1.914.399 2.741A13.6 13.6 0 0 1 7.5 10.91V8.5zm3.99 0v2.409c.91.03 1.783.145 2.591.332.223-.827.364-1.754.4-2.741zm-3.282 3.696q.18.469.395.872c.552 1.035 1.218 1.65 1.887 1.855V11.91c-.81.03-1.577.13-2.282.287zm.11 2.276a7 7 0 0 1-.598-.933 9 9 0 0 1-.481-1.079 8.4 8.4 0 0 0-1.198.49 7 7 0 0 0 2.276 1.522zm-1.383-2.964A13.4 13.4 0 0 1 3.508 8.5h-2.49a6.96 6.96 0 0 0 1.362 3.675c.47-.258.995-.482 1.565-.667m6.728 2.964a7 7 0 0 0 2.275-1.521 8.4 8.4 0 0 0-1.197-.49 9 9 0 0 1-.481 1.078 7 7 0 0 1-.597.933M8.5 11.909v3.014c.67-.204 1.335-.82 1.887-1.855q.216-.403.395-.872A12.6 12.6 0 0 0 8.5 11.91zm3.555-.401c.57.185 1.095.409 1.565.667A6.96 6.96 0 0 0 14.982 8.5h-2.49a13.4 13.4 0 0 1-.437 3.008M14.982 7.5a6.96 6.96 0 0 0-1.362-3.675c-.47.258-.995.482-1.565.667.248.92.4 1.938.437 3.008zM11.27 2.461q.266.502.482 1.078a8.4 8.4 0 0 0 1.196-.49 7 7 0 0 0-2.275-1.52c.218.283.418.597.597.932m-.488 1.343a8 8 0 0 0-.395-.872C9.835 1.897 9.17 1.282 8.5 1.077V4.09c.81-.03 1.577-.13 2.282-.287z',
  photos: 'M4.502 9a1.5 1.5 0 1 0 0-3 1.5 1.5 0 0 0 0 3M14.002 13a2 2 0 0 1-2 2h-10a2 2 0 0 1-2-2V5A2 2 0 0 1 2 3a2 2 0 0 1 2-2h10a2 2 0 0 1 2 2v8a2 2 0 0 1-1.998 2M14 2H4a1 1 0 0 0-1 1h9.002a2 2 0 0 1 2 2v7A1 1 0 0 0 15 11V3a1 1 0 0 0-1-1M2.002 4a1 1 0 0 0-1 1v8l2.646-2.354a.5.5 0 0 1 .63-.062l2.66 1.773 3.71-3.71a.5.5 0 0 1 .577-.094l1.777 1.947V5a1 1 0 0 0-1-1z',
}

onMounted(() => {
  modal = new Modal(el.value)
  // 긴 소개 글은 앞부분만 보이고 '전체 소개 보기'로 펼침 (높이는 모달이 보인 뒤에 재야 정확)
  el.value.addEventListener('shown.bs.modal', measureOverview)
})
onBeforeUnmount(() => modal?.dispose())

function measureOverview() {
  const box = overviewEl.value
  if (!box) return
  overviewLong.value = box.scrollHeight > box.clientHeight + 4
  if (!overviewLong.value) overviewExpanded.value = true // 짧으면 흐림 처리 없이
}

async function open(target) {
  attraction.value = target
  detail.value = null
  error.value = ''
  slide.value = 0
  overviewExpanded.value = false
  overviewLong.value = false
  modal.show()
  if (body.value) body.value.scrollTop = 0
  try {
    const data = await fetchDetail(target.contentId)
    if (attraction.value?.contentId !== target.contentId) return // 그사이 다른 관광지를 열었음
    detail.value = data
    await nextTick()
    if (el.value.classList.contains('show')) requestAnimationFrame(measureOverview)
  } catch (e) {
    if (attraction.value?.contentId === target.contentId) error.value = e.message
  }
}

const hide = () => modal?.hide()

defineExpose({ open, hide })

const moveSlide = (step) => (slide.value = (slide.value + step + images.value.length) % images.value.length)
</script>

<template>
  <!-- body 로 옮김: 화면(main)의 등장 애니메이션이 쌓임 맥락을 만들어 모달이 배경(backdrop) 아래에 깔리지 않도록 -->
  <Teleport to="body">
  <div ref="el" class="modal fade detail-modal" tabindex="-1" aria-labelledby="detailModalLabel" aria-hidden="true">
    <div class="modal-dialog modal-lg modal-dialog-centered modal-dialog-scrollable">
      <div class="modal-content">
        <!-- 제목은 사진 위에 크게, 머리말은 닫기 버튼만 사진 위에 띄움 -->
        <div class="modal-header detail-header">
          <h1 id="detailModalLabel" class="visually-hidden">{{ attraction?.title }}</h1>
          <button type="button" class="btn-close detail-close" data-bs-dismiss="modal" aria-label="닫기"></button>
        </div>

        <div ref="body" class="modal-body p-0">
          <p v-if="error" class="text-danger text-center py-5 px-4 mb-0">{{ error }}</p>

          <!-- 불러오는 동안 뼈대 -->
          <div v-else-if="!detail" class="detail-skeleton" role="status" aria-label="상세 정보를 불러오는 중">
            <div class="skeleton skeleton-hero"></div>
            <div class="detail-content">
              <div class="skeleton skeleton-line" style="width: 45%"></div>
              <div class="skeleton skeleton-line" style="width: 70%"></div>
              <div class="skeleton skeleton-block"></div>
              <div class="skeleton skeleton-line"></div>
              <div class="skeleton skeleton-line" style="width: 85%"></div>
            </div>
          </div>

          <template v-else>
            <div class="detail-hero">
              <div v-if="images.length === 0" class="detail-hero-empty" aria-hidden="true"></div>
              <div v-else class="carousel slide carousel-fade h-100">
                <div class="carousel-inner h-100">
                  <div v-for="(img, i) in images" :key="img.src" class="carousel-item h-100" :class="{ active: i === slide }">
                    <button type="button" class="zoomable detail-slide" :aria-label="`${detail.title} 사진 ${i + 1} 크게 보기`"
                      @click="ui.openLightbox(images, i)">
                      <img :src="img.src" :alt="`${detail.title} 사진 ${i + 1}`" :loading="i > 0 ? 'lazy' : null" />
                    </button>
                  </div>
                </div>
                <template v-if="images.length > 1">
                  <button class="carousel-control-prev detail-nav" type="button" @click="moveSlide(-1)">
                    <span class="carousel-control-prev-icon" aria-hidden="true"></span><span class="visually-hidden">이전 사진</span>
                  </button>
                  <button class="carousel-control-next detail-nav" type="button" @click="moveSlide(1)">
                    <span class="carousel-control-next-icon" aria-hidden="true"></span><span class="visually-hidden">다음 사진</span>
                  </button>
                </template>
              </div>
              <button v-if="images.length" type="button" class="detail-photo-btn" @click="ui.openLightbox(images, slide)">
                <svg class="detail-fact-icon" viewBox="0 0 16 16" fill="currentColor" aria-hidden="true"><path :d="ICONS.photos" /></svg>
                <span>{{ slide + 1 }} / {{ images.length }}</span>
              </button>
              <div class="detail-hero-text">
                <TypeBadge :type-id="detail.contentTypeId" />
                <h2 class="detail-title">{{ detail.title }}</h2>
              </div>
            </div>

            <div class="detail-content">
              <ul class="detail-facts list-unstyled">
                <li v-for="f in facts" :key="f.icon">
                  <span class="detail-fact-badge">
                    <svg class="detail-fact-icon" viewBox="0 0 16 16" fill="currentColor" aria-hidden="true"><path :d="ICONS[f.icon]" /></svg>
                  </span>
                  <span class="min-w-0">
                    <span class="detail-fact-label">{{ f.label }}</span>
                    <span class="detail-fact-value">
                      <a v-if="f.href" :href="f.href" target="_blank" rel="noopener noreferrer" :title="f.href">{{ f.value }}</a>
                      <template v-else>{{ f.value }}</template>
                    </span>
                  </span>
                </li>
              </ul>

              <AiGuide :content-id="detail.contentId" />

              <section class="detail-section" aria-labelledby="detail-overview-title">
                <h3 id="detail-overview-title" class="detail-section-title">소개</h3>
                <div ref="overviewEl" class="detail-overview" :class="{ 'is-expanded': overviewExpanded }">
                  <p v-if="blocks.length === 0" class="text-secondary mb-0">등록된 소개 글이 없습니다.</p>
                  <p v-for="(b, i) in blocks" :key="i" :class="b.note ? 'detail-note' : (i === blocks.findIndex((x) => !x.note) ? 'detail-lead' : null)">{{ b.text }}</p>
                </div>
                <button v-if="overviewLong" type="button" class="detail-more" :aria-expanded="overviewExpanded"
                  @click="overviewExpanded = !overviewExpanded">{{ overviewExpanded ? '접기' : '전체 소개 보기' }}</button>
              </section>

              <section class="detail-section" aria-labelledby="detail-reviews-title">
                <h3 id="detail-reviews-title" class="detail-section-title">후기</h3>
                <DetailReviews :content-id="detail.contentId" :title="detail.title" />
              </section>

              <section class="detail-section" aria-labelledby="detail-weather-title">
                <h3 id="detail-weather-title" class="detail-section-title">날씨 · 일출/일몰</h3>
                <DetailWeather :lat="detail.lat" :lng="detail.lng" />
              </section>
            </div>
          </template>
        </div>

        <div class="modal-footer">
          <small class="text-secondary me-auto">출처: 한국관광공사 TourAPI · 카카오 · 기상청 · 한국천문연구원</small>
          <button type="button" class="btn btn-outline-secondary" data-bs-dismiss="modal">닫기</button>
          <button v-if="props.action" type="button" class="btn btn-primary" :disabled="props.action.done" @click="emit('action')">
            {{ props.action.done ? props.action.doneLabel : props.action.label }}
          </button>
        </div>
      </div>
    </div>
  </div>
  </Teleport>
</template>

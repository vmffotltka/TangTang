<script setup>
import { ref, watch } from 'vue'
import { fetchReviews } from '@/api/attractions'

/**
 * 상세보기 후기 (F119) - 다음 블로그 후기 3개 + 카카오맵 리뷰 · 별점 / 블로그 후기 더 보기 링크
 * 카카오맵 리뷰 · 별점은 공개 API 가 없어 카카오맵 장소 페이지로 연결 (서버가 근처의 같은 이름 장소를 찾아 줌)
 * 실패해도 상세 창의 다른 부분은 그대로, 이 영역만 링크로 대신함
 */
const props = defineProps({ contentId: { type: String, required: true }, title: { type: String, default: '' } })

const loading = ref(true)
const reviews = ref(null)

watch(
  () => props.contentId,
  async (contentId) => {
    loading.value = true
    reviews.value = null
    try {
      const data = await fetchReviews(contentId)
      if (props.contentId !== contentId) return // 그사이 다른 관광지를 열었음
      reviews.value = data
    } catch {
      if (props.contentId !== contentId) return
      reviews.value = null
    }
    loading.value = false
  },
  { immediate: true },
)

const mapUrl = () => reviews.value?.placeUrl || reviews.value?.mapSearchUrl || `https://map.kakao.com/?q=${encodeURIComponent(props.title)}`
const moreUrl = () => reviews.value?.moreUrl || `https://search.daum.net/search?w=blog&q=${encodeURIComponent(`${props.title} 후기`)}`
const formatDate = (datetime) => (datetime ? datetime.slice(0, 10).replaceAll('-', '.') : '')
</script>

<template>
  <div class="detail-reviews">
    <div v-if="loading" role="status" aria-label="후기를 불러오는 중">
      <div v-for="i in 3" :key="i" class="review-item">
        <div class="skeleton review-thumb"></div>
        <div class="flex-grow-1">
          <div class="skeleton skeleton-line" style="width: 80%"></div>
          <div class="skeleton skeleton-line mb-0" style="width: 40%"></div>
        </div>
      </div>
    </div>
    <template v-else>
      <ul v-if="reviews?.blogs?.length" class="review-list list-unstyled mb-0">
        <li v-for="b in reviews.blogs" :key="b.url">
          <a class="review-item" :href="b.url" target="_blank" rel="noopener noreferrer">
            <img v-if="b.thumbnail" class="review-thumb" :src="b.thumbnail" alt="" loading="lazy" referrerpolicy="no-referrer"
              @error="b.thumbnail = ''" />
            <span v-else class="review-thumb review-thumb-empty" aria-hidden="true">✍️</span>
            <span class="min-w-0">
              <span class="review-title">{{ b.title }}</span>
              <span class="review-summary">{{ b.contents }}</span>
              <span class="review-meta">{{ b.blogName }}<template v-if="b.datetime"> · {{ formatDate(b.datetime) }}</template></span>
            </span>
          </a>
        </li>
      </ul>
      <p v-else class="small text-secondary mb-0">블로그 후기를 불러오지 못했습니다. 아래 링크에서 바로 볼 수 있습니다.</p>
    </template>

    <div class="review-links">
      <a class="review-link review-link-map" :href="mapUrl()" target="_blank" rel="noopener noreferrer">
        카카오맵에서 리뷰·별점 보기 <span aria-hidden="true">↗</span>
      </a>
      <a class="review-link" :href="moreUrl()" target="_blank" rel="noopener noreferrer">
        블로그 후기 더 보기 <span aria-hidden="true">↗</span>
      </a>
    </div>
  </div>
</template>

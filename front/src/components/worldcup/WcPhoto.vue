<script setup>
import { computed, ref, watch } from 'vue'
import { HERO_IMAGE, validImage } from '@/utils/worldcup'

// 관광지 사진 (없거나 불러오지 못하면 여행 일러스트로 대신)
const props = defineProps({ candidate: { type: Object, required: true }, eager: { type: Boolean, default: false } })

const broken = ref(false)
watch(() => props.candidate.image, () => (broken.value = false))
const image = computed(() => (broken.value ? '' : validImage(props.candidate.image)))
const alt = computed(() => (image.value ? props.candidate.title : broken.value ? '여행 일러스트 · 사진을 불러오지 못함' : '여행 일러스트 · 등록된 사진 없음'))
</script>

<template>
  <span class="wc-photo">
    <img :src="image || HERO_IMAGE" :alt="alt" :loading="eager ? 'eager' : 'lazy'" @error="broken = true" />
    <span v-if="!image" class="wc-photo-label">{{ broken ? '사진을 불러오지 못함' : '등록된 사진 없음' }}</span>
  </span>
</template>

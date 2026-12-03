<script setup>
// 지도 위 정보창: 이름 · 사진 · 도로명/지번 주소 (+ 아래 줄). 핫플 위치 · 등록된 핫플에서 씀
defineProps({
  title: { type: String, required: true },
  image: { type: String, default: '' },
  roadAddr: { type: String, default: '' },
  jibunAddr: { type: String, default: '' },
  extra: { type: String, default: '' },
  raised: { type: Boolean, default: false }, // 빨간 별 핀이 일반 핀보다 커서 조금 더 띄움
})
defineEmits(['close'])
</script>

<template>
  <div class="map-info" :class="{ 'is-raised': raised }">
    <div class="map-info-header">
      <strong :title="title">{{ title }}</strong>
      <button type="button" class="btn-close btn-sm" aria-label="정보창 닫기" @click="$emit('close')"></button>
    </div>
    <div class="map-info-body">
      <img v-if="image" :src="image" :alt="title" />
      <div v-else class="map-info-noimg">사진 없음</div>
      <div class="min-w-0">
        <p v-if="roadAddr" class="mb-1"><span class="text-secondary">도로명</span> {{ roadAddr }}</p>
        <p v-if="jibunAddr" class="mb-1"><span class="text-secondary">지번</span> {{ jibunAddr }}</p>
        <p v-if="!roadAddr && !jibunAddr" class="mb-1 text-secondary">주소 정보 없음</p>
        <p v-if="extra" class="mb-0 text-secondary">{{ extra }}</p>
      </div>
    </div>
  </div>
</template>

<script setup>
import { computed, nextTick, ref, watch } from 'vue'
import { useUiStore } from '@/stores/ui'

// 사진 크게 보기 - ← → 로 넘기기, Esc · 바깥 클릭으로 닫기 (모달 위에서 열려도 모달은 그대로)
const ui = useUiStore()
const index = ref(0)
const closeButton = ref(null)
// 열려 있는 모달 안에 붙여야 모달의 포커스 가두기가 키보드 조작을 가로채지 않음
const target = ref('body')
let opener = null

const items = computed(() => ui.lightbox?.items ?? [])
const item = computed(() => items.value[index.value])

watch(
  () => ui.lightbox,
  async (value) => {
    document.documentElement.classList.toggle('lightbox-open', Boolean(value))
    if (!value) {
      opener?.focus?.()
      return
    }
    opener = document.activeElement
    target.value = document.querySelector('.modal.show') ? '.modal.show' : 'body'
    index.value = value.index
    await nextTick()
    closeButton.value?.focus()
  },
)

function move(step) {
  index.value = (index.value + step + items.value.length) % items.value.length
}

function onKeydown(event) {
  if (['Escape', 'ArrowLeft', 'ArrowRight'].includes(event.key)) {
    event.preventDefault()
    event.stopPropagation() // 모달까지 닫히지 않도록
  }
  if (event.key === 'Escape') ui.closeLightbox()
  if (event.key === 'ArrowLeft') move(-1)
  if (event.key === 'ArrowRight') move(1)
}
</script>

<template>
  <Teleport :to="target">
    <div v-if="ui.lightbox && item" class="lightbox" role="dialog" aria-modal="true" aria-label="사진 크게 보기"
      @click.self="ui.closeLightbox()" @keydown="onKeydown">
      <button ref="closeButton" type="button" class="lightbox-btn lightbox-close" aria-label="닫기" @click="ui.closeLightbox()">✕</button>
      <button v-if="items.length > 1" type="button" class="lightbox-btn lightbox-prev" aria-label="이전 사진" @click="move(-1)">‹</button>
      <figure class="lightbox-figure">
        <img class="lightbox-img" :src="item.src" :alt="item.caption || '사진'" />
        <figcaption class="lightbox-caption">{{ item.caption }}</figcaption>
      </figure>
      <button v-if="items.length > 1" type="button" class="lightbox-btn lightbox-next" aria-label="다음 사진" @click="move(1)">›</button>
      <span class="lightbox-count" aria-live="polite">{{ items.length > 1 ? `${index + 1} / ${items.length}` : '' }}</span>
    </div>
  </Teleport>
</template>

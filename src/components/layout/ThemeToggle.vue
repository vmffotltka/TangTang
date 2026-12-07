<script setup>
import { nextTick, onBeforeUnmount, onMounted, ref } from 'vue'
import { useThemeStore } from '@/stores/theme'

const theme = useThemeStore()
const root = ref(null)
const trigger = ref(null)
const panel = ref(null)
const open = ref(false)
const options = [
  { value: 'light', label: '라이트 모드', icon: 'M12 3V1m0 22v-2M3 12H1m22 0h-2M5.6 5.6 4.2 4.2m15.6 15.6-1.4-1.4M5.6 18.4l-1.4 1.4M19.8 4.2l-1.4 1.4M17 12a5 5 0 1 1-10 0 5 5 0 0 1 10 0Z' },
  { value: 'dark', label: '다크 모드', icon: 'M20.8 13.1A9 9 0 0 1 10.9 3.2 9 9 0 1 0 20.8 13.1Z' },
  { value: 'system', label: '시스템 설정', icon: 'M4 3h16a1 1 0 0 1 1 1v12H3V4a1 1 0 0 1 1-1Zm4 18h8m-4-5v5' },
]

async function toggle(focusOption = false) {
  open.value = focusOption || !open.value
  if (focusOption) {
    await nextTick()
    panel.value?.querySelector('[aria-checked="true"]')?.focus()
  }
}

function close(restoreFocus = false) {
  open.value = false
  if (restoreFocus) trigger.value?.focus()
}

function onEscape(event) {
  if (!open.value) return
  event.preventDefault()
  event.stopPropagation()
  close(true)
}

async function onOptionKey(event, index) {
  if (!['ArrowDown', 'ArrowRight', 'ArrowUp', 'ArrowLeft', 'Home', 'End'].includes(event.key)) return
  event.preventDefault()
  const direction = ['ArrowDown', 'ArrowRight'].includes(event.key) ? 1 : -1
  let next = (index + direction + options.length) % options.length
  if (event.key === 'Home') next = 0
  if (event.key === 'End') next = options.length - 1
  theme.setPreference(options[next].value)
  await nextTick()
  panel.value?.querySelectorAll('[role="radio"]')[next]?.focus()
}

function onOutsidePointer(event) {
  if (!root.value?.contains(event.target)) close()
}
function onFocusOut(event) {
  if (event.relatedTarget && !root.value?.contains(event.relatedTarget)) close()
}

onMounted(() => document.addEventListener('pointerdown', onOutsidePointer))
onBeforeUnmount(() => document.removeEventListener('pointerdown', onOutsidePointer))
</script>

<template>
  <div ref="root" class="theme-control" @keydown.esc="onEscape" @focusout="onFocusOut">
    <button ref="trigger" type="button" class="theme-trigger" :aria-expanded="open" aria-controls="theme-options"
      :aria-label="`화면 모드 설정, 현재 ${theme.resolvedTheme === 'dark' ? '다크' : '라이트'} 모드`" title="화면 모드 설정"
      @click="toggle()" @keydown.down.prevent="toggle(true)">
      <svg viewBox="0 0 24 24" aria-hidden="true"><path :d="options[theme.resolvedTheme === 'dark' ? 1 : 0].icon" /></svg>
    </button>
    <div v-if="open" id="theme-options" ref="panel" class="theme-popover" role="radiogroup" aria-labelledby="theme-heading">
      <p id="theme-heading">화면 모드</p>
      <button v-for="(option, index) in options" :key="option.value" type="button" role="radio" class="theme-option"
        :aria-checked="theme.preference === option.value" :tabindex="theme.preference === option.value ? 0 : -1"
        @click="theme.setPreference(option.value)" @keydown="onOptionKey($event, index)">
        <svg viewBox="0 0 24 24" aria-hidden="true"><path :d="option.icon" /></svg>
        <span>{{ option.label }}</span>
        <svg v-if="theme.preference === option.value" class="theme-check" viewBox="0 0 24 24" aria-hidden="true"><path d="m5 12 4 4L19 6" /></svg>
      </button>
    </div>
  </div>
</template>

<style scoped>
.theme-control { position: relative; }
.theme-trigger { display: grid; place-items: center; width: 40px; height: 40px; padding: 9px; border: 0; border-radius: 50%; background: transparent; color: var(--et-muted); transition: background-color 150ms, color 150ms; }
.theme-trigger:hover, .theme-trigger[aria-expanded='true'] { background: var(--et-surface-alt); color: var(--et-ink); }
svg { width: 20px; height: 20px; fill: none; stroke: currentColor; stroke-width: 1.6; stroke-linecap: round; stroke-linejoin: round; }
.theme-popover { position: absolute; top: calc(100% + 16px); right: 0; z-index: 3; width: 208px; padding: 8px; border: 1px solid var(--et-line); border-radius: 16px; background: var(--et-surface); box-shadow: var(--et-shadow-lg); }
.theme-popover > p { margin: 0; padding: 8px 10px; color: var(--et-muted); font-size: 12px; font-weight: 600; }
.theme-option { display: flex; align-items: center; gap: 10px; width: 100%; min-height: 44px; padding: 10px; border: 0; border-radius: 10px; background: transparent; color: var(--et-text); font-size: 14px; text-align: left; }
.theme-option:hover { background: var(--et-surface-hover); }
.theme-option[aria-checked='true'] { background: var(--et-primary-soft); color: var(--et-primary); }
.theme-check { margin-left: auto; width: 16px; height: 16px; stroke-width: 2; }
@media (max-width: 599px) {
  .theme-trigger { width: 36px; height: 40px; padding: 8px; }
  .theme-popover { right: -72px; }
}
@media (prefers-reduced-motion: reduce) { .theme-trigger { transition: none; } }
</style>

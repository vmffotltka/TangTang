import { computed, onScopeDispose, ref, watch } from 'vue'
import { defineStore } from 'pinia'

const STORAGE_KEY = 'enjoytrip-theme'
const normalize = (value) => value === 'light' || value === 'dark' ? value : 'system'

export const useThemeStore = defineStore('theme', () => {
  const preference = ref(normalize(document.documentElement.dataset.themePreference))
  const systemQuery = window.matchMedia('(prefers-color-scheme: dark)')
  const systemDark = ref(systemQuery.matches)
  const resolvedTheme = computed(() => preference.value === 'system' ? (systemDark.value ? 'dark' : 'light') : preference.value)

  function setPreference(value) {
    if (!['light', 'dark', 'system'].includes(value)) return
    preference.value = value
    try {
      if (value === 'system') localStorage.removeItem(STORAGE_KEY)
      else localStorage.setItem(STORAGE_KEY, value)
    } catch {
      // 저장이 제한되어도 현재 화면에서는 선택한 테마를 사용할 수 있습니다.
    }
  }

  function onSystemChange(event) { systemDark.value = event.matches }
  function onStorageChange(event) {
    if (event.key === STORAGE_KEY || event.key === null) preference.value = normalize(event.newValue)
  }

  watch([preference, resolvedTheme], ([choice, theme]) => {
    const root = document.documentElement
    root.dataset.themePreference = choice
    root.dataset.theme = theme
    root.dataset.bsTheme = theme
    const meta = document.querySelector('meta[name="theme-color"]')
    if (meta) meta.content = theme === 'dark' ? '#191c21' : '#ffffff'
  }, { immediate: true, flush: 'sync' })

  systemQuery.addEventListener('change', onSystemChange)
  window.addEventListener('storage', onStorageChange)
  onScopeDispose(() => {
    systemQuery.removeEventListener('change', onSystemChange)
    window.removeEventListener('storage', onStorageChange)
  })

  return { preference, resolvedTheme, setPreference }
})

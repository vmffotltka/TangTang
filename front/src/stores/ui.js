import { defineStore } from 'pinia'
import { ref } from 'vue'

/** 화면 공통 상태 - 로그인/회원가입 모달, 알림(토스트), 사진 크게 보기 */
export const useUiStore = defineStore('ui', () => {
  // 'login' | 'signup' | 'find' | null
  const authModal = ref(null)
  // 로그인한 뒤 이동할 경로 (로그인이 필요한 화면에서 모달을 띄웠을 때)
  const afterLogin = ref(null)

  function openAuth(kind = 'login', { redirect = null } = {}) {
    authModal.value = kind
    if (redirect) afterLogin.value = redirect
  }

  function closeAuth() {
    authModal.value = null
  }

  /* ---------- 알림 ---------- */
  const toasts = ref([])
  let nextId = 1

  /** type: info | success | danger, link: { to, label } */
  function notify(message, { type = 'info', link = null, timeout = 3500 } = {}) {
    const id = nextId++
    toasts.value.push({ id, message, type, link })
    setTimeout(() => dismiss(id), timeout)
  }

  function dismiss(id) {
    toasts.value = toasts.value.filter((t) => t.id !== id)
  }

  /* ---------- 사진 크게 보기 ---------- */
  const lightbox = ref(null) // { items: [{ src, caption }], index }

  function openLightbox(items, index = 0) {
    if (items.length > 0) lightbox.value = { items, index }
  }

  function closeLightbox() {
    lightbox.value = null
  }

  return { authModal, afterLogin, openAuth, closeAuth, toasts, notify, dismiss, lightbox, openLightbox, closeLightbox }
})

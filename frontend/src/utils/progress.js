import { useNProgress } from '@vueuse/integrations/useNProgress'
import 'nprogress/nprogress.css'

/**
 * 화면 위쪽 진행 표시줄 (nprogress + @vueuse/integrations)
 * 화면 이동과 서버 요청이 겹쳐도 모두 끝날 때 한 번만 닫히도록 개수를 셈
 */
const { start, done } = useNProgress(null, { showSpinner: false, trickleSpeed: 120 })
let pending = 0

export function startProgress() {
  if (pending++ === 0) start()
}

export function doneProgress() {
  pending = Math.max(0, pending - 1)
  if (pending === 0) done()
}

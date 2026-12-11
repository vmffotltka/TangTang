import { onBeforeUnmount, ref, watch } from "vue";

const reduced = () =>
  window.matchMedia?.("(prefers-reduced-motion: reduce)").matches;

/**
 * v-reveal - 화면에 들어올 때 아래에서 떠오르며 나타납니다.
 * 순번 또는 { index, from: 'left' | 'right' | 'up' }를 받습니다.
 * 각 요소는 최초 진입 때만 나타나므로 자동 갱신 중에는 다시 움직이지 않습니다.
 */
let observer = null;
function getObserver() {
  if (observer || typeof IntersectionObserver === "undefined") return observer;
  observer = new IntersectionObserver(
    (entries) => {
      for (const e of entries) {
        if (!e.isIntersecting) continue;
        e.target.classList.add("is-in");
        observer.unobserve(e.target);
      }
    },
    { rootMargin: "0px 0px -24px 0px", threshold: 0.04 },
  );
  return observer;
}

export const vReveal = {
  mounted(el, binding) {
    const io = getObserver();
    if (!io || reduced()) return;
    el.classList.add("reveal");
    const options = binding.value;
    const i = Number(options?.index ?? options) || 0;
    const from = options?.from;
    el.style.setProperty("--delay", `${Math.max(0, Math.min(i, 5)) * 70}ms`);
    el.style.setProperty(
      "--reveal-x",
      from === "left" ? "-18px" : from === "right" ? "18px" : "0px",
    );
    el.style.setProperty(
      "--reveal-y",
      from === "left" || from === "right" ? "0px" : "16px",
    );
    io.observe(el);
  },
  unmounted(el) {
    observer?.unobserve(el);
  },
};

/** 숫자가 0 에서 목표값까지 올라갑니다. */
export function useCountUp(source, duration = 1100) {
  const value = ref(0);
  let raf = 0;
  function run(target) {
    cancelAnimationFrame(raf);
    if (target == null) return;
    if (reduced()) {
      value.value = target;
      return;
    }
    const from = value.value;
    const start = performance.now();
    const tick = (now) => {
      const t = Math.min(1, (now - start) / duration);
      const eased = 1 - Math.pow(1 - t, 3);
      value.value = Math.round(from + (target - from) * eased);
      if (t < 1) raf = requestAnimationFrame(tick);
    };
    raf = requestAnimationFrame(tick);
  }
  watch(source, run, { immediate: true });
  onBeforeUnmount(() => cancelAnimationFrame(raf));
  return value;
}

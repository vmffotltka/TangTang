import { onBeforeUnmount, ref, watch } from "vue";

const reduced = () =>
  window.matchMedia?.("(prefers-reduced-motion: reduce)").matches;

/**
 * v-reveal - 화면에 들어올 때 아래에서 떠오르며 나타납니다.
 * 값으로 순번을 주면 그만큼 늦게 나타나 목록이 차례로 보입니다. 예) v-reveal="i"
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
    { rootMargin: "0px 0px -8% 0px", threshold: 0.08 },
  );
  return observer;
}

export const vReveal = {
  mounted(el, binding) {
    const io = getObserver();
    if (!io || reduced()) return;
    el.classList.add("reveal");
    const i = Number(binding.value) || 0;
    el.style.setProperty("--delay", `${Math.min(i, 8) * 70}ms`);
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

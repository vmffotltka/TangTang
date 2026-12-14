/** 법봉 소리 "탕!" - 음원 파일 없이 짧은 나무 타격음을 만듭니다. 소리는 사용자가 켰을 때만 납니다. */
let context;
export function playGavel() {
  const Audio = window.AudioContext || window.webkitAudioContext;
  if (!Audio) return;
  context ??= new Audio();
  context.resume?.();
  const now = context.currentTime;
  for (const [freq, level, length] of [
    [190, 0.5, 0.2],
    [95, 0.6, 0.32],
    [820, 0.16, 0.05],
  ]) {
    const osc = context.createOscillator();
    const gain = context.createGain();
    osc.type = "triangle";
    osc.frequency.setValueAtTime(freq, now);
    osc.frequency.exponentialRampToValueAtTime(freq * 0.55, now + length);
    gain.gain.setValueAtTime(level, now);
    gain.gain.exponentialRampToValueAtTime(0.001, now + length);
    osc.connect(gain).connect(context.destination);
    osc.start(now);
    osc.stop(now + length);
  }
}

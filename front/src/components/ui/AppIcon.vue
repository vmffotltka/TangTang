<script setup>
defineProps({
  name: { type: String, default: "scale" },
  size: { type: [Number, String], default: 20 },
});
const paths = {
  scale: [
    "M12 3v17M5 21h14M4 7h16M12 5l-8 2M12 5l8 2",
    "M4 7L1 14h6L4 7ZM20 7l-3 7h6l-3-7ZM1 14c0 3 6 3 6 0M17 14c0 3 6 3 6 0",
  ],
  arrow: ["M4 12h16M14 6l6 6-6 6"],
  back: ["M20 12H4M10 6l-6 6 6 6"],
  chevron: ["m9 5 7 7-7 7"],
  down: ["m6 9 6 6 6-6"],
  plus: ["M12 5v14M5 12h14"],
  close: ["m6 6 12 12M6 18 18 6"],
  check: ["m5 12 4 4L19 6"],
  search: ["M21 21l-5-5", "M18 10a8 8 0 1 1-16 0 8 8 0 0 1 16 0Z"],
  document: [
    "M14 2H5a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h14a2 2 0 0 0 2-2V9l-7-7Z",
    "M14 2v7h7M7 13h10M7 17h7",
  ],
  chat: [
    "M21 11a9 9 0 0 1-9 9H3l1.5-4A9 9 0 1 1 21 11Z",
    "M8 11h.01M12 11h.01M16 11h.01",
  ],
  lock: [
    "M6 11h12a1 1 0 0 1 1 1v8a1 1 0 0 1-1 1H6a1 1 0 0 1-1-1v-8a1 1 0 0 1 1-1Z",
    "M8 11V7a4 4 0 0 1 8 0v4M12 15v3",
  ],
  people: [
    "M16 21v-2a4 4 0 0 0-4-4H6a4 4 0 0 0-4 4v2M22 21v-2a4 4 0 0 0-3-3.87",
    "M13 7a4 4 0 1 1-8 0 4 4 0 0 1 8 0ZM17 3a4 4 0 0 1 0 8",
  ],
  clock: ["M22 12a10 10 0 1 1-20 0 10 10 0 0 1 20 0ZM12 6v6l4 2"],
  copy: ["M9 9h12v12H9zM15 5V3H3v12h2"],
  share: [
    "M18 8a3 3 0 1 0 0-6 3 3 0 0 0 0 6ZM6 15a3 3 0 1 0 0-6 3 3 0 0 0 0 6ZM18 22a3 3 0 1 0 0-6 3 3 0 0 0 0 6Z",
    "m8.6 13.5 6.8 4M15.4 6.5l-6.8 4",
  ],
  external: [
    "M15 3h6v6M10 14 21 3M11 3H5a2 2 0 0 0-2 2v14a2 2 0 0 0 2 2h14a2 2 0 0 0 2-2v-6",
  ],
  send: ["m22 2-7 20-4-9-9-4 20-7ZM22 2 11 13"],
  building: ["m2 9 10-6 10 6H2ZM3 21h18M5 10v8M10 10v8M14 10v8M19 10v8"],
  shield: ["m12 2 9 4v6c0 6-9 10-9 10S3 18 3 12V6l9-4Z", "m8 12 3 3 5-6"],
  menu: ["M4 6h16M4 12h16M4 18h16"],
  logout: ["M9 21H4V3h5M14 8l5 4-5 4M8 12h11"],
  refresh: [
    "M20 7v5h-5M4 17v-5h5",
    "M5.1 7a8 8 0 0 1 13.2-2L20 7M4 17l1.7 2A8 8 0 0 0 19 17",
  ],
  play: ["M7 4v16l13-8L7 4Z"],
  pause: ["M8 5v14M16 5v14"],
  next: ["M6 5v14l9-7-9-7ZM18 5v14"],
  prev: ["M18 5v14l-9-7 9-7ZM6 5v14"],
  sound: ["M3 9v6h4l6 5V4L7 9H3ZM17 9a4 4 0 0 1 0 6M20 6a9 9 0 0 1 0 12"],
  mute: ["M3 9v6h4l6 5V4L7 9H3ZM17 9l5 6M22 9l-5 6"],
  info: ["M22 12a10 10 0 1 1-20 0 10 10 0 0 1 20 0ZM12 11v6M12 7h.01"],
  user: ["M20 21v-2a7 7 0 0 0-14 0v2", "M17 7a4 4 0 1 1-8 0 4 4 0 0 1 8 0Z"],
  bookmark: ["M5 3h14v19l-7-4-7 4V3Z"],
  briefcase: ["M3 7h18v14H3V7ZM8 7V3h8v4M3 12c5 3 13 3 18 0M10 13h4v3h-4z"],
  eye: [
    "M1 12s4-7 11-7 11 7 11 7-4 7-11 7S1 12 1 12Z",
    "M15 12a3 3 0 1 1-6 0 3 3 0 0 1 6 0Z",
  ],
};
</script>
<template>
  <svg
    :width="size"
    :height="size"
    viewBox="0 0 24 24"
    fill="none"
    stroke="currentColor"
    stroke-width="1.5"
    stroke-linecap="round"
    stroke-linejoin="round"
    aria-hidden="true"
    class="app-icon"
  >
    <path v-for="(d, i) in paths[name] || paths.scale" :key="i" :d="d" />
  </svg>
</template>
<style scoped>
.app-icon {
  flex: none;
  vertical-align: middle;
}
</style>

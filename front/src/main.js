import { createApp } from 'vue'
import { createPinia } from 'pinia'
import App from './App.vue'
import router from './router'
import { vReveal } from './utils/motion'
import 'pretendard/dist/web/variable/pretendardvariable-dynamic-subset.css'
import '@fontsource-variable/noto-serif-kr'
import './assets/main.css'

createApp(App).use(createPinia()).use(router).directive('reveal', vReveal).mount('#app')

<script setup>
import { computed, onMounted, ref } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import http from '@/api/http'
import { KINDS } from '@/utils/posts'

const props = defineProps({ kind: String })
const k = computed(() => KINDS[props.kind])
const route = useRoute()
const router = useRouter()
const id = route.params.id
const form = ref({ title: '', content: '', pinned: false })
const error = ref('')
const busy = ref(false)

onMounted(async () => {
  if (!id) return
  const p = await http.get(`${k.value.api}/${id}`)
  form.value = { title: p.title, content: p.content, pinned: !!p.pinned }
})

async function save() {
  busy.value = true
  error.value = ''
  try {
    const p = id ? await http.put(`${k.value.api}/${id}`, form.value) : await http.post(k.value.api, form.value)
    router.replace(`${k.value.path}/${p[k.value.idKey] ?? id}`)
  } catch (e) {
    error.value = e.message
  } finally {
    busy.value = false
  }
}
</script>

<template>
  <div class="narrow">
    <div class="page-head"><p class="eyebrow">{{ k.screen }} · {{ k.title }}</p><h1>{{ id ? '글 수정' : kind === 'qna' ? '질문하기' : '글쓰기' }}</h1></div>
    <form class="card stack" @submit.prevent="save">
      <label class="field"><span>제목</span><input v-model="form.title" class="input" maxlength="100" required /></label>
      <label class="field"><span>내용</span><textarea v-model="form.content" class="textarea" rows="12" maxlength="5000" required /><small>실명 · 연락처는 자동으로 가려집니다.</small></label>
      <label v-if="kind === 'notice'" class="row"><input v-model="form.pinned" type="checkbox" /> 상단 고정</label>
      <p v-if="error" class="error">{{ error }}</p>
      <div class="row"><button type="button" class="btn" @click="router.back()">취소</button><span class="spacer" /><button class="btn primary" :disabled="busy">저장</button></div>
    </form>
  </div>
</template>

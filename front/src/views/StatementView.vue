<script setup>
import { computed, onMounted, ref } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import http from '@/api/http'
import { SIDE } from '@/utils/format'

const route = useRoute()
const router = useRouter()
const id = route.params.id
const data = ref(null)
const items = ref([])
const error = ref('')
const saved = ref('')
const busy = ref(false)
const TYPES = { FACT: '사실', CLAIM: '주장', EVIDENCE: '증거' }

const editable = computed(() => data.value && !data.value.statement?.confirmed)

async function load() {
  try {
    data.value = await http.get(`/cases/${id}/statement`)
    items.value = (data.value.statement?.items || []).map((i) => ({ itemType: i.itemType, slot: i.slot, content: i.content }))
  } catch (e) {
    error.value = e.message
  }
}
async function generate() {
  busy.value = true
  try {
    await http.post(`/cases/${id}/statement`)
    await load()
  } catch (e) {
    error.value = e.message
  } finally {
    busy.value = false
  }
}
async function save() {
  busy.value = true
  error.value = ''
  try {
    await http.put(`/cases/${id}/statement`, { items: items.value.filter((i) => i.content.trim()) })
    saved.value = '저장했습니다.'
    setTimeout(() => (saved.value = ''), 2000)
  } catch (e) {
    error.value = e.message
  } finally {
    busy.value = false
  }
}
async function confirmStatement() {
  if (!confirm('진술서를 확정하면 더 고칠 수 없습니다. 확정할까요?')) return
  await save()
  if (error.value) return
  try {
    const res = await http.post(`/cases/${id}/statement/confirm`)
    await load()
    if (res.debateStarted) router.push(`/cases/${id}`)
  } catch (e) {
    error.value = e.message
  }
}
function add(type) {
  items.value.push({ itemType: type, slot: null, content: '' })
}
function remove(i) {
  items.value.splice(i, 1)
}
onMounted(load)
</script>

<template>
  <div class="narrow">
    <p v-if="error && !data" class="error card">{{ error }}</p>
    <template v-if="data">
      <div class="page-head">
        <p class="eyebrow">S06 · 진술서</p>
        <h1>{{ SIDE[data.side] }} 진술서</h1>
        <p>{{ data.case.caseNo }} · {{ data.case.title }}</p>
      </div>

      <div class="card stack document">
        <div v-if="!items.length && editable" class="empty">
          아직 진술서가 없습니다.
          <div style="margin-top: 12px"><button class="btn primary" :disabled="busy" @click="generate">상담 내용으로 초안 만들기</button></div>
        </div>
        <div v-for="(item, i) in items" :key="i" class="item">
          <div class="between">
            <span :class="['badge', item.itemType === 'FACT' ? 'blue' : item.itemType === 'CLAIM' ? 'red' : 'gray']">{{ TYPES[item.itemType] || item.itemType }} {{ i + 1 }}</span>
            <button v-if="editable" class="btn ghost sm" @click="remove(i)">삭제</button>
          </div>
          <textarea v-if="editable" v-model="item.content" class="textarea" rows="2" maxlength="500" />
          <p v-else class="pre">{{ item.content }}</p>
        </div>
        <div v-if="editable" class="row">
          <button class="btn sm" @click="add('FACT')">+ 사실</button>
          <button class="btn sm" @click="add('CLAIM')">+ 주장</button>
          <button class="btn sm" @click="add('EVIDENCE')">+ 증거</button>
        </div>
      </div>

      <p v-if="error" class="error">{{ error }}</p>
      <div v-if="editable" class="row actions">
        <RouterLink :to="`/cases/${id}/consult`" class="btn">상담 계속하기</RouterLink>
        <span class="spacer" />
        <span class="muted small">{{ saved }}</span>
        <button class="btn" :disabled="busy" @click="save">임시 저장</button>
        <button class="btn seal" :disabled="busy || !items.length" @click="confirmStatement">진술서 확정</button>
      </div>
      <div v-else class="info-box">
        진술서를 확정했습니다.
        <template v-if="data.otherConfirmed">양측 진술서가 모두 확정되어 변론이 시작됩니다.</template>
        <template v-else>상대방이 진술서를 확정하면(또는 기한이 지나 국선변호인이 배정되면) 변론이 시작됩니다.</template>
        <RouterLink :to="`/cases/${id}`" class="side-p"> 법정으로 가기 →</RouterLink>
      </div>
    </template>
  </div>
</template>

<style scoped>
.document { border-top: 6px double var(--brown); }
.item { display: flex; flex-direction: column; gap: 6px; padding-bottom: 12px; border-bottom: 1px dashed var(--line); }
.actions { margin-top: 16px; }
</style>

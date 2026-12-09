<script setup>
import { onMounted, ref } from 'vue'
import { useRouter } from 'vue-router'
import { getMe, updateMe, withdraw } from '@/api/members'
import { useAuthStore } from '@/stores/auth'
import { useUiStore } from '@/stores/ui'
import MemberFields from '@/components/member/MemberFields.vue'
import { validateMember } from '@/utils/memberRules'
import { toDate } from '@/utils/boards'

// 마이페이지 - 회원 정보 조회 · 수정 · 탈퇴 (F107)
const router = useRouter()
const auth = useAuthStore()
const ui = useUiStore()

const member = ref(null)
const form = ref(null)
const errors = ref({})
const saving = ref(false)

function toForm(m) {
  return { name: m.memberName, password: '', passwordConfirm: '', emailId: m.emailId, emailDomain: m.emailDomain, sido: m.sidoCode, gugun: m.gugunCode ?? '' }
}

onMounted(async () => {
  try {
    member.value = await getMe()
    form.value = toForm(member.value)
  } catch (e) {
    ui.notify(e.message, { type: 'danger' })
  }
})

async function submit() {
  errors.value = validateMember(form.value, { isNew: false })
  if (Object.keys(errors.value).length > 0) return
  saving.value = true
  try {
    const result = await updateMe(form.value)
    auth.updateUser(result)
    member.value = result.member
    form.value = { ...form.value, password: '', passwordConfirm: '' }
    ui.notify('회원정보가 수정되었습니다.', { type: 'success' })
  } catch (e) {
    if (e.data?.errors) errors.value = e.data.errors
    else ui.notify(e.message, { type: 'danger' })
  } finally {
    saving.value = false
  }
}

async function remove() {
  if (!confirm('정말 탈퇴할까요? 작성한 글 · 댓글 · 여행계획도 함께 삭제되고 되돌릴 수 없어요.')) return
  try {
    await withdraw()
    auth.clear()
    ui.notify('탈퇴가 완료되었습니다.')
    router.push({ name: 'home' })
  } catch (e) {
    ui.notify(e.message, { type: 'danger' })
  }
}
</script>

<template>
  <main class="container py-4">
    <h2 class="page-title">마이페이지</h2>
    <form v-if="form" class="mx-auto" style="max-width: 600px" novalidate @submit.prevent="submit">
      <p class="text-end small text-secondary">
        가입일 {{ toDate(member.joinDate) }}
        <span v-if="member.role === 'admin'" class="badge text-bg-dark ms-1">관리자</span>
      </p>
      <div class="mb-3">
        <label for="mp-id" class="form-label">아이디</label>
        <input id="mp-id" type="text" class="form-control" :value="member.memberId" readonly />
      </div>
      <MemberFields v-model="form" id-prefix="mp" :errors="errors" @error="ui.notify($event, { type: 'danger' })" />
      <div class="d-flex gap-2 justify-content-end mt-4">
        <button type="submit" class="btn btn-primary" :disabled="saving">정보 수정</button>
        <button v-if="member.role !== 'admin'" type="button" class="btn btn-outline-danger" @click="remove">회원 탈퇴</button>
      </div>
    </form>
    <p v-else class="text-center text-secondary py-5">불러오는 중...</p>
  </main>
</template>

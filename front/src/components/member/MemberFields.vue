<script setup>
import RegionSelect from '@/components/common/RegionSelect.vue'
import { EMAIL_DOMAINS } from '@/utils/memberRules'

// 회원가입 · 마이페이지 공통 입력칸 (이름 · 비밀번호 · 이메일 · 지역). 아이디 칸은 각 화면에서
const form = defineModel({ type: Object, required: true })
defineProps({
  idPrefix: { type: String, required: true },
  errors: { type: Object, default: () => ({}) },
  isNew: { type: Boolean, default: false },
})
defineEmits(['error'])
</script>

<template>
  <div class="mb-3">
    <label :for="`${idPrefix}-name`" class="form-label">이름</label>
    <input :id="`${idPrefix}-name`" v-model="form.name" type="text" class="form-control" :class="{ 'is-invalid': errors.name }"
      maxlength="30" autocomplete="name" />
    <div class="invalid-feedback">{{ errors.name }}</div>
  </div>
  <div class="mb-3">
    <label :for="`${idPrefix}-password`" class="form-label">{{ isNew ? '비밀번호' : '새 비밀번호' }}</label>
    <input :id="`${idPrefix}-password`" v-model="form.password" type="password" class="form-control"
      :class="{ 'is-invalid': errors.password }" autocomplete="new-password" :aria-describedby="`${idPrefix}-password-help`" />
    <div :id="`${idPrefix}-password-help`" class="form-text">
      {{ isNew ? '' : '변경할 때만 입력하세요. ' }}영문과 숫자를 포함해 8~20자
    </div>
    <div class="invalid-feedback">{{ errors.password }}</div>
  </div>
  <div class="mb-3">
    <label :for="`${idPrefix}-password-confirm`" class="form-label">{{ isNew ? '비밀번호 확인' : '새 비밀번호 확인' }}</label>
    <input :id="`${idPrefix}-password-confirm`" v-model="form.passwordConfirm" type="password" class="form-control"
      :class="{ 'is-invalid': errors.passwordConfirm }" autocomplete="new-password" />
    <div class="invalid-feedback">{{ errors.passwordConfirm }}</div>
  </div>
  <div class="mb-3">
    <label :for="`${idPrefix}-email-id`" class="form-label">이메일</label>
    <div class="input-group has-validation">
      <input :id="`${idPrefix}-email-id`" v-model="form.emailId" type="text" class="form-control"
        :class="{ 'is-invalid': errors.emailId }" autocomplete="off" />
      <span class="input-group-text">@</span>
      <select v-model="form.emailDomain" class="form-select" :class="{ 'is-invalid': errors.emailDomain }" aria-label="이메일 도메인">
        <option value="">도메인 선택</option>
        <option v-for="d in EMAIL_DOMAINS" :key="d" :value="d">{{ d }}</option>
      </select>
      <div class="invalid-feedback">{{ [errors.emailId, errors.emailDomain].filter(Boolean).join(' ') }}</div>
    </div>
  </div>
  <div class="mb-3">
    <label :for="`${idPrefix}-sido`" class="form-label">지역</label>
    <RegionSelect v-model:sido="form.sido" v-model:gugun="form.gugun" :id-prefix="idPrefix" :errors="errors"
      @error="$emit('error', $event)" />
  </div>
</template>

<script setup>
import PageLayout from "@/layouts/PageLayout.vue";
import PageHeading from "@/components/ui/PageHeading.vue";
import AppButton from "@/components/ui/AppButton.vue";
import AsyncState from "@/components/ui/AsyncState.vue";

import { computed, onMounted, ref } from "vue";
import { useRoute, useRouter } from "vue-router";
import http from "@/api/http";
import { KINDS } from "@/utils/posts";

const props = defineProps({ kind: String });
const k = computed(() => KINDS[props.kind]);
const route = useRoute();
const router = useRouter();
const id = route.params.id;
const form = ref({ title: "", content: "", pinned: false });
const error = ref("");
const busy = ref(false),
  loading = ref(!!id),
  loadError = ref("");

async function load() {
  if (!id) return;
  loading.value = true;
  loadError.value = "";
  try {
    const p = await http.get(`${k.value.api}/${id}`);
    form.value = { title: p.title, content: p.content, pinned: !!p.pinned };
  } catch (e) {
    loadError.value = e.message;
  } finally {
    loading.value = false;
  }
}
onMounted(load);

async function save() {
  busy.value = true;
  error.value = "";
  try {
    const p = id
      ? await http.put(`${k.value.api}/${id}`, form.value)
      : await http.post(k.value.api, form.value);
    router.replace(`${k.value.path}/${p[k.value.idKey] ?? id}`);
  } catch (e) {
    error.value = e.message;
  } finally {
    busy.value = false;
  }
}
</script>

<template>
  <PageLayout narrow>
    <PageHeading
      :eyebrow="k.title"
      :title="id ? '글 수정' : kind === 'qna' ? '질문하기' : '글쓰기'"
      description="다른 사람을 배려하며 생각을 나눠주세요."
    />
    <AsyncState :loading="loading" :error="loadError" retry @retry="load">
      <form class="card stack" @submit.prevent="save">
        <label class="field"
          ><span>제목</span
          ><input v-model="form.title" class="input" maxlength="100" required
        /></label>
        <label class="field"
          ><span>내용</span
          ><textarea
            v-model="form.content"
            class="textarea"
            rows="12"
            maxlength="5000"
            required
          /><small
            >실명과 연락처 등 개인정보를 작성하지 않도록 유의해주세요.</small
          ></label
        >
        <label v-if="kind === 'notice'" class="row"
          ><input v-model="form.pinned" type="checkbox" /> 상단 고정</label
        >
        <p v-if="error" class="error">{{ error }}</p>
        <div class="row">
          <button type="button" class="btn" @click="router.push(k.path)">
            취소</button
          ><span class="spacer" /><AppButton type="submit" :loading="busy"
            >저장</AppButton
          >
        </div>
      </form></AsyncState
    >
  </PageLayout>
</template>

<script setup>
import PageLayout from "@/layouts/PageLayout.vue";
import AsyncState from "@/components/ui/AsyncState.vue";
import AppButton from "@/components/ui/AppButton.vue";
</script>
<template>
  <PageLayout narrow
    ><AsyncState
      empty
      title="페이지를 찾을 수 없습니다"
      description="주소가 변경되었거나 더 이상 이용할 수 없는 페이지입니다."
      icon="search"
      ><template #action
        ><AppButton to="/">홈으로 돌아가기</AppButton
        ><AppButton to="/my-cases" variant="secondary"
          >내 사건 찾기</AppButton
        ></template
      ></AsyncState
    ></PageLayout
  >
</template>

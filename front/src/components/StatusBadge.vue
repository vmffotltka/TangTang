<script setup>
import { STATUS } from "@/utils/format";
defineProps({ status: String });
</script>

<template>
  <span :class="['badge', STATUS[status]?.tone || 'gray']">{{
    STATUS[status]?.label || status
  }}</span>
</template>

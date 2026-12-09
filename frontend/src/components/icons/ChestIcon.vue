<template>
  <svg
    :width="size"
    :height="size"
    viewBox="0 0 24 24"
    fill="none"
    stroke="currentColor"
    stroke-width="1.8"
    stroke-linecap="round"
    stroke-linejoin="round"
    aria-hidden="true"
  >
    <path d="M3 11V9a5 5 0 0 1 5-5h8a5 5 0 0 1 5 5v2" />
    <rect x="3" y="11" width="18" height="9" rx="1.5" />
    <rect x="10" y="9.5" width="4" height="5" rx="1" />
    <path d="M7 4.5V20M17 4.5V20" />
  </svg>
</template>

<script setup lang="ts">
withDefaults(defineProps<{ size?: number }>(), { size: 24 })
</script>

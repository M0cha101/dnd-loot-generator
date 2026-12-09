<template>
<div>
  <SideBar class="sidebar" />
  <router-view />
</div>
</template>

<script setup lang="ts">
import SideBar from './components/SideBar.vue';
</script>

<style scoped>
.sidebar {
  width: 250px;
  height: 100vh;
  position: fixed;
  top: 0;
  left: 0;
  padding: 1rem;
}

.sidebar :deep(.p-listbox) {
  border: none;
}
</style>

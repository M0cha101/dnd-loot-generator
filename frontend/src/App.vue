<template>
  <div>
    <Toast />
    <ConfirmDialog />
    <div class="layout">
      <SideBar class="sidebar" />
      <main>
        <PageTabs />
        <router-view />
      </main>
    </div>
  </div>
</template>

<script setup lang="ts">
import PageTabs from './components/PageTabs.vue'
import SideBar from './components/SideBar.vue'
import Toast from 'primevue/toast'
import ConfirmDialog from 'primevue/confirmdialog'
</script>

<style scoped>
.layout {
  display: flex;
  min-height: 100vh;
}

.sidebar {
  width: 300px;
  flex-shrink: 0;
  padding: 1rem;
  box-sizing: border-box;
  max-height: 98vh;
}

main {
  flex: 1;
  padding: 1rem;
  margin-top: 2.25rem;
}
</style>

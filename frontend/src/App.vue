<template>
  <div>
    <Toast />
    <ConfirmDialog />
    <AppHeader />
    <main class="page" :class="{ wide: route.meta.wide }">
      <router-view />
    </main>
  </div>
</template>

<script setup lang="ts">
import AppHeader from './components/AppHeader.vue'
import Toast from 'primevue/toast'
import ConfirmDialog from 'primevue/confirmdialog'
import { useRoute } from 'vue-router'

const route = useRoute()
</script>

<style scoped>
.page {
  max-width: 1200px;
  margin: 0 auto;
  padding: 2rem 1.5rem 3rem;
}

.page.wide {
  max-width: none;
}
</style>

<style>
/* Always reserve room for the scrollbar, so the layout doesn't shift
   when a page becomes tall enough to scroll (e.g. after generating loot) */
html {
  scrollbar-gutter: stable;
}

/* Let the header run edge to edge */
body {
  margin: 0;
  font-family: 'Inter', system-ui, -apple-system, 'Segoe UI', Roboto, sans-serif;
  color: var(--app-text);
  -webkit-font-smoothing: antialiased;
}

/* Form controls don't inherit the font by default */
button,
input,
select,
textarea {
  font-family: inherit;
}
</style>

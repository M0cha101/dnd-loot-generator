<template>
  <div>
    <Toast />
    <ConfirmDialog />
    <!-- Until the first page is picked (which waits on "is anyone logged in?"), show only a loading screen,
         so the header never flashes before the login page -->
    <div v-if="!routerReady" class="app-loading" role="status" aria-label="Loading">
      <img :src="logoUrl" alt="" class="app-loading-logo" width="76" height="76" />
      <i class="pi pi-spin pi-spinner app-loading-spinner" aria-hidden="true" />
    </div>
    <!-- The login page is its own full-screen page, without the header -->
    <router-view v-else-if="route.meta.public" />
    <template v-else>
      <AppHeader />
      <main class="page" :class="{ wide: route.meta.wide }">
        <router-view />
      </main>
    </template>
  </div>
</template>

<script setup lang="ts">
import { ref } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import AppHeader from './components/AppHeader.vue'
import Toast from 'primevue/toast'
import ConfirmDialog from 'primevue/confirmdialog'
import logoUrl from '@/assets/logo-chest.png'

const route = useRoute()
const router = useRouter()

// True once the router has finished its first navigation, including the login check in its guard
const routerReady = ref(false)
router.isReady().finally(() => (routerReady.value = true))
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

.app-loading {
  display: flex;
  flex-direction: column;
  align-items: center;
  justify-content: center;
  gap: 1.25rem;
  min-height: 100vh;
  /* Same background as the login page, so going from one to the other is smooth */
  background: var(--app-surface-muted);
  /* Locally the check takes a few milliseconds: wait a moment before showing anything,
     so a fast load is just a blank instant rather than a logo blinking on and off */
  animation: app-loading-in 0.2s ease 0.3s both;
}

.app-loading-logo {
  display: block;
  image-rendering: pixelated; /* keep the pixel art sharp instead of blurring it */
  /* The art fills only the left 32 of its 38 pixels (and leaves 1 blank row at the bottom),
     so nudge it by half the blank space (×2 for the 2× drawing) to look centered */
  transform: translate(6px, 1px);
}

.app-loading-spinner {
  font-size: 1.25rem;
  color: var(--app-text-subtle);
}

@keyframes app-loading-in {
  from {
    opacity: 0;
  }
  to {
    opacity: 1;
  }
}

@media (prefers-reduced-motion: reduce) {
  .app-loading {
    animation-duration: 0s;
  }
}
</style>

<style>
/* Always reserve room for the scrollbar, so the layout doesn't shift
   when a page becomes tall enough to scroll (e.g. after generating loot) */
html {
  scrollbar-gutter: stable;
}

/* ...except on the full-screen loading and login screens, which never scroll:
   there the empty gutter would push their centered content to the left */
html:has(.app-loading, .login-page) {
  scrollbar-gutter: auto;
}

/* Let the header run edge to edge */
body {
  margin: 0;
  font-family:
    'Inter',
    system-ui,
    -apple-system,
    'Segoe UI',
    Roboto,
    sans-serif;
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

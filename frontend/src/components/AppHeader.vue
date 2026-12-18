<template>
  <header class="app-header">
    <div class="app-header-inner">
      <div class="brand">
        <!-- 38×38 pixel art, drawn at native size with crisp pixels (see .brand-logo) -->
        <img :src="logoUrl" alt="" class="brand-logo" width="38" height="38" />
        <span>Loot Generator</span>
      </div>
      <nav aria-label="Main" class="tabs">
        <RouterLink
          v-for="tab in tabs"
          :key="tab.route"
          :to="tab.route"
          class="tab"
          :class="{ active: route.path.startsWith(tab.route) }"
          :aria-current="route.path.startsWith(tab.route) ? 'page' : undefined"
        >
          {{ tab.label }}
        </RouterLink>
      </nav>

      <div class="header-end">
        <!-- Light / dark switch: the knob slides over to the sun or the moon -->
        <button
          type="button"
          role="switch"
          class="theme-switch"
          :class="{ dark: isDark }"
          :aria-checked="isDark"
          aria-label="Dark mode"
          :title="isDark ? 'Switch to light mode' : 'Switch to dark mode'"
          @click="toggle"
        >
          <span class="track" aria-hidden="true">
            <i class="pi pi-sun track-icon sun" />
            <i class="pi pi-moon track-icon moon" />
            <span class="knob">
              <i class="pi" :class="isDark ? 'pi-moon' : 'pi-sun'" />
            </span>
          </span>
        </button>

        <!-- Profile button: opens a small menu with your email and "Log out" -->
        <template v-if="auth.user">
          <button
            type="button"
            class="profile-button"
            aria-haspopup="true"
            aria-controls="profile-menu"
            :aria-label="`Account menu for ${auth.user.email}`"
            title="Account"
            @click="profileMenu.toggle($event)"
          >
            <Avatar icon="pi pi-user" shape="circle" class="profile-avatar" />
          </button>
          <Menu id="profile-menu" ref="profileMenu" :model="profileItems" popup />
        </template>
      </div>
    </div>
  </header>
</template>

<script setup lang="ts">
// *********** Load Libraries ************
import { ref, computed } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import type { MenuItem } from 'primevue/menuitem'
import { useToast } from 'primevue/usetoast'
import { useTheme } from '@/composables/useTheme'
import logoUrl from '@/assets/logo-chest.png' // the treasure chest logo

// *********** Load Stores ***************
import { useAuthStore } from '@/stores/authStore'

// *********** Load Components ***********
import Avatar from 'primevue/avatar'
import Menu from 'primevue/menu'

// *********** Variables *****************
const route = useRoute()
const router = useRouter()
const toast = useToast()
const auth = useAuthStore()
const { isDark, toggle } = useTheme()
const profileMenu = ref()
const tabs = [
  { label: 'Generate', route: '/generate' },
  { label: 'Browse', route: '/browse' },
  { label: 'Create', route: '/create' },
  { label: 'Saved', route: '/saved' },
]

// *********** Computed Variables ********
// One group: the email is its heading (not clickable), with "Log out" under it
const profileItems = computed<MenuItem[]>(() => [
  {
    label: auth.user?.email ?? '',
    items: [{ label: 'Log out', icon: 'pi pi-sign-out', command: logOut }],
  },
])

// *********** Methods *******************
async function logOut() {
  try {
    await auth.logOut()
  } catch (error) {
    // The store forgets the user either way, so carry on to the login page
    toast.add({
      severity: 'warn',
      summary: 'Logged out here',
      detail: "Couldn't reach the server to end the session.",
      life: 4000,
    })
    console.error(error)
  }
  router.push('/login')
}
</script>

<style scoped>
.app-header {
  background: var(--app-surface);
  border-bottom: 1px solid var(--app-border);
}

.app-header-inner {
  max-width: 1200px;
  margin: 0 auto;
  padding: 0 1.5rem;
  display: flex;
  flex-wrap: wrap;
  align-items: center;
  gap: 0.5rem 2.5rem;
}

.brand {
  display: flex;
  align-items: center;
  gap: 0.25rem;
  padding: 0.875rem 0;
  font-size: 1.125rem;
  font-weight: 700;
  color: var(--app-text);
}

.brand-logo {
  display: block;
  image-rendering: pixelated; /* keep the pixel art sharp instead of blurring it */
}

.tabs {
  display: flex;
  gap: 0.25rem;
  align-self: stretch;
}

.tab {
  display: flex;
  align-items: center;
  min-height: 3.25rem;
  padding: 0 0.875rem;
  font-size: 0.9375rem;
  font-weight: 500;
  color: var(--app-text-muted);
  text-decoration: none;
  border-bottom: 2px solid transparent;
}

.tab:hover {
  color: var(--app-text);
}

.tab.active {
  font-weight: 600;
  color: var(--app-accent);
  border-bottom-color: var(--app-accent);
}

.header-end {
  margin-left: auto; /* push to the right end of the nav bar */
  display: flex;
  align-items: center;
  gap: 0.75rem;
  min-width: 0;
}

.profile-button {
  display: flex;
  align-items: center;
  justify-content: center;
  min-width: 2.75rem; /* 44px touch target */
  min-height: 2.75rem;
  padding: 0;
  border: 0;
  border-radius: 50%;
  background: none;
  cursor: pointer;
}

.profile-avatar {
  background: var(--app-surface-sunken);
  color: var(--app-text-muted);
  border: 1px solid var(--app-border);
  transition: border-color 0.15s ease;
}

.profile-button:hover .profile-avatar {
  border-color: var(--app-border-strong);
  color: var(--app-text);
}

.profile-button:focus-visible {
  outline: 2px solid var(--p-primary-color);
  outline-offset: 2px;
}

.theme-switch {
  display: flex;
  align-items: center;
  min-height: 2.75rem; /* 44px touch target */
  padding: 0 0.25rem;
  border: 0;
  background: none;
  cursor: pointer;
}

.track {
  position: relative;
  display: flex;
  align-items: center;
  justify-content: space-between;
  width: 3.75rem;
  height: 2rem;
  padding: 0 0.5rem;
  box-sizing: border-box;
  border: 1px solid var(--app-border);
  border-radius: 999px;
  background: var(--app-surface-sunken);
  transition: background-color 0.2s ease;
}

.track-icon {
  font-size: 0.75rem;
  color: var(--app-text-subtle);
}

/* The sliding circle, showing the current mode's icon */
.knob {
  position: absolute;
  top: 0.1875rem;
  left: 0.1875rem;
  display: flex;
  align-items: center;
  justify-content: center;
  width: 1.5rem;
  height: 1.5rem;
  border-radius: 50%;
  background: var(--app-surface);
  box-shadow: 0 1px 3px rgba(15, 23, 42, 0.2);
  color: #d97706; /* sun: amber */
  font-size: 0.8125rem;
  transition: transform 0.2s ease;
}

.theme-switch.dark .knob {
  transform: translateX(1.75rem);
  background: var(--app-border-strong);
  color: #c7d2fe; /* moon: pale indigo */
}

.theme-switch:hover .track {
  border-color: var(--app-border-strong);
}

.theme-switch:focus-visible {
  outline: none;
}

.theme-switch:focus-visible .track {
  outline: 2px solid var(--p-primary-color);
  outline-offset: 2px;
}

@media (prefers-reduced-motion: reduce) {
  .track,
  .knob {
    transition: none;
  }
}
</style>

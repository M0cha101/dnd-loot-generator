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
        <!-- Tip jar: opens the Ko-fi page in a new tab (hidden until SUPPORT_URL is set in src/config.ts) -->
        <Button
          v-if="SUPPORT_URL"
          as="a"
          :href="SUPPORT_URL"
          target="_blank"
          rel="noopener"
          label="Support me"
          icon="pi pi-heart"
          aria-label="Support me on Ko-fi (opens in a new tab)"
          severity="secondary"
          variant="text"
          class="support-button"
        />

        <!-- Profile button: opens the account menu (feedback, dark mode, log out) -->
        <template v-if="auth.user">
          <button
            type="button"
            class="profile-button"
            :class="{ open: menuOpen }"
            aria-haspopup="true"
            aria-controls="profile-menu"
            :aria-expanded="menuOpen"
            :aria-label="`Account menu for ${auth.user.email}`"
            title="Account"
            @click="profileMenu.toggle($event)"
          >
            <Avatar icon="pi pi-user" shape="circle" class="profile-avatar" />
          </button>
          <Menu
            id="profile-menu"
            ref="profileMenu"
            :model="profileItems"
            popup
            class="profile-menu"
            @show="menuOpen = true"
            @hide="menuOpen = false"
          >
            <template #start>
              <div class="signed-in">
                <span class="signed-in-label">Signed in as</span>
                <span class="signed-in-email" :title="auth.user.email">{{ auth.user.email }}</span>
              </div>
            </template>
            <template #item="{ item, props }">
              <a
                v-bind="props.action"
                :href="item.url"
                :target="item.target"
                @click="item.key === 'theme' && toggleThemeKeepingMenuOpen($event)"
              >
                <span :class="item.icon" class="p-menu-item-icon" aria-hidden="true" />
                <span class="p-menu-item-label">{{ item.label }}</span>
                <!-- The dark mode row shows a small switch on the right -->
                <template v-if="item.key === 'theme'">
                  <span class="mini-switch" :class="{ on: isDark }" aria-hidden="true"
                    ><span class="mini-knob"
                  /></span>
                  <span class="visually-hidden">{{ isDark ? '(on)' : '(off)' }}</span>
                </template>
                <span v-else-if="item.target === '_blank'" class="visually-hidden"
                  >(opens in a new tab)</span
                >
              </a>
            </template>
          </Menu>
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
import { SUPPORT_URL, FEEDBACK_URL, FEEDBACK_EMAIL_FIELD } from '@/config'

// *********** Load Stores ***************
import { useAuthStore } from '@/stores/authStore'

// *********** Load Components ***********
import Avatar from 'primevue/avatar'
import Button from 'primevue/button'
import Menu from 'primevue/menu'

// *********** Variables *****************
const route = useRoute()
const router = useRouter()
const toast = useToast()
const auth = useAuthStore()
const { isDark, toggle } = useTheme()
const profileMenu = ref()
const menuOpen = ref(false) // to keep the avatar highlighted while its menu is open
const tabs = [
  { label: 'Generate', route: '/generate' },
  { label: 'Browse', route: '/browse' },
  { label: 'Create', route: '/create' },
  { label: 'Saved', route: '/saved' },
]

// *********** Computed Variables ********
// The account menu: who you are (the #start slot), then feedback, dark mode and log out
const profileItems = computed<MenuItem[]>(() => [
  ...(feedbackUrl.value
    ? [{ label: 'Send feedback', icon: 'pi pi-comment', url: feedbackUrl.value, target: '_blank' }]
    : []),
  { key: 'theme', label: 'Dark mode', icon: 'pi pi-moon' }, // handled in the #item slot, so the menu stays open
  { separator: true },
  { label: 'Log out', icon: 'pi pi-sign-out', command: logOut },
])

// The feedback form link, with the user's email filled in when the form has a field for it
const feedbackUrl = computed(() => {
  if (!FEEDBACK_URL) return ''
  const url = new URL(FEEDBACK_URL)
  if (FEEDBACK_EMAIL_FIELD && auth.user) {
    url.searchParams.set('usp', 'pp_url') // tells Google Forms to use the pre-filled answers
    url.searchParams.set(FEEDBACK_EMAIL_FIELD, auth.user.email)
  }
  return url.toString()
})

// *********** Methods *******************
// The menu closes after any item is clicked. Stopping the click here, before it reaches the menu,
// keeps it open, so you can flip dark mode back and forth and see the switch move.
function toggleThemeKeepingMenuOpen(event: MouseEvent) {
  event.stopPropagation()
  toggle()
}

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
  transition: box-shadow 0.15s ease;
}

.profile-button:hover .profile-avatar {
  color: var(--app-text);
}

/* A soft blue ring while the menu is open */
.profile-button.open .profile-avatar {
  box-shadow:
    0 0 0 2px var(--app-surface),
    0 0 0 4px color-mix(in srgb, var(--app-accent) 45%, transparent);
}

.profile-button:focus-visible {
  outline: 2px solid var(--p-primary-color);
  outline-offset: 2px;
}

.support-button {
  text-decoration: none;
  color: var(--app-text-muted);
}

/* A warm heart, so it stands out a little without competing with the tabs */
.support-button :deep(.p-button-icon) {
  color: #e11d48;
}

.app-dark .support-button :deep(.p-button-icon) {
  color: #fb7185;
}

/* Just the heart on narrow screens, to save room */
@media (max-width: 640px) {
  .support-button :deep(.p-button-label) {
    display: none;
  }
}

.signed-in {
  display: flex;
  flex-direction: column;
  gap: 0.125rem;
  max-width: 15rem;
  padding: 0.625rem 0.75rem 0.75rem;
  margin-bottom: 0.25rem;
  border-bottom: 1px solid var(--app-border);
}

.signed-in-label {
  font-size: 0.75rem;
  color: var(--app-text-subtle);
}

.signed-in-email {
  overflow: hidden;
  text-overflow: ellipsis;
  white-space: nowrap;
  font-size: 0.875rem;
  font-weight: 600;
  color: var(--app-text);
}

/* The little on/off switch on the dark mode row */
.mini-switch {
  position: relative;
  flex: none;
  width: 2rem;
  height: 1.125rem;
  margin-left: auto;
  border-radius: 999px;
  background: var(--app-border-strong);
  transition: background-color 0.2s ease;
}

.mini-knob {
  position: absolute;
  top: 0.125rem;
  left: 0.125rem;
  width: 0.875rem;
  height: 0.875rem;
  border-radius: 50%;
  background: #ffffff;
  transition: transform 0.2s ease;
}

.mini-switch.on {
  background: var(--p-primary-color);
}

.mini-switch.on .mini-knob {
  transform: translateX(0.875rem);
}

.visually-hidden {
  position: absolute;
  width: 1px;
  height: 1px;
  overflow: hidden;
  clip-path: inset(50%);
  white-space: nowrap;
}

@media (prefers-reduced-motion: reduce) {
  .profile-avatar,
  .mini-switch,
  .mini-knob {
    transition: none;
  }
}
</style>

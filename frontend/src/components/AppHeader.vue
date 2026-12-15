<template>
  <header class="app-header">
    <div class="app-header-inner">
      <div class="brand">
        <ChestIcon :size="26" />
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
    </div>
  </header>
</template>

<script setup lang="ts">
// *********** Load Libraries ************
import { useRoute } from 'vue-router'

// *********** Load Components ***********
import ChestIcon from '@/components/icons/ChestIcon.vue'

// *********** Variables *****************
const route = useRoute()
const tabs = [
  { label: 'Generate', route: '/generate' },
  { label: 'Browse', route: '/browse' },
  { label: 'Create', route: '/create' },
  { label: 'Saved', route: '/saved' },
]
</script>

<style scoped>
.app-header {
  background: #ffffff;
  border-bottom: 1px solid #e2e8f0;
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
  gap: 0.625rem;
  padding: 0.875rem 0;
  font-size: 1.125rem;
  font-weight: 700;
  color: #0f172a;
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
  color: #475569;
  text-decoration: none;
  border-bottom: 2px solid transparent;
}

.tab:hover {
  color: #0f172a;
}

.tab.active {
  font-weight: 600;
  color: var(--p-primary-color);
  border-bottom-color: var(--p-primary-color);
}
</style>

<template>
  <div class="page-tabs" :class="{ 'no-active-tab': !activeTab }">
    <Tabs :value="activeTab">
      <TabList>
        <Tab
          v-for="tab in tabs"
          :key="tab.route"
          :value="tab.route"
          @click="router.push(tab.route)"
        >
          {{ tab.label }}
        </Tab>
      </TabList>
    </Tabs>
  </div>
</template>

<script setup lang="ts">
// *********** Load Libraries ************
import { computed } from 'vue'
import { useRoute, useRouter } from 'vue-router'

// *********** Load Components ***********
import Tabs from 'primevue/tabs'
import TabList from 'primevue/tablist'
import Tab from 'primevue/tab'

// *********** Variables *****************
const route = useRoute()
const router = useRouter()
const tabs = [
  { label: 'Create', route: '/create' },
  { label: 'Browse', route: '/browse' },
  { label: 'Generate', route: '/generate' },
]

// *********** Computed Variables ********
// The current path if it's one of the tabs, otherwise undefined (e.g. on a folder page)
const activeTab = computed(() =>
  tabs.some((tab) => tab.route === route.path) ? route.path : undefined,
)
</script>

<style scoped>
/* Hide the underline when no tab matches the current page */
.no-active-tab :deep(.p-tablist-active-bar) {
  display: none;
}
</style>

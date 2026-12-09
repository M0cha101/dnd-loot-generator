<template>
  <Tabs :value="route.path">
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
</template>

<script setup lang="ts">
// *********** Load Libraries ************
import { useRoute, useRouter } from 'vue-router'

// *********** Load Components ***********
import Tabs from 'primevue/tabs'
import TabList from 'primevue/tablist'
import Tab from 'primevue/tab'

// *********** Initialize Stores *********

// *********** Props *********************

// *********** Variables *****************
const route = useRoute();
const router = useRouter();
const tabs = [
  { label: 'Create', route: '/create' },
  { label: 'Browse', route: '/browse' },
  { label: 'Generate', route: '/generate' }
];

// *********** Computed Variables ********

// *********** Methods *******************

// *********** Lifecycle Hooks ***********
</script>

<style scoped></style>

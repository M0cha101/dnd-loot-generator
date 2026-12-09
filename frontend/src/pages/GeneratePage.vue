<template>
  <div>
    <Button @click="generate" label="Generate" class="generate-button" />
    <div class="item-grid">
      <Card v-for="item in items" :key="item.id" class="item-card">
        <template #title>{{ item.name }}</template>
        <template #subtitle>{{ item.category }}</template>
        </Card>
    </div>
  </div>
</template>

<script setup lang="ts">
// *********** Load Libraries ************
import type { BaseItem } from '@/types/baseItem'
import { ref } from 'vue'

// *********** Load Components ***********
import Button from 'primevue/button'
import Card from 'primevue/card'

// *********** Initialize Stores *********
import { getRandomBaseItems } from '@/services/baseItemService'

// *********** Props *********************

// *********** Variables *****************
const items = ref<BaseItem[]>([])
// *********** Computed Variables ********

// *********** Methods *******************
async function generate() {
  items.value = await getRandomBaseItems()
}

// *********** Lifecycle Hooks ***********
</script>

<style scoped>
.item-grid {
  display: grid;
  grid-template-columns: repeat(auto-fill, minmax(220px, 1fr));
  gap: 1rem;
  margin-top: 1rem;
}

</style>

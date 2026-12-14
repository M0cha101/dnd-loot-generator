<template>
  <Skeleton v-if="loading" width="100%" height="80vh" borderRadius="12px" />

  <div v-else class="folder-page">
    <p v-if="items.length === 0">No items in this folder.</p>

    <div v-else class="item-grid">
      <Card v-for="item in items" :key="item.id" class="item-card">
        <template #title>{{ item.name }}</template>
        <template #subtitle>{{ item.item_type }}</template>
        <template #content>
          {{ item.description }}
        </template>
      </Card>
    </div>
  </div>
</template>

<script setup lang="ts">
// *********** Load Libraries ************
import { ref, onMounted } from 'vue'
import { useRoute, onBeforeRouteUpdate } from 'vue-router'
import type { Item } from '@/types/item'

// *********** Load Services *************
import { getItems } from '@/services/itemService'

// *********** Load Components ***********
import Card from 'primevue/card'
import Skeleton from 'primevue/skeleton'

// *********** Variables *****************
const route = useRoute()
const items = ref<Item[]>([]) // Items for the current folder
const loading = ref(false) // True while items are being fetched

// *********** Methods *******************
async function loadItems(folderId: number) {
  loading.value = true
  items.value = [] // Clear the previous folder's items
  try {
    items.value = await getItems(folderId)
  } catch (error) {
    console.error('Error loading items:', error)
  } finally {
    loading.value = false
  }
}

// *********** Lifecycle Hooks ***********
onMounted(() => {
  loadItems(Number(route.params.id))
})

onBeforeRouteUpdate((to) => loadItems(Number(to.params.id)))
</script>

<style scoped>
.item-grid {
  display: grid;
  grid-template-columns: repeat(auto-fill, minmax(220px, 1fr));
  gap: 1rem;
  margin-top: 1rem;
}

.heading-skeleton {
  margin: 0.67em 0; /* roughly matches an h1's default spacing */
}
</style>

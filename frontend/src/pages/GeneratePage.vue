<template>
  <div>
    <div class="header">
      <div class="header-text">
        <h1>Generate Loot</h1>
        <p>Each item is a piece of gear with its own quirk and history.</p>
      </div>
      <div class="header-actions">
        <Button @click="generate" label="Generate loot" :loading="loading" class="generate-button" />
      </div>
    </div>

    <div class="item-grid">
      <ItemCard v-for="(item, index) in items" :key="index" :item="item">
        <template #actions>
          <Button
            label="Save"
            icon="pi pi-save"
            size="small"
            variant="text"
            @click="savePopover.open($event, item)"
          />
        </template>
      </ItemCard>
    </div>

    <SaveToFoldersPopover ref="savePopover" />
  </div>
</template>

<script setup lang="ts">
// *********** Load Libraries ************
import { ref } from 'vue'
import { useToast } from 'primevue/usetoast'
import type { ItemCardData } from '@/types/item'

// *********** Load Services *************
import { generateLoot } from '@/services/generateService'

// *********** Load Components ***********
import Button from 'primevue/button'
import ItemCard from '@/components/ItemCard.vue'
import SaveToFoldersPopover from '@/components/SaveToFoldersPopover.vue'

// *********** Variables *****************
const toast = useToast()
const items = ref<ItemCardData[]>([]) // Generated items (not saved until you pick a folder)
const loading = ref(false)
const savePopover = ref() // one shared "Save to…" popover for every card

// *********** Methods *******************
async function generate() {
  loading.value = true
  try {
    items.value = await generateLoot()
  } catch (error) {
    toast.add({ severity: 'error', summary: 'Generate failed', detail: 'Could not generate loot.', life: 3000 })
    console.error(error)
  } finally {
    loading.value = false
  }
}
</script>

<style scoped>
.item-grid {
  display: grid;
  grid-template-columns: repeat(auto-fill, minmax(260px, 1fr));
  gap: 1rem;
  margin-top: 1rem;
}

/* Same title styles as the Browse, Create and Saved pages */
.header {
  display: flex;
  flex-wrap: wrap;
  justify-content: space-between;
  align-items: flex-end;
  gap: 1rem;
  margin-bottom: 1.25rem;
}

.header h1 {
  margin: 0 0 0.25rem;
  font-size: 1.75rem;
  font-weight: 700;
}

.header p {
  margin: 0;
  color: #475569;
}
</style>

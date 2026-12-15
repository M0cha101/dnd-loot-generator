<template>
  <div>
    <div class="header">
      <div class="header-text">
        <h1>Generate Loot</h1>
        <p>Click the button below to generate random loot items.</p>
      </div>
      <div class="header-actions">
        <Button @click="generate" label="Generate loot" class="generate-button" />
      </div>
    </div>

    <div class="item-grid">
      <ItemCard v-for="item in items" :key="item.id" :item="toCardData(item)">
        <template #actions>
          <Button
            label="Save"
            icon="pi pi-save"
            size="small"
            variant="text"
            @click="savePopover.open($event, toCardData(item))"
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
import type { BaseItem } from '@/types/baseItem'
import type { ItemCardData } from '@/types/item'

// *********** Load Services *************
import { getRandomBaseItems } from '@/services/baseItemService'

// *********** Load Components ***********
import Button from 'primevue/button'
import ItemCard from '@/components/ItemCard.vue'
import SaveToFoldersPopover from '@/components/SaveToFoldersPopover.vue'

// *********** Variables *****************
const items = ref<BaseItem[]>([])
const savePopover = ref() // one shared "Save to…" popover for every card

// *********** Methods *******************
// Shape a generated base item like a saved one so ItemCard can show it
function toCardData(item: BaseItem): ItemCardData {
  return { name: item.name, description: null, item_type: item.category, source: 'official' }
}

async function generate() {
  items.value = await getRandomBaseItems()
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

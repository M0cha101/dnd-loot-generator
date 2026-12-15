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
            @click="openSavePopover($event, item)"
          />
        </template>
      </ItemCard>
    </div>

    <!-- one shared popover for every card -->
    <Popover ref="savePopover">
      <div class="save-panel">
        <strong>Save "{{ selectedItem?.name }}" to…</strong>
        <Listbox
          v-model="selectedFolders"
          :options="folders"
          optionLabel="name"
          multiple
          checkmark
          emptyMessage="No folders yet. Create one in the sidebar."
          class="save-folder-list"
        />
        <Button
          label="Save"
          size="small"
          :disabled="selectedFolders.length === 0"
          @click="saveToSelectedFolders"
        />
      </div>
    </Popover>
  </div>
</template>

<script setup lang="ts">
// *********** Load Libraries ************
import { ref } from 'vue'
import { useToast } from 'primevue/usetoast'
import type { BaseItem } from '@/types/baseItem'
import type { Folder } from '@/types/folder'
import type { ItemCardData } from '@/types/item'

// *********** Load Services *************
import { getRandomBaseItems } from '@/services/baseItemService'
import { createItem } from '@/services/itemService'
import { getFolders } from '@/services/folderService'

// *********** Load Components ***********
import Button from 'primevue/button'
import Popover from 'primevue/popover'
import Listbox from 'primevue/listbox'
import ItemCard from '@/components/ItemCard.vue'

// *********** Variables *****************
const toast = useToast()
const items = ref<BaseItem[]>([])
const savePopover = ref()
const folders = ref<Folder[]>([])
const selectedFolders = ref<Folder[]>([])
const selectedItem = ref<BaseItem | null>(null)

// *********** Methods *******************
// Shape a generated base item like a saved one so ItemCard can show it
function toCardData(item: BaseItem): ItemCardData {
  return { name: item.name, description: null, item_type: item.category, source: 'official' }
}

async function generate() {
  items.value = await getRandomBaseItems()
}

async function openSavePopover(event: MouseEvent, item: BaseItem) {
  selectedItem.value = item
  selectedFolders.value = []
  savePopover.value.toggle(event) // open first, while the click event is still valid
  folders.value = await getFolders()
}

async function saveToSelectedFolders() {
  const item = selectedItem.value
  if (!item) return

  try {
    for (const folder of selectedFolders.value) {
      await createItem(folder.id, item.name, null, item.category, 'official')
    }
    const names = selectedFolders.value.map((f) => f.name).join(', ')
    toast.add({
      severity: 'success',
      summary: 'Saved',
      detail: `${item.name} → ${names}`,
      life: 2500,
    })
    savePopover.value.hide()
  } catch (error) {
    toast.add({
      severity: 'error',
      summary: 'Save failed',
      detail: 'Could not save the item.',
      life: 3000,
    })
    console.error(error)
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

.header {
  display: flex;
  justify-content: space-between;
  align-items: center;
  margin-bottom: 1rem;
}

.save-panel {
  display: flex;
  flex-direction: column;
  gap: 0.75rem;
  min-width: 220px;
}

.save-folder-list {
  width: 100%;
}
</style>

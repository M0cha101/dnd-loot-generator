<template>
  <Popover ref="popover">
    <div class="save-panel">
      <strong>Save "{{ item?.name }}" to…</strong>
      <Listbox
        v-model="selectedFolders"
        :options="folderStore.folders"
        optionLabel="name"
        dataKey="id"
        multiple
        checkmark
        emptyMessage="No folders yet. Create one on the Saved tab."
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
</template>

<script setup lang="ts">
// *********** Load Libraries ************
import { ref } from 'vue'
import { useToast } from 'primevue/usetoast'
import type { Folder } from '@/types/folder'
import type { ItemCardData } from '@/types/item'
import { errorMessage } from '@/services/api'

// *********** Load Services *************
import { createItem } from '@/services/itemService'

// *********** Load Stores ***************
import { useFolderStore } from '@/stores/foldersStore'

// *********** Load Components ***********
import Popover from 'primevue/popover'
import Listbox from 'primevue/listbox'
import Button from 'primevue/button'

// *********** Emits *********************
const emit = defineEmits<{
  saved: [item: ItemCardData]
}>()

// *********** Variables *****************
const toast = useToast()
const folderStore = useFolderStore()
const popover = ref()
const item = ref<ItemCardData | null>(null) // The item being saved
const selectedFolders = ref<Folder[]>([])

// *********** Methods *******************
// Opens the popover next to the clicked button, for this item
async function open(event: MouseEvent, itemToSave: ItemCardData) {
  item.value = itemToSave
  selectedFolders.value = []
  popover.value.show(event) // open first, while the click event is still valid
  try {
    await folderStore.load() // refresh in case folders changed elsewhere
  } catch (error) {
    console.error('Error loading folders:', error)
  }
}

async function saveToSelectedFolders() {
  const toSave = item.value
  if (!toSave) return

  try {
    for (const folder of selectedFolders.value) {
      const saved = await createItem(folder.id, toSave.name, toSave.description, toSave.item_type, toSave.source)
      folderStore.addItem(saved) // show it in that folder without fetching again
    }
    const names = selectedFolders.value.map((f) => f.name).join(', ')
    toast.add({ severity: 'success', summary: 'Saved', detail: `${toSave.name} → ${names}`, life: 2500 })
    popover.value.hide()
    emit('saved', toSave)
  } catch (error) {
    toast.add({ severity: 'error', summary: 'Save failed', detail: errorMessage(error, 'Could not save the item.'), life: 4000 })
    console.error(error)
  }
}

defineExpose({ open })
</script>

<style scoped>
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

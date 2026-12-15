<template>
  <div class="item-form">
    <div class="field">
      <label for="item-name">Name</label>
      <InputText id="item-name" v-model="form.name" placeholder="Flame Tongue, Cloak of Whispers, Ring of the Drowned King..." fluid />
    </div>

    <div class="field">
      <label for="item-type">Type</label>
      <InputText id="item-type" v-model="form.item_type" placeholder="Weapon, Armor, Wondrous Item, Potion, Scroll..." fluid />
    </div>

    <div class="field">
      <label for="item-description">Description</label>
      <Textarea
        id="item-description"
        v-model="form.description"
        placeholder="What does it do? How does it look, where did it come from, who made it, and what's the catch..."
        rows="6"
        autoResize
        fluid
      />
    </div>

    <div class="form-actions">
      <Button label="Clear" severity="secondary" outlined @click="resetForm" />
      <Button label="Save" icon="pi pi-save" :disabled="!canSave" @click="openSavePopover" />
    </div>

    <Popover ref="savePopover">
      <div class="save-panel">
        <strong>Save "{{ form.name.trim() }}" to…</strong>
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
import { ref, computed } from 'vue'
import { useToast } from 'primevue/usetoast'
import type { Item } from '@/types/item'
import type { Folder } from '@/types/folder'

// *********** Load Services *************
import { createItem } from '@/services/itemService'
import { getFolders } from '@/services/folderService'

// *********** Load Components ***********
import Button from 'primevue/button'
import InputText from 'primevue/inputtext'
import Textarea from 'primevue/textarea'
import Popover from 'primevue/popover'
import Listbox from 'primevue/listbox'

// *********** Types *********************
// The fields of an Item the user fills in (id, folder_id and source are set when saving)
type ItemFormFields = Pick<Item, 'name' | 'description' | 'item_type'>

// *********** Variables *****************
const toast = useToast()
const form = ref<ItemFormFields>(emptyForm())
const savePopover = ref()
const folders = ref<Folder[]>([])
const selectedFolders = ref<Folder[]>([])

// *********** Computed Variables ********
// Every field is required
const canSave = computed(() =>
  [form.value.name, form.value.description, form.value.item_type].every(
    (value) => (value?.trim().length ?? 0) > 0,
  ),
)

// *********** Methods *******************
function emptyForm(): ItemFormFields {
  return { name: '', description: '', item_type: '' }
}

function resetForm() {
  form.value = emptyForm()
}

async function openSavePopover(event: MouseEvent) {
  selectedFolders.value = []
  savePopover.value.toggle(event) // open first, while the click event is still valid
  try {
    folders.value = await getFolders()
  } catch (error) {
    console.error('Error loading folders:', error)
  }
}

async function saveToSelectedFolders() {
  if (!canSave.value) return
  const name = form.value.name.trim()
  const description = form.value.description?.trim() ?? ''
  const itemType = form.value.item_type?.trim() ?? ''

  try {
    for (const folder of selectedFolders.value) {
      await createItem(folder.id, name, description, itemType, 'custom')
    }
    const names = selectedFolders.value.map((f) => f.name).join(', ')
    toast.add({
      severity: 'success',
      summary: 'Saved',
      detail: `${name} → ${names}`,
      life: 2500,
    })
    savePopover.value.hide()
    resetForm()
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
.item-form {
  display: flex;
  flex-direction: column;
  gap: 1rem;
  max-width: 600px;
}

.field {
  display: flex;
  flex-direction: column;
  gap: 0.4rem;
}

.field label {
  font-weight: 600;
}

.form-actions {
  display: flex;
  justify-content: flex-end;
  gap: 0.5rem;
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

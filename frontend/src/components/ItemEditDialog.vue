<template>
  <Dialog
    v-model:visible="visible"
    modal
    header="Edit item"
    :style="{ width: '34rem' }"
    :breakpoints="{ '640px': '94vw' }"
    :draggable="false"
  >
    <form class="edit-form" @submit.prevent="save">
      <div class="field">
        <label for="edit-name">Name</label>
        <InputText id="edit-name" v-model="form.name" :maxlength="MAX_LENGTH.itemName" fluid />
      </div>

      <div class="field">
        <label for="edit-type">Type</label>
        <InputText id="edit-type" v-model="form.item_type" :maxlength="MAX_LENGTH.itemType" fluid />
        <TypeChips v-model="form.item_type" />
      </div>

      <div class="field">
        <label for="edit-description">Description</label>
        <Textarea id="edit-description" v-model="form.description" :maxlength="MAX_LENGTH.description" rows="5" autoResize fluid />
      </div>
    </form>

    <template #footer>
      <Button label="Cancel" severity="secondary" outlined @click="visible = false" />
      <Button label="Save changes" icon="pi pi-check" :loading="saving" :disabled="!canSave" @click="save" />
    </template>
  </Dialog>
</template>

<script setup lang="ts">
// *********** Load Libraries ************
import { ref, computed } from 'vue'
import { useToast } from 'primevue/usetoast'
import { errorMessage } from '@/services/api'
import { MAX_LENGTH } from '@/config'
import type { Item } from '@/types/item'

// *********** Load Stores ***************
import { useFolderStore } from '@/stores/foldersStore'

// *********** Load Components ***********
import Dialog from 'primevue/dialog'
import Button from 'primevue/button'
import InputText from 'primevue/inputtext'
import Textarea from 'primevue/textarea'
import TypeChips from '@/components/TypeChips.vue'

// *********** Types *********************
type EditFields = Pick<Item, 'name' | 'description' | 'item_type'>

// *********** Variables *****************
const toast = useToast()
const folderStore = useFolderStore()
const visible = ref(false)
const saving = ref(false)
const item = ref<Item | null>(null) // The item being edited
const form = ref<EditFields>({ name: '', description: '', item_type: '' })

// *********** Computed Variables ********
const trimmed = computed<EditFields>(() => ({
  name: form.value.name.trim(),
  description: form.value.description?.trim() ?? '',
  item_type: form.value.item_type?.trim() ?? '',
}))

// Every field is required, and there has to be something to save
const canSave = computed(() => {
  const { name, description, item_type } = trimmed.value
  const filled = Boolean(name && description && item_type)
  const changed =
    item.value !== null &&
    (name !== item.value.name || description !== (item.value.description ?? '') || item_type !== (item.value.item_type ?? ''))
  return filled && changed && !saving.value
})

// *********** Methods *******************
// Opens the dialog with a copy of the item, so cancelling leaves it untouched
function open(itemToEdit: Item) {
  item.value = itemToEdit
  form.value = {
    name: itemToEdit.name,
    description: itemToEdit.description ?? '',
    item_type: itemToEdit.item_type ?? '',
  }
  visible.value = true
}

async function save() {
  if (!canSave.value || !item.value) return
  saving.value = true
  try {
    await folderStore.updateItem(item.value, trimmed.value)
    toast.add({ severity: 'success', summary: 'Saved', detail: `${trimmed.value.name} updated`, life: 2500 })
    visible.value = false
  } catch (error) {
    toast.add({ severity: 'error', summary: 'Save failed', detail: errorMessage(error, 'Could not save your changes.'), life: 4000 })
    console.error('Error updating item:', error)
  } finally {
    saving.value = false
  }
}

defineExpose({ open })
</script>

<style scoped>
.edit-form {
  display: flex;
  flex-direction: column;
  gap: 1.25rem;
}

.field {
  display: flex;
  flex-direction: column;
  gap: 0.5rem;
}

.field label {
  font-size: 0.875rem;
  font-weight: 600;
}
</style>

<template>
  <div class="item-form">
    <div class="field">
      <label for="item-name">Name</label>
      <InputText id="item-name" v-model="form.name" placeholder="Cloak of Whispers..." fluid />
    </div>

    <div class="field">
      <label for="item-type">Type</label>
      <InputText id="item-type" v-model="form.item_type" placeholder="Weapon, Potion, Ring..." fluid />
    </div>

    <div class="field">
      <label for="item-description">Description</label>
      <Textarea
        id="item-description"
        v-model="form.description"
        placeholder="What does it do, and what's the catch..."
        rows="6"
        autoResize
        fluid
      />
    </div>

    <div class="form-actions">
      <Button label="Clear" severity="secondary" outlined @click="resetForm" />
      <Button label="Save" icon="pi pi-save" :disabled="!canSave" @click="openSavePopover" />
    </div>

    <SaveToFoldersPopover ref="savePopover" @saved="resetForm" />
  </div>
</template>

<script setup lang="ts">
// *********** Load Libraries ************
import { ref, computed } from 'vue'
import type { Item } from '@/types/item'

// *********** Load Components ***********
import Button from 'primevue/button'
import InputText from 'primevue/inputtext'
import Textarea from 'primevue/textarea'
import SaveToFoldersPopover from '@/components/SaveToFoldersPopover.vue'

// *********** Types *********************
// The fields of an Item the user fills in (id, folder_id and source are set when saving)
type ItemFormFields = Pick<Item, 'name' | 'description' | 'item_type'>

// *********** Variables *****************
const form = ref<ItemFormFields>(emptyForm())
const savePopover = ref()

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

// Saves the trimmed form as a custom item, in whichever folders get picked
function openSavePopover(event: MouseEvent) {
  if (!canSave.value) return
  savePopover.value.open(event, {
    name: form.value.name.trim(),
    description: form.value.description?.trim() ?? '',
    item_type: form.value.item_type?.trim() ?? '',
    source: 'custom',
  })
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
</style>

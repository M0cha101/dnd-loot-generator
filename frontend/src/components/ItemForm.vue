<template>
  <div class="item-form">
    <form class="form-card" @submit.prevent>
      <div class="form-body">
        <div class="field">
          <label for="item-name">Name</label>
          <InputText id="item-name" v-model="form.name" :maxlength="MAX_LENGTH.itemName" placeholder="Cloak of Whispers" fluid />
        </div>

        <div class="field">
          <label for="item-type">Type</label>
          <InputText id="item-type" v-model="form.item_type" :maxlength="MAX_LENGTH.itemType" placeholder="Pick one below or type your own" fluid />
          <TypeChips v-model="form.item_type" />
        </div>

        <div class="field">
          <div class="label-row">
            <label for="item-description">Description</label>
            <span class="char-count">{{ descriptionLength }} / {{ MAX_LENGTH.description }} characters</span>
          </div>
          <Textarea
            id="item-description"
            v-model="form.description"
            :maxlength="MAX_LENGTH.description"
            placeholder="What does it do, and what's the catch?"
            rows="6"
            autoResize
            fluid
          />
          <div class="tip">
            <i class="pi pi-lightbulb" aria-hidden="true" />
            <span>Good loot does one fun thing. Say what it does, and decide the stats when it comes up.</span>
          </div>
        </div>
      </div>

      <div class="form-footer">
        <span class="status">{{ canSave ? 'Ready to save' : 'Fill in all three fields to save' }}</span>
        <div class="form-actions">
          <Button label="Clear" severity="secondary" outlined @click="resetForm" />
          <Button label="Save to folder" icon="pi pi-folder-plus" :disabled="!canSave" @click="openSavePopover" />
        </div>
      </div>
    </form>

    <!-- Live preview, using the same card as everywhere else -->
    <aside class="preview" aria-label="Preview">
      <h2 class="preview-label">Preview</h2>
      <ItemCard
        :item="previewItem"
        still
        class="preview-card"
        :class="{ 'no-name': !hasName, 'no-description': !hasDescription }"
      />
      <p class="preview-note">This is how the item will look in your folders.</p>
    </aside>

    <SaveToFoldersPopover ref="savePopover" @saved="resetForm" />
  </div>
</template>

<script setup lang="ts">
// *********** Load Libraries ************
import { ref, computed } from 'vue'
import type { Item, ItemCardData } from '@/types/item'

// *********** Load Components ***********
import Button from 'primevue/button'
import InputText from 'primevue/inputtext'
import Textarea from 'primevue/textarea'
import { MAX_LENGTH } from '@/config'
import ItemCard from '@/components/ItemCard.vue'
import TypeChips from '@/components/TypeChips.vue'
import SaveToFoldersPopover from '@/components/SaveToFoldersPopover.vue'

// *********** Types *********************
// The fields of an Item the user fills in (id, folder_id and source are set when saving)
type ItemFormFields = Pick<Item, 'name' | 'description' | 'item_type'>

// *********** Variables *****************
const form = ref<ItemFormFields>(emptyForm())
const savePopover = ref()

// *********** Computed Variables ********
const hasName = computed(() => form.value.name.trim().length > 0)
const hasType = computed(() => (form.value.item_type?.trim().length ?? 0) > 0)
const hasDescription = computed(() => (form.value.description?.trim().length ?? 0) > 0)
const descriptionLength = computed(() => form.value.description?.length ?? 0)

// Every field is required
const canSave = computed(() => hasName.value && hasType.value && hasDescription.value)

// What the card shows while typing; empty fields show greyed-out hints
const previewItem = computed<ItemCardData>(() => ({
  name: hasName.value ? form.value.name.trim() : 'Your item’s name',
  item_type: hasType.value ? form.value.item_type!.trim() : 'Type',
  description: hasDescription.value
    ? form.value.description!.trim()
    : 'The description shows here as you write it.',
  source: 'custom',
}))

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
/* Form on the left, preview on the right; the preview drops below on narrow screens */
.item-form {
  display: flex;
  flex-wrap: wrap;
  align-items: flex-start;
  gap: 2rem;
}

.form-card {
  flex: 999 1 520px;
  min-width: 0;
  background: var(--app-surface);
  border: 1px solid var(--app-border);
  border-radius: 16px;
  box-shadow: 0 1px 3px rgba(15, 23, 42, 0.06);
}

.form-body {
  display: flex;
  flex-direction: column;
  gap: 1.5rem;
  padding: 1.75rem;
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

.label-row {
  display: flex;
  justify-content: space-between;
  align-items: baseline;
}

.char-count {
  font-size: 0.75rem;
  color: var(--app-text-subtle);
}

.tip {
  display: flex;
  align-items: flex-start;
  gap: 0.625rem;
  padding: 0.75rem 0.875rem;
  border-radius: 8px;
  background: var(--app-surface-muted);
  font-size: 0.8125rem;
  line-height: 1.5;
  color: var(--app-text-muted);
}

.tip .pi {
  margin-top: 0.1875rem;
  color: var(--app-accent);
}

.form-footer {
  display: flex;
  flex-wrap: wrap;
  align-items: center;
  justify-content: space-between;
  gap: 0.75rem;
  padding: 1rem 1.75rem;
  border-top: 1px solid var(--app-surface-sunken);
  border-radius: 0 0 16px 16px;
  background: var(--app-surface-muted);
}

.status {
  font-size: 0.8125rem;
  color: var(--app-text-muted);
}

.form-actions {
  display: flex;
  gap: 0.625rem;
}

.preview {
  flex: 1 1 320px;
  max-width: 380px;
  display: flex;
  flex-direction: column;
  gap: 0.75rem;
  position: sticky;
  top: 2rem;
}

.preview-label {
  margin: 0;
  font-size: 0.75rem;
  font-weight: 700;
  letter-spacing: 0.08em;
  text-transform: uppercase;
  color: var(--app-text-muted);
}

.preview-card {
  box-shadow: 0 8px 24px rgba(15, 23, 42, 0.08);
}

/* Grey out the hint text while a field is empty */
.preview-card.no-name :deep(.item-name),
.preview-card.no-description :deep(.item-description) {
  color: var(--app-text-faint);
}

.preview-note {
  margin: 0;
  font-size: 0.8125rem;
  line-height: 1.5;
  color: var(--app-text-subtle);
}

/* Stacked on phones: the preview no longer needs to stick */
@media (max-width: 900px) {
  .preview {
    position: static;
    max-width: none;
  }
}
</style>

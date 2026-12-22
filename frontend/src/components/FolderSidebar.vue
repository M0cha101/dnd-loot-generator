<template>
  <aside class="folder-sidebar">
    <div class="folder-sidebar-header">
      <h2>Folders</h2>
      <Button
        @click="addFolder"
        size="small"
        icon="pi pi-plus"
        severity="secondary"
        outlined
        aria-label="New folder"
      />
    </div>
    <Listbox
      :modelValue="selectedFolder"
      :options="folderStore.folders"
      optionLabel="name"
      dataKey="id"
      emptyMessage="No folders yet"
      class="folder-list"
      scrollHeight="100%"
      @change="goToFolder"
    >
      <template #option="{ option }">
        <div class="folder-option">
          <i :class="option.id === selectedFolder?.id ? 'pi pi-folder-open' : 'pi pi-folder'" />
          <InputText
            v-if="option.id === editingFolderId"
            v-model="editName"
            v-focus-select
            :maxlength="MAX_LENGTH.folderName"
            size="small"
            class="rename-input"
            @keydown.enter="saveRename(option)"
            @keydown.esc="cancelRename"
            @blur="saveRename(option)"
            @click.stop
            @keydown.stop
          />
          <span v-else class="folder-name">{{ option.name }}</span>
          <div class="folder-actions">
            <Button
              @click.stop="startRenaming(option)"
              size="small"
              icon="pi pi-pen-to-square"
              variant="text"
              aria-label="Rename folder"
            />
            <Button
              @click.stop="confirmDeleteFolder(option)"
              size="small"
              icon="pi pi-trash"
              variant="text"
              aria-label="Delete folder"
            />
          </div>
        </div>
      </template>
    </Listbox>
  </aside>
</template>

<script setup lang="ts">
// *********** Load Libraries ************
import { ref, computed } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import type { Folder } from '@/types/folder'
import { useToast } from 'primevue/usetoast'
import { errorMessage } from '@/services/api'
import { MAX_LENGTH } from '@/config'

// *********** Load Stores ***************
import { useFolderStore } from '@/stores/foldersStore'
import { useDeleteFolder } from '@/composables/useDeleteFolder'

// *********** Load Components ***********
import Listbox from 'primevue/listbox'
import Button from 'primevue/button'
import InputText from 'primevue/inputtext'

// *********** Variables *****************
const route = useRoute()
const router = useRouter()
const folderStore = useFolderStore()
const toast = useToast()
const confirmDeleteFolder = useDeleteFolder()
const editingFolderId = ref<number | null>(null) // The ID of the folder currently being renamed, or null if none
const editName = ref('') // The new name being typed for the folder being renamed

const vFocusSelect = {
  mounted: (el: HTMLInputElement) => {
    el.focus()
    el.select()
  },
}

// *********** Computed Variables ********
// The folder matching the current URL, or null when none is open
const selectedFolder = computed(
  () => folderStore.folders.find((f) => f.id === Number(route.params.id)) ?? null,
)

// *********** Methods *******************
// Creates an "Untitled" folder, opens it, and starts renaming it
async function addFolder() {
  try {
    const newFolder = await folderStore.add()
    router.push(`/saved/${newFolder.id}`)
    startRenaming(newFolder)
  } catch (error) {
    toast.add({ severity: 'error', summary: 'New folder failed', detail: errorMessage(error, 'Could not create the folder.'), life: 4000 })
    console.error('Error adding folder:', error)
  }
}

function goToFolder(event: { value: Folder | null }) {
  if (event.value) {
    router.push(`/saved/${event.value.id}`)
  }
}

async function saveRename(folder: Folder) {
  if (editingFolderId.value === null) return
  const newName = editName.value.trim()
  cancelRename()
  try {
    await folderStore.rename(folder, newName)
  } catch (error) {
    toast.add({ severity: 'error', summary: 'Rename failed', detail: errorMessage(error, 'Could not rename the folder.'), life: 4000 })
    console.error('Error renaming folder:', error)
  }
}

function cancelRename() {
  editingFolderId.value = null
  editName.value = ''
}

function startRenaming(folder: Folder) {
  editingFolderId.value = folder.id
  editName.value = folder.name
}
</script>

<style scoped>
/* A white rounded panel with an outline */
.folder-sidebar {
  display: flex;
  flex-direction: column;
  gap: 0.75rem;
  box-sizing: border-box;
  padding: 1rem;
  background: var(--app-surface);
  border: 1px solid var(--app-border);
  border-radius: 16px;
  box-shadow: 0 1px 3px rgba(15, 23, 42, 0.06);
}

.folder-sidebar-header {
  display: flex;
  align-items: center;
  justify-content: space-between;
  padding: 0 0.25rem 0.75rem;
  border-bottom: 1px solid var(--app-surface-sunken);
}

.folder-sidebar-header h2 {
  margin: 0;
  font-size: 0.8125rem;
  font-weight: 600;
  letter-spacing: 0.06em;
  text-transform: uppercase;
  color: var(--app-text-muted);
}

/* Fills the rest of the panel; scrolls when there are more folders than fit */
.folder-list {
  width: 100%;
  flex: 1;
  min-height: 0;
}

.folder-sidebar :deep(.p-listbox) {
  border: none;
  box-shadow: none;
  background: transparent;
}

.folder-sidebar :deep(.p-listbox-list) {
  padding: 0;
  gap: 0.25rem;
}

.folder-sidebar :deep(.p-listbox-option) {
  min-height: 2.75rem;
  padding: 0.25rem 0.25rem 0.25rem 0.75rem;
  border: 1px solid transparent;
  border-radius: 8px;
  font-size: 0.9375rem;
}

/* The open folder: tinted blue, like the picked mode on the Generate page.
   Set through PrimeVue's own color variables, since its selected-option rule
   is more specific than anything we could write here. */
.folder-sidebar :deep(.p-listbox) {
  --p-listbox-option-selected-background: color-mix(in srgb, var(--app-accent) 12%, var(--app-surface));
  --p-listbox-option-selected-focus-background: color-mix(in srgb, var(--app-accent) 18%, var(--app-surface));
  --p-listbox-option-selected-color: var(--app-accent);
  --p-listbox-option-selected-focus-color: var(--app-accent);
}

.folder-sidebar :deep(.p-listbox-option-selected) {
  border-color: color-mix(in srgb, var(--app-accent) 35%, transparent);
  font-weight: 600;
}

.folder-option {
  display: flex;
  align-items: center;
  gap: 0.625rem;
  width: 100%;
  min-width: 0;
}

.rename-input {
  flex: 1;
  min-width: 0; /* fill the row instead of pushing the sidebar wider */
}

.folder-name {
  overflow: hidden;
  text-overflow: ellipsis;
  white-space: nowrap;
}

.folder-actions {
  margin-left: auto;
  display: flex;
  align-items: center;
  opacity: 0;
  transition: opacity 0.2s ease;
}

.folder-sidebar :deep(.p-listbox-option:hover) .folder-actions,
.folder-actions:focus-within {
  opacity: 1;
}
</style>

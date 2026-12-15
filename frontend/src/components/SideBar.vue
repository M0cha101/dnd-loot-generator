<template>
  <div class="sidebar">
    <div class="sidebar-title">
      <ChestIcon :size="32" />
      <h2>Loot Generator</h2>
    </div>
    <Divider />
    <div class="folder-div">
      <h3>Folders</h3>
      <Button
        @click="addFolder"
        class="button"
        size="small"
        icon="pi pi-plus"
        aria-label="New folder"
      />
    </div>
    <Listbox
      :modelValue="selectedFolder"
      :options="folders"
      optionLabel="name"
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
            size="small"
            @keydown.enter="saveRename(option)"
            @keydown.esc="cancelRename"
            @blur="saveRename(option)"
            @click.stop
            @keydown.stop
          />
          <span v-else>{{ option.name }}</span>
          <div class="folder-actions">
            <Button
              @click.stop="startRenaming(option)"
              size="small"
              icon="pi pi-pen-to-square"
              variant="text"
              aria-label="Edit folder"
            />
            <Button
              @click.stop="removeFolder(option)"
              size="small"
              icon="pi pi-trash"
              variant="text"
              aria-label="Delete folder"
            />
          </div>
        </div>
      </template>
    </Listbox>
  </div>
</template>

<script setup lang="ts">
// *********** Load Libraries ************
import { ref, computed, onMounted } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import type { Folder } from '@/types/folder'
import { useConfirm } from 'primevue/useconfirm'

// *********** Load Services *************
import { createFolder, deleteFolder, getFolders, updateFolder } from '@/services/folderService'

// *********** Load Components ***********
import Listbox from 'primevue/listbox'
import Divider from 'primevue/divider'
import Button from 'primevue/button'
import InputText from 'primevue/inputtext'
import ChestIcon from '@/components/icons/ChestIcon.vue'

// *********** Variables *****************
const route = useRoute()
const router = useRouter()
const folders = ref<Folder[]>([]) // Folders loaded from the backend
const editingFolderId = ref<number | null>(null) // The ID of the folder currently being renamed, or null if none
const editName = ref('') // The new name being typed for the folder being renamed
const confirm = useConfirm()

const vFocusSelect = {
  mounted: (el: HTMLInputElement) => {
    el.focus()
    el.select()
  },
}

// *********** Computed Variables ********
// The folder matching the current URL, or null when not on a folder page
const selectedFolder = computed(() => {
  if (!route.path.startsWith('/folders/')) return null
  return folders.value.find((f) => f.id === Number(route.params.id)) ?? null
})

// *********** Methods *******************
async function loadFolders() {
  try {
    folders.value = await getFolders()
  } catch (error) {
    console.error('Error loading folders:', error)
  }
}

// Folder names must be unique, so pick "Untitled", "Untitled 2", "Untitled 3", ...
function nextUntitledName() {
  const names = new Set(folders.value.map((f) => f.name))
  if (!names.has('Untitled')) return 'Untitled'
  let n = 2
  while (names.has(`Untitled ${n}`)) n++
  return `Untitled ${n}`
}

// Creates an "Untitled" folder and immediately opens it for renaming
async function addFolder() {
  try {
    const newFolder = await createFolder(nextUntitledName())
    folders.value.push(newFolder)
    startRenaming(newFolder)
  } catch (error) {
    console.error('Error adding folder:', error)
  }
}

function goToFolder(event: { value: Folder | null }) {
  if (event.value) {
    router.push(`/folders/${event.value.id}`)
  }
}

async function saveRename(folder: Folder) {
  if (editingFolderId.value === null) return
  const newName = editName.value.trim()
  const oldName = folder.name
  cancelRename()

  if (!newName || newName === oldName) return

  folder.name = newName // update the UI immediately
  try {
    await updateFolder(folder.id, newName) // then save in the background
  } catch (error) {
    folder.name = oldName // put it back if the save failed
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

function removeFolder(folder: Folder) {
  confirm.require({
    header: 'Delete folder',
    message: `Delete "${folder.name}" and all its items? This can't be undone.`,
    icon: 'pi pi-exclamation-triangle',
    rejectProps: { label: 'Cancel', severity: 'secondary', outlined: true },
    acceptProps: { label: 'Delete', severity: 'danger' },
    accept: async () => {
      try {
        await deleteFolder(folder.id)
        folders.value = folders.value.filter((f) => f.id !== folder.id)
        if (selectedFolder.value?.id === folder.id) {
          router.push('/browse')
        }
      } catch (error) {
        console.error('Error deleting folder:', error)
      }
    },
  })
}

// *********** Lifecycle Hooks ***********
onMounted(loadFolders)
</script>

<style scoped>
.folder-div {
  display: flex;
  justify-content: space-between;
  align-items: center;
  margin-bottom: 1rem;
}

.sidebar-title {
  display: flex;
  align-items: center;
  gap: 0.5rem;
}

.button {
  border: 1px solid #ccc;
  background-color: #f9f9f9;
  color: #333;
}

.folder-list {
  flex: 1;
  min-height: 0;
}

.sidebar :deep(.p-listbox) {
  border: none;
  box-shadow: none;
  background: transparent;
}

.sidebar {
  display: flex;
  flex-direction: column;
  height: 100vh;
  box-sizing: border-box;
  background-color: #f5f5f5;
  border-radius: 8px;
}

.folder-option {
  display: flex;
  align-items: center;
  gap: 0.75rem;
  width: 100%;
}

.folder-option .pi {
  font-size: 1rem;
}

.sidebar :deep(.p-listbox-option) {
  padding: 0.75rem;
  font-size: 1rem;
  border: 1px solid #e0e0e0;
  border-radius: 8px;
  margin-bottom: 0.5rem;
}

.sidebar :deep(.p-listbox-list) {
  padding: 0;
}

.folder-actions {
  margin-left: auto;
  display: flex;
  align-items: center;
  opacity: 0;
  transition: opacity 0.3s ease;
}

.sidebar :deep(.p-listbox-option:hover) .folder-actions,
.folder-actions:focus-within {
  opacity: 1;
}
</style>

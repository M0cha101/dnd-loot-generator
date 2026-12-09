<template>
  <div class="sidebar">
    <h1>Loot Generator</h1>
    <Divider />
    <div class="folder-div">
      <h3>Folders</h3>
      <Button
        @click="isAdding = true"
        class="button"
        size="small"
        icon="pi pi-plus"
        aria-label="New folder"
      />
    </div>
    <div v-if="isAdding" class="new-folder">
      <InputText v-model="newFolderName" placeholder="Folder name" autofocus />
      <div class="new-folder-actions">
        <Button
          @click="addFolder"
          class="button"
          size="small"
          icon="pi pi-check"
          aria-label="Add folder"
        />
        <Button
          @click="cancelAdding"
          class="button"
          size="small"
          icon="pi pi-times"
          aria-label="Cancel"
        />
      </div>
    </div>
    <Listbox
      :options="folders"
      optionLabel="name"
      emptyMessage="No folders yet"
      class="folder-list"
    />
  </div>
</template>

<script setup lang="ts">
// *********** Load Libraries ************
import { ref, onMounted } from 'vue'
import type { Folder } from '@/types/folder' // Import the Folder interface from the types folder
import { createFolder, getFolders, deleteFolder, updateFolder } from '@/services/folderService' // Import the createFolder and getFolders functions from the folderService

// *********** Load Components ***********
import Listbox from 'primevue/listbox'
import Divider from 'primevue/divider'
import Button from 'primevue/button'
import InputText from 'primevue/inputtext'

// *********** Initialize Stores *********

// *********** Props *********************

// *********** Variables *****************
const folders = ref<Folder[]>([]) // Need to fetch folders from the backend and populate this list
const isAdding = ref(false) // Track if a new folder is being added
const newFolderName = ref('') // Store the name of the new folder being added

// *********** Computed Variables ********

// *********** Methods *******************
async function loadFolders() {
  try {
    folders.value = await getFolders()
  } catch (error) {
    console.error('Error loading folders:', error)
  }
}

async function addFolder() {
  if (newFolderName.value.trim() === '') {
    return
  }
  try {
    const name = newFolderName.value.trim()
    if (!name) return
    const newFolder: Folder = await createFolder(name)
    folders.value.push(newFolder)
    newFolderName.value = ''
    isAdding.value = false
  } catch (error) {
    console.error('Error adding folder:', error)
  }
}

function cancelAdding() {
  newFolderName.value = ''
  isAdding.value = false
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

.button {
  border: 1px solid #ccc;
  background-color: #f9f9f9;
  color: #333;
}

.folder-list {
  width: 100%;
}

.sidebar :deep(.p-listbox) {
  border: none;
  box-shadow: none;
  background: transparent;
}

.sidebar {
  background-color: #f5f5f5;
  border-radius: 8px;
}

.new-folder-actions {
  display: flex;
  gap: 0.5rem;
  margin-top: 0.5rem;
}
</style>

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
        @click="isAdding = true"
        class="button"
        size="small"
        icon="pi pi-plus"
        aria-label="New folder"
      />
    </div>
    <div v-if="isAdding" class="new-folder">
      <InputText
        v-model="newFolderName"
        placeholder="Folder name"
        fluid
        autofocus
        @keyup.enter="addFolder"
        @keyup.esc="cancelAdding"
      />
      <div class="new-folder-actions">
        <Button
          @click="cancelAdding"
          class="button"
          size="small"
          icon="pi pi-times"
          aria-label="Cancel"
        />
        <Button
          @click="addFolder"
          class="button"
          size="small"
          icon="pi pi-check"
          aria-label="Add folder"
        />
      </div>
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
          <span>{{ option.name }}</span>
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

// *********** Load Services *************
import { createFolder, getFolders } from '@/services/folderService'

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
const isAdding = ref(false) // Whether the "new folder" input is showing
const newFolderName = ref('') // Text typed into the "new folder" input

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

async function addFolder() {
  const name = newFolderName.value.trim()
  if (!name) return
  try {
    const newFolder = await createFolder(name)
    folders.value.push(newFolder)
    cancelAdding()
  } catch (error) {
    console.error('Error adding folder:', error)
  }
}

function cancelAdding() {
  newFolderName.value = ''
  isAdding.value = false
}

function goToFolder(event: { value: Folder | null }) {
  if (event.value) {
    router.push(`/folders/${event.value.id}`)
  }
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

.new-folder-actions {
  display: flex;
  gap: 0.5rem;
  margin-top: 0.5rem;
  margin-bottom: 1rem;
}

.new-folder-actions :deep(.p-button) {
  flex: 1;
}

.folder-option {
  display: flex;
  align-items: center;
  gap: 0.75rem;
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
</style>

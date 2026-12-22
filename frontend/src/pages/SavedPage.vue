<template>
  <div class="saved-page">
    <FolderSidebar class="saved-sidebar" />

    <section class="saved-content">
      <!-- No folders at all yet -->
      <EmptyState v-if="folderStore.loaded && folderStore.folders.length === 0" title="No folders yet">
        <template #icon><FolderArt /></template>
        Folders keep the items you want to hold on to. Make one, then save items into it from Browse, Generate or
        Create.
        <template #actions>
          <Button label="New folder" icon="pi pi-plus" @click="createFolder" />
        </template>
      </EmptyState>

      <!-- A folder is open -->
      <template v-else-if="folder">
        <div class="folder-header">
          <div class="folder-heading">
            <InputText
              v-if="isRenaming"
              v-model="editName"
              v-focus-select
              :maxlength="MAX_LENGTH.folderName"
              class="rename-input"
              aria-label="Folder name"
              @keydown.enter="saveRename"
              @keydown.esc="isRenaming = false"
              @blur="saveRename"
            />
            <h1 v-else>{{ folder.name }}</h1>
            <p>{{ itemSummary }}</p>
          </div>
          <div class="folder-header-actions">
            <Button
              label="Rename"
              icon="pi pi-pen-to-square"
              severity="secondary"
              outlined
              @click="startRenaming"
            />
            <Button
              label="Delete"
              icon="pi pi-trash"
              severity="danger"
              outlined
              @click="confirmDeleteFolder(folder)"
            />
          </div>
        </div>

        <Skeleton v-if="loading" width="100%" height="12rem" borderRadius="12px" />
        <EmptyState v-else-if="loadFailed" title="Couldn't load this folder">
          <template #icon><FolderArt /></template>
          Check that the server is running, then try again.
          <template #actions>
            <Button label="Try again" icon="pi pi-refresh" @click="loadItems(folder.id)" />
          </template>
        </EmptyState>
        <EmptyState v-else-if="items.length === 0" :title="`Nothing in ${folder.name} yet`">
          <template #icon><FolderArt /></template>
          Find an item you like, press <strong>Save</strong> on its card and tick this folder. It will show up here.
          <template #actions>
            <!-- Same pages, names and order as the nav bar -->
            <Button as="router-link" to="/generate" label="Generate" severity="secondary" outlined />
            <Button as="router-link" to="/browse" label="Browse" severity="secondary" outlined />
            <Button as="router-link" to="/create" label="Create" severity="secondary" outlined />
          </template>
        </EmptyState>
        <div v-else class="item-grid">
          <!-- Edit and Delete appear when you hover over (or tab into) a card -->
          <ItemCard v-for="item in items" :key="item.id" :item="item" reveal-actions>
            <template #actions>
              <Button
                icon="pi pi-pen-to-square"
                size="small"
                variant="text"
                severity="secondary"
                :aria-label="`Edit ${item.name}`"
                v-tooltip.bottom="'Edit'"
                @click="editDialog.open(item)"
              />
              <Button
                icon="pi pi-trash"
                size="small"
                variant="text"
                severity="danger"
                :aria-label="`Delete ${item.name}`"
                v-tooltip.bottom="'Delete'"
                @click="confirmDeleteItem(item)"
              />
            </template>
          </ItemCard>
        </div>
      </template>

      <!-- The URL points at a folder that doesn't exist -->
      <EmptyState v-else-if="folderStore.loaded && route.params.id" title="Folder not found">
        <template #icon><FolderArt /></template>
        It may have been deleted. Pick another folder on the left.
      </EmptyState>
    </section>

    <ItemEditDialog ref="editDialog" />
  </div>
</template>

<script setup lang="ts">
// *********** Load Libraries ************
import { ref, computed, watch } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import { useConfirm } from 'primevue/useconfirm'
import { useToast } from 'primevue/usetoast'
import { errorMessage } from '@/services/api'
import { MAX_LENGTH } from '@/config'
import type { Item } from '@/types/item'

// *********** Load Stores ***************
import { useFolderStore } from '@/stores/foldersStore'
import { useDeleteFolder } from '@/composables/useDeleteFolder'

// *********** Load Components ***********
import Button from 'primevue/button'
import InputText from 'primevue/inputtext'
import Skeleton from 'primevue/skeleton'
import FolderSidebar from '@/components/FolderSidebar.vue'
import ItemCard from '@/components/ItemCard.vue'
import EmptyState from '@/components/EmptyState.vue'
import FolderArt from '@/components/icons/FolderArt.vue'
import ItemEditDialog from '@/components/ItemEditDialog.vue'

// *********** Variables *****************
const route = useRoute()
const router = useRouter()
const folderStore = useFolderStore()
const confirmDeleteFolder = useDeleteFolder()
const confirm = useConfirm()
const toast = useToast()
const editDialog = ref() // one shared Edit dialog for every card
const loadFailed = ref(false) // True when the open folder's items couldn't be fetched
const isRenaming = ref(false) // Whether the folder title is being edited
const editName = ref('') // The new name being typed

const vFocusSelect = {
  mounted: (el: HTMLInputElement) => {
    el.focus()
    el.select()
  },
}

// *********** Computed Variables ********
const folderId = computed(() => (route.params.id ? Number(route.params.id) : null))
const folder = computed(() => folderStore.folders.find((f) => f.id === folderId.value) ?? null)
// The open folder's items, from the store's cache (fetched the first time the folder is opened)
const cachedItems = computed(() => (folderId.value === null ? undefined : folderStore.itemsByFolder[folderId.value]))
const items = computed(() => cachedItems.value ?? [])
const loading = computed(() => folder.value !== null && cachedItems.value === undefined && !loadFailed.value)
const itemSummary = computed(() => {
  if (loading.value) return 'Loading…'
  if (loadFailed.value) return 'Not loaded'
  const n = items.value.length
  return `${n} saved item${n === 1 ? '' : 's'}`
})

// *********** Methods *******************
// Fetches the folder's items only if they aren't cached yet
async function loadItems(id: number) {
  loadFailed.value = false
  try {
    await folderStore.loadItems(id)
  } catch (error) {
    loadFailed.value = true
    console.error('Error loading items:', error)
  }
}

// Asks first, then deletes the item from this folder
function confirmDeleteItem(item: Item) {
  confirm.require({
    header: 'Delete item',
    message: `Delete "${item.name}" from this folder? This can't be undone.`,
    icon: 'pi pi-exclamation-triangle',
    rejectProps: { label: 'Cancel', severity: 'secondary', outlined: true },
    acceptProps: { label: 'Delete', severity: 'danger' },
    accept: async () => {
      try {
        await folderStore.removeItem(item)
        toast.add({ severity: 'success', summary: 'Deleted', detail: `${item.name} removed`, life: 2500 })
      } catch (error) {
        toast.add({ severity: 'error', summary: 'Delete failed', detail: 'Could not delete the item.', life: 3000 })
        console.error('Error deleting item:', error)
      }
    },
  })
}

// Makes an "Untitled" folder and opens it (used when there are no folders yet)
async function createFolder() {
  try {
    const newFolder = await folderStore.add()
    router.push(`/saved/${newFolder.id}`)
  } catch (error) {
    toast.add({ severity: 'error', summary: 'New folder failed', detail: errorMessage(error, 'Could not create the folder.'), life: 4000 })
    console.error('Error adding folder:', error)
  }
}

function startRenaming() {
  if (!folder.value) return
  editName.value = folder.value.name
  isRenaming.value = true
}

async function saveRename() {
  if (!isRenaming.value || !folder.value) return
  isRenaming.value = false
  try {
    await folderStore.rename(folder.value, editName.value.trim())
  } catch (error) {
    toast.add({ severity: 'error', summary: 'Rename failed', detail: errorMessage(error, 'Could not rename the folder.'), life: 4000 })
    console.error('Error renaming folder:', error)
  }
}

// *********** Lifecycle Hooks ***********
// Load the folder list once, then open the first folder if none is picked
watch(
  () => route.params.id,
  async () => {
    isRenaming.value = false
    if (!folderStore.loaded) {
      try {
        await folderStore.load()
      } catch (error) {
        console.error('Error loading folders:', error)
        return
      }
    }
    if (folderId.value === null) {
      const first = folderStore.folders[0]
      if (first) router.replace(`/saved/${first.id}`)
      return
    }
    if (folder.value) loadItems(folderId.value)
  },
  { immediate: true },
)
</script>

<style scoped>
.saved-page {
  display: flex;
  flex-wrap: wrap;
  align-items: flex-start;
  gap: 2rem;
}

/* Fixed width, so it doesn't change size when folders are added or renamed */
/* Fixed size: 300px wide, and as tall as the window below the header
   (header ≈ 3.5rem + 2rem page padding above + 2rem breathing room below).
   Sticky, so it stays put while a long folder scrolls. */
.saved-sidebar {
  flex: 0 0 300px;
  width: 300px;
  min-width: 0;
  height: calc(100vh - 7.5rem);
  position: sticky;
  top: 2rem;
}

.saved-content {
  flex: 999 1 560px;
  min-width: 0;
  display: flex;
  flex-direction: column;
  gap: 1.25rem;
}

.folder-header {
  display: flex;
  flex-wrap: wrap;
  align-items: flex-end;
  justify-content: space-between;
  gap: 1rem;
}

.folder-heading {
  display: flex;
  flex-direction: column;
  gap: 0.25rem;
  min-width: 0;
}

.folder-heading h1 {
  margin: 0;
  font-size: 1.75rem;
  font-weight: 700;
  line-height: 1.2;
  overflow-wrap: anywhere;
}

.rename-input {
  font-size: 1.5rem;
  font-weight: 700;
}

.folder-heading p {
  margin: 0;
  color: var(--app-text-muted);
}

.folder-header-actions {
  display: flex;
  gap: 0.5rem;
}

.item-grid {
  display: grid;
  grid-template-columns: repeat(auto-fill, minmax(260px, 1fr));
  gap: 1rem;
}
</style>

import { ref } from 'vue'
import { defineStore } from 'pinia'
import type { Folder } from '@/types/folder'
import type { Item } from '@/types/item'
import { createFolder, deleteFolder, getFolders, updateFolder } from '@/services/folderService'
import { deleteItem, getItems, updateItem as saveItemEdits } from '@/services/itemService'

// One shared list of folders, so the sidebar, the Saved page header and the
// "save to folder" popover all stay in sync when a folder is added, renamed or deleted.
// Also caches each folder's items: a folder's items are only fetched the first time
// it's opened, then reused until the tab is reloaded.
export const useFolderStore = defineStore('folders', () => {
  const folders = ref<Folder[]>([])
  const loaded = ref(false)
  const itemsByFolder = ref<Record<number, Item[]>>({}) // only folders that have been opened
  const pendingItems = new Map<number, Promise<Item[]>>() // so two callers share one request

  async function load() {
    folders.value = await getFolders()
    loaded.value = true
  }

  // Folder names must be unique, so pick "Untitled", "Untitled 2", "Untitled 3", ...
  function nextUntitledName() {
    const names = new Set(folders.value.map((f) => f.name))
    if (!names.has('Untitled')) return 'Untitled'
    let n = 2
    while (names.has(`Untitled ${n}`)) n++
    return `Untitled ${n}`
  }

  async function add(name = nextUntitledName()) {
    const folder = await createFolder(name)
    folders.value.push(folder)
    itemsByFolder.value[folder.id] = [] // a new folder is empty, so no need to fetch it
    return folder
  }

  // Updates the UI immediately, then puts the old name back if the save fails
  async function rename(folder: Folder, newName: string) {
    const oldName = folder.name
    if (!newName || newName === oldName) return
    folder.name = newName
    try {
      await updateFolder(folder.id, newName)
    } catch (error) {
      folder.name = oldName
      throw error
    }
  }

  async function remove(folder: Folder) {
    await deleteFolder(folder.id)
    folders.value = folders.value.filter((f) => f.id !== folder.id)
    delete itemsByFolder.value[folder.id]
  }

  // Fetches a folder's items the first time it's opened; after that, uses the cache
  async function loadItems(folderId: number): Promise<Item[]> {
    const cached = itemsByFolder.value[folderId]
    if (cached) return cached

    let request = pendingItems.get(folderId)
    if (!request) {
      request = getItems(folderId).finally(() => pendingItems.delete(folderId))
      pendingItems.set(folderId, request)
    }
    const items = await request
    itemsByFolder.value[folderId] = items
    return items
  }

  // Call after saving an item, so a folder that's already cached shows it too.
  // Folders that haven't been opened yet will fetch it with everything else when opened.
  function addItem(item: Item) {
    itemsByFolder.value[item.folder_id]?.push(item)
  }

  // Saves edits to an item, then swaps the new version into its folder's cache
  async function updateItem(item: Item, fields: Pick<Item, 'name' | 'description' | 'item_type'>) {
    const updated = await saveItemEdits(item.id, fields.name, fields.description, fields.item_type)
    const list = itemsByFolder.value[item.folder_id]
    const index = list?.findIndex((i) => i.id === item.id) ?? -1
    if (list && index !== -1) list[index] = updated
    return updated
  }

  // Deletes an item, then takes it out of its folder's cache
  async function removeItem(item: Item) {
    await deleteItem(item.id)
    const list = itemsByFolder.value[item.folder_id]
    if (list) itemsByFolder.value[item.folder_id] = list.filter((i) => i.id !== item.id)
  }

  // Forgets everything, so the next person to log in doesn't see these folders
  function reset() {
    folders.value = []
    loaded.value = false
    itemsByFolder.value = {}
    pendingItems.clear()
  }

  return {
    folders,
    loaded,
    itemsByFolder,
    load,
    add,
    rename,
    remove,
    loadItems,
    addItem,
    updateItem,
    removeItem,
    reset,
  }
})

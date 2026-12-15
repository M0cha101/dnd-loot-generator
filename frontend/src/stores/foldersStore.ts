import { ref } from 'vue'
import { defineStore } from 'pinia'
import type { Folder } from '@/types/folder'
import { createFolder, deleteFolder, getFolders, updateFolder } from '@/services/folderService'

// One shared list of folders, so the sidebar, the Saved page header and the
// "save to folder" popover all stay in sync when a folder is added, renamed or deleted.
export const useFolderStore = defineStore('folders', () => {
  const folders = ref<Folder[]>([])
  const loaded = ref(false)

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
  }

  return { folders, loaded, load, add, rename, remove }
})

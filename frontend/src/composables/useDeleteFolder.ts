import { useConfirm } from 'primevue/useconfirm'
import { useToast } from 'primevue/usetoast'
import { useRoute, useRouter } from 'vue-router'
import type { Folder } from '@/types/folder'
import { useFolderStore } from '@/stores/foldersStore'

// Asks before deleting a folder, and leaves the folder's page if you were on it.
// Used by both the folder sidebar and the Saved page header.
export function useDeleteFolder() {
  const confirm = useConfirm()
  const toast = useToast()
  const route = useRoute()
  const router = useRouter()
  const folderStore = useFolderStore()

  return function confirmDeleteFolder(folder: Folder) {
    confirm.require({
      header: 'Delete folder',
      message: `Delete "${folder.name}" and all its items? This can't be undone.`,
      icon: 'pi pi-exclamation-triangle',
      rejectProps: { label: 'Cancel', severity: 'secondary', outlined: true },
      acceptProps: { label: 'Delete', severity: 'danger' },
      accept: async () => {
        try {
          await folderStore.remove(folder)
          if (Number(route.params.id) === folder.id) {
            router.push('/saved')
          }
        } catch (error) {
          toast.add({ severity: 'error', summary: 'Delete failed', detail: 'Could not delete the folder.', life: 3000 })
          console.error('Error deleting folder:', error)
        }
      },
    })
  }
}

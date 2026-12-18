import type { Folder } from '@/types/folder'
import { apiFetch } from '@/services/api'

// Index function to get all of the logged-in user's folders
export function getFolders(): Promise<Folder[]> {
  return apiFetch('/folders')
}

// Create function to create a new folder
export function createFolder(name: string): Promise<Folder> {
  return apiFetch('/folders', { method: 'POST', body: { folder: { name } } })
}

// Update function to update an existing folder
export function updateFolder(id: number, name: string): Promise<Folder> {
  return apiFetch(`/folders/${id}`, { method: 'PUT', body: { folder: { name } } })
}

// Delete function to delete a folder
export function deleteFolder(id: number): Promise<void> {
  return apiFetch(`/folders/${id}`, { method: 'DELETE' })
}

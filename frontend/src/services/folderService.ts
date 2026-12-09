import type { Folder } from '@/types/folder'

const API_URL = 'http://localhost:3000/api'

// Index function to get all folders
export async function getFolders(): Promise<Folder[]> {
  const response = await fetch(`${API_URL}/folders`)
  if (!response.ok) {
    throw new Error(`Request failed: ${response.status}`)
  }
  return response.json()
}

// Create function to create a new folder
export async function createFolder(name: string): Promise<Folder> {
  const response = await fetch(`${API_URL}/folders`, {
    method: 'POST',
    headers: {
      'Content-Type': 'application/json',
    },
    body: JSON.stringify({ folder: { name } }),
  })

  if (!response.ok) {
    throw new Error(`Request failed: ${response.status}`)
  }
  return response.json()
}

// Update function to update an existing folder
export async function updateFolder(id: number, name: string): Promise<Folder> {
  const response = await fetch(`${API_URL}/folders/${id}`, {
    method: 'PUT',
    headers: {
      'Content-Type': 'application/json',
    },
    body: JSON.stringify({ folder: { name } }),
  })
  if (!response.ok) {
    throw new Error(`Request failed: ${response.status}`)
  }
  return response.json()
}

// Delete function to delete a folder
export async function deleteFolder(id: number): Promise<void> {
  const response = await fetch(`${API_URL}/folders/${id}`, {
    method: 'DELETE',
  })
  if (!response.ok) {
    throw new Error(`Request failed: ${response.status}`)
  }
}

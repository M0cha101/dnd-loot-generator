import type { Item, ItemSource } from '@/types/item'
import { API_URL } from '@/services/api'

// Index function to get all items in a folder
export async function getItems(folderId: number): Promise<Item[]> {
  const response = await fetch(`${API_URL}/folders/${folderId}/items`)
  if (!response.ok) {
    throw new Error(`Request failed: ${response.status}`)
  }
  return response.json()
}

// Create function to create a new item in a folder
export async function createItem(
  folderId: number,
  name: string,
  description: string | null,
  itemType: string | null,
  source: ItemSource,
): Promise<Item> {
  const response = await fetch(`${API_URL}/folders/${folderId}/items`, {
    method: 'POST',
    headers: {
      'Content-Type': 'application/json',
    },
    body: JSON.stringify({
      item: { name, description, item_type: itemType, source },
    }),
  })

  if (!response.ok) {
    throw new Error(`Request failed: ${response.status}`)
  }
  return response.json()
}

// Update function to update an existing item
export async function updateItem(
  itemId: number,
  name: string,
  description: string | null,
  itemType: string | null,
): Promise<Item> {
  const response = await fetch(`${API_URL}/items/${itemId}`, {
    method: 'PATCH',
    headers: {
      'Content-Type': 'application/json',
    },
    body: JSON.stringify({
      item: { name, description, item_type: itemType },
    }),
  })

  if (!response.ok) {
    throw new Error(`Request failed: ${response.status}`)
  }
  return response.json()
}

// Delete function to delete an item
export async function deleteItem(itemId: number): Promise<void> {
  const response = await fetch(`${API_URL}/items/${itemId}`, {
    method: 'DELETE',
  })
  if (!response.ok) {
    throw new Error(`Request failed: ${response.status}`)
  }
}

import type { Item, ItemSource } from '@/types/item'
import { apiFetch } from '@/services/api'

// Index function to get all items in a folder
export function getItems(folderId: number): Promise<Item[]> {
  return apiFetch(`/folders/${folderId}/items`)
}

// Create function to create a new item in a folder
export function createItem(
  folderId: number,
  name: string,
  description: string | null,
  itemType: string | null,
  source: ItemSource,
): Promise<Item> {
  return apiFetch(`/folders/${folderId}/items`, {
    method: 'POST',
    body: { item: { name, description, item_type: itemType, source } },
  })
}

// Update function to update an existing item
export function updateItem(
  itemId: number,
  name: string,
  description: string | null,
  itemType: string | null,
): Promise<Item> {
  return apiFetch(`/items/${itemId}`, {
    method: 'PATCH',
    body: { item: { name, description, item_type: itemType } },
  })
}

// Delete function to delete an item
export function deleteItem(itemId: number): Promise<void> {
  return apiFetch(`/items/${itemId}`, { method: 'DELETE' })
}

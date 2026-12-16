import type { ItemCardData } from '@/types/item'
import { API_URL } from '@/services/api'

// Asks the backend to generate a batch of new (unsaved) items
export async function generateLoot(): Promise<ItemCardData[]> {
  const response = await fetch(`${API_URL}/generate`, { method: 'POST' })
  if (!response.ok) {
    throw new Error(`Request failed: ${response.status}`)
  }
  const data: { items: ItemCardData[] } = await response.json()
  return data.items
}

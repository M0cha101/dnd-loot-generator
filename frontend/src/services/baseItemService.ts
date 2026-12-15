import type { BaseItem } from '@/types/baseItem'
import { API_URL } from '@/services/api'

export async function getRandomBaseItems(): Promise<BaseItem[]> {
  const response = await fetch(`${API_URL}/base_items/random`)
  return response.json()
}

// Index function to get every base item in the library
export async function getBaseItems(): Promise<BaseItem[]> {
  const response = await fetch(`${API_URL}/base_items`)
  if (!response.ok) {
    throw new Error(`Request failed: ${response.status}`)
  }
  return response.json()
}

import type { BaseItem } from '@/types/baseItem'
import { API_URL } from '@/services/api'

export async function getRandomBaseItems(): Promise<BaseItem[]> {
  const response = await fetch(`${API_URL}/base_items/random`)
  return response.json()
}

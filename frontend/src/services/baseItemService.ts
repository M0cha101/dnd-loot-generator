import type { BaseItem } from '@/types/baseItem'

const API_URL = 'http://localhost:3000/api'

export async function getRandomBaseItems(): Promise<BaseItem[]> {
  const response = await fetch(`${API_URL}/base_items/random`)
  return response.json()
}

import type { BaseItem } from '@/types/baseItem'
import { apiFetch } from '@/services/api'

// Index function to get every base item in the library
export function getBaseItems(): Promise<BaseItem[]> {
  return apiFetch('/base_items')
}

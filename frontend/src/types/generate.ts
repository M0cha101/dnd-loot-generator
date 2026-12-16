import type { ItemCardData } from '@/types/item'

export type GenerateMode = 'classic' | 'ai'

// What POST /api/generate returns
export interface GenerateResponse {
  mode: GenerateMode // the mode that actually made the items (AI falls back to Classic if it fails)
  items: ItemCardData[]
  notice: string | null // why it fell back, when it did
}

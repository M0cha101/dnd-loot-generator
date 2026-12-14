export type ItemSource = 'official' | 'classic' | 'ai' | 'custom'

export interface Item {
  id: number
  folder_id: number
  name: string
  description: string | null
  item_type: string | null
  source: ItemSource
}

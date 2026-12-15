export type ItemSource = 'official' | 'classic' | 'ai' | 'custom'

export interface Item {
  id: number
  folder_id: number
  name: string
  description: string | null
  item_type: string | null
  source: ItemSource
}

// The fields ItemCard displays, so unsaved items (like generated loot) can use it too
export type ItemCardData = Pick<Item, 'name' | 'description' | 'item_type' | 'source'>

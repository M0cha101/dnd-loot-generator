import { ref } from 'vue'
import { defineStore } from 'pinia'
import type { BaseItem } from '@/types/baseItem'
import { getBaseItems } from '@/services/baseItemService'

// The item library for the Browse page. Fetched once, then reused every time
// you come back to Browse. The library never changes while the app is open.
export const useLibraryStore = defineStore('library', () => {
  const items = ref<BaseItem[]>([])
  const status = ref<'idle' | 'loading' | 'loaded' | 'error'>('idle')
  let pending: Promise<void> | null = null // so two callers share one request

  // Fetches the library unless it's already here. `force` fetches it again (e.g. "Try again").
  function load(force = false): Promise<void> {
    if (status.value === 'loaded' && !force) return Promise.resolve()
    if (pending) return pending

    status.value = 'loading'
    pending = getBaseItems()
      .then((result) => {
        items.value = result
        status.value = 'loaded'
      })
      .catch((error) => {
        status.value = 'error'
        throw error
      })
      .finally(() => {
        pending = null
      })
    return pending
  }

  return { items, status, load }
})

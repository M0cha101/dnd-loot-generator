import { ref, watch } from 'vue'
import { defineStore } from 'pinia'
import type { ItemCardData } from '@/types/item'
import type { GenerateMode } from '@/types/generate'
import { generateLoot } from '@/services/generateService'
import { AI_ENABLED } from '@/config'

const MODE_STORAGE_KEY = 'generateMode'

// The last roll on the Generate page, kept here so it's still there after visiting
// another page. It lasts until the browser tab is reloaded.
export const useGenerateStore = defineStore('generate', () => {
  const items = ref<ItemCardData[]>([]) // Generated items (not saved until you pick a folder)
  const notice = ref<string | null>(null) // Why the last AI request fell back to Classic
  const loading = ref(false)

  // Remember the last mode picked between visits; Classic by default, and always while AI is switched off
  const savedMode = localStorage.getItem(MODE_STORAGE_KEY)
  const mode = ref<GenerateMode>(AI_ENABLED && savedMode === 'ai' ? 'ai' : 'classic')
  watch(mode, (value) => localStorage.setItem(MODE_STORAGE_KEY, value))

  // Rolls a new set of items. Keeps running if you leave the page, so the
  // results are waiting when you come back. Throws if the request fails.
  async function generate() {
    loading.value = true
    try {
      const result = await generateLoot(mode.value)
      items.value = result.items
      notice.value = result.notice
    } finally {
      loading.value = false
    }
  }

  function dismissNotice() {
    notice.value = null
  }

  // Clears the last roll (on log out). Keeps the mode, since that's this browser's preference.
  function reset() {
    items.value = []
    notice.value = null
  }

  return { items, notice, loading, mode, generate, dismissNotice, reset }
})

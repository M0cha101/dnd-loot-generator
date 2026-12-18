import type { GenerateMode, GenerateResponse } from '@/types/generate'
import { apiFetch } from '@/services/api'

// Asks the backend to generate a batch of new (unsaved) items
export function generateLoot(mode: GenerateMode): Promise<GenerateResponse> {
  return apiFetch('/generate', { method: 'POST', body: { mode } })
}

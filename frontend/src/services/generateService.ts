import type { GenerateMode, GenerateResponse } from '@/types/generate'
import { API_URL } from '@/services/api'

// Asks the backend to generate a batch of new (unsaved) items
export async function generateLoot(mode: GenerateMode): Promise<GenerateResponse> {
  const response = await fetch(`${API_URL}/generate`, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({ mode }),
  })
  if (!response.ok) {
    throw new Error(`Request failed: ${response.status}`)
  }
  return response.json()
}

// Where the backend lives. Vite fills this in at build time from .env.development
// (http://localhost:3000/api) or .env.production (/api, the same site that served the page).
export const API_URL = import.meta.env.VITE_API_URL

// A failed request, with the HTTP status and whatever JSON the backend sent back
// (e.g. { email: ["has already been taken"] } or { error: "Invalid email or password" })
export class ApiError extends Error {
  constructor(
    public status: number,
    public data: unknown,
  ) {
    super(`Request failed: ${status}`)
  }
}

// What to tell the person when a request fails: the backend's own explanation when it sent one
// (a reached limit, "slow down", "no loot to roll yet"...), otherwise the fallback.
// The backend sends either { error: "..." } or validation errors like { base: ["..."] }.
export function errorMessage(error: unknown, fallback: string): string {
  if (!(error instanceof ApiError)) return fallback
  const data = (error.data ?? {}) as { error?: unknown; base?: unknown }
  if (typeof data.error === 'string') return data.error
  if (Array.isArray(data.base) && typeof data.base[0] === 'string') return data.base[0]
  if (error.status === 429) return "You're going a bit fast. Wait a minute and try again."
  return fallback
}

// Called when a request comes back 401 (the login ran out or was ended elsewhere).
// The auth store sets this, so this file doesn't need to know about stores or the router.
let onUnauthorized: (() => void) | null = null
export function setUnauthorizedHandler(handler: () => void) {
  onUnauthorized = handler
}

type ApiOptions = {
  method?: string
  body?: unknown // sent as JSON
  skipUnauthorizedHandler?: boolean // for login calls, where a 401 just means "wrong password"
}

// Every request to the backend goes through here. It sends the login cookie,
// sends and reads JSON, and throws an ApiError if the request fails.
export async function apiFetch<T = void>(path: string, options: ApiOptions = {}): Promise<T> {
  const response = await fetch(`${API_URL}${path}`, {
    method: options.method ?? 'GET',
    credentials: 'include', // the backend is on another port, so the cookie has to be asked for
    headers: {
      // The backend refuses changes without this, so other sites can't forge them (see ApplicationController)
      'X-Requested-With': 'XMLHttpRequest',
      ...(options.body === undefined ? {} : { 'Content-Type': 'application/json' }),
    },
    body: options.body === undefined ? undefined : JSON.stringify(options.body),
  })

  const text = await response.text()
  const data = text ? JSON.parse(text) : undefined

  if (!response.ok) {
    if (response.status === 401 && !options.skipUnauthorizedHandler) onUnauthorized?.()
    throw new ApiError(response.status, data)
  }
  return data as T
}

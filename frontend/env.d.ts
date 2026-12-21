/// <reference types="vite/client" />

interface ImportMetaEnv {
  readonly VITE_AI_ENABLED?: string // "true" shows the Live AI option (see src/config.ts)
  readonly VITE_API_URL: string // where the backend lives: set in .env.development and .env.production
}

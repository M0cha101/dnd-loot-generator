// App-wide switches, read from the Vite env files (.env, .env.development, ...)

// Live AI (Gemini) loot is switched off: the Generate page hides the Classic / Live AI switch
// and always asks for Classic. Set VITE_AI_ENABLED=true to bring it back
// (the backend needs AI_ENABLED=true too, see backend/config/application.rb).
export const AI_ENABLED = import.meta.env.VITE_AI_ENABLED === 'true'

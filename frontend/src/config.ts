// App-wide switches, read from the Vite env files (.env, .env.development, ...)

// Live AI (Gemini) loot is switched off: the Generate page hides the Classic / Live AI switch
// and always asks for Classic. Set VITE_AI_ENABLED=true to bring it back
// (the backend needs AI_ENABLED=true too, see backend/config/application.rb).
export const AI_ENABLED = import.meta.env.VITE_AI_ENABLED === 'true'

// The longest text the backend accepts (see the models in backend/app/models), so the forms stop there too
export const MAX_LENGTH = {
  email: 254,
  folderName: 50,
  itemName: 100,
  itemType: 50,
  description: 2000,
} as const

// Your Ko-fi page, for the "Support me" button in the header, e.g. 'https://ko-fi.com/yourname'.
// While this is empty the button is hidden.
export const SUPPORT_URL = 'https://ko-fi.com/mocha98104'

// The Google Form for the feedback button in the header, e.g. 'https://docs.google.com/forms/d/e/.../viewform'.
// While this is empty the button is hidden.
export const FEEDBACK_URL = 'https://docs.google.com/forms/d/e/1FAIpQLSfu_Okzyt31KCSLs6wzAWZQsGB-pBacg_3l2gmSlHVmbZpNHQ/viewform'

// Optional: the form's "Your email" question, so it comes pre-filled with the logged-in user's email.
// Find it in a pre-filled link (form editor ⋮ → Get pre-filled link): the part like 'entry.123456789'.
export const FEEDBACK_EMAIL_FIELD = ''

// *********** Load Libraries ************
import { ref } from 'vue'

// *********** Variables *****************
// index.html sets the class before the app loads (saved choice, else the system setting),
// so the page never flashes the wrong theme. Here we just read it.
const STORAGE_KEY = 'theme'
const DARK_CLASS = 'app-dark'
const isDark = ref(document.documentElement.classList.contains(DARK_CLASS))

// Light / dark mode, shared by the whole app and remembered between visits
export function useTheme() {
  function setDark(value: boolean) {
    isDark.value = value
    document.documentElement.classList.toggle(DARK_CLASS, value)
    localStorage.setItem(STORAGE_KEY, value ? 'dark' : 'light')
  }

  function toggle() {
    setDark(!isDark.value)
  }

  return { isDark, setDark, toggle }
}

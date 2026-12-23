import { ref, computed } from 'vue'
import { defineStore } from 'pinia'
import type { User } from '@/types/user'
import * as authService from '@/services/authService'
import { ApiError } from '@/services/api'
import { useFolderStore } from '@/stores/foldersStore'
import { useGenerateStore } from '@/stores/generateStore'

// Who is logged in. The login itself lives in a cookie the backend sets;
// this store just remembers whose it is, so pages and the router can check.
export const useAuthStore = defineStore('auth', () => {
  const user = ref<User | null>(null)
  const checked = ref(false) // true once we've asked the backend whether the cookie is still good
  const isLoggedIn = computed(() => user.value !== null)

  // Asks the backend who the login cookie belongs to (once per page load; the router calls this).
  // If the backend can't be reached, carries on as logged out, so the login page still shows.
  async function fetchCurrentUser() {
    try {
      user.value = await authService.getCurrentUser()
    } catch (error) {
      user.value = null
      if (!(error instanceof ApiError)) console.error(error)
    } finally {
      checked.value = true
    }
  }

  // Logging in keeps the last roll: it can only be a guest's roll from the login page (logging
  // out clears it), and they log in to save it. Folders are cleared in case someone else was
  // logged in on this tab.
  async function logIn(email: string, password: string) {
    useFolderStore().reset()
    user.value = await authService.logIn(email, password)
  }

  async function signUp(email: string, password: string) {
    useFolderStore().reset()
    user.value = await authService.signUp(email, password)
  }

  async function logOut() {
    try {
      await authService.logOut()
    } finally {
      forget()
    }
  }

  // Drops the user and their cached folders and loot, e.g. after logging out or when the login runs out
  function forget() {
    user.value = null
    clearUserData()
  }

  function clearUserData() {
    useFolderStore().reset()
    useGenerateStore().reset()
  }

  return { user, checked, isLoggedIn, fetchCurrentUser, logIn, signUp, logOut, forget }
})

import { createRouter, createWebHistory } from 'vue-router'
import { useAuthStore } from '@/stores/authStore'
import { setUnauthorizedHandler } from '@/services/api'
import LoginPage from '@/pages/LoginPage.vue'
import CreatePage from '@/pages/CreatePage.vue'
import BrowsePage from '@/pages/BrowsePage.vue'
import GeneratePage from '@/pages/GeneratePage.vue'
import SavedPage from '@/pages/SavedPage.vue'

declare module 'vue-router' {
  interface RouteMeta {
    public?: boolean // can be seen without logging in
    wide?: boolean // full width, no max-width on the page
  }
}

const router = createRouter({
  history: createWebHistory(import.meta.env.BASE_URL),
  routes: [
    { path: '/', redirect: '/generate' },
    { path: '/login', component: LoginPage, meta: { public: true } },
    { path: '/create', component: CreatePage },
    { path: '/browse', component: BrowsePage },
    { path: '/generate', component: GeneratePage },
    { path: '/saved/:id?', component: SavedPage, meta: { wide: true } }, // full width, so the folder sidebar sits at the left edge
    { path: '/folders/:id', redirect: (to) => `/saved/${to.params.id}` }, // old folder links
  ],
})

// The whole app needs a login. Logged-out visitors go to /login, which sends them back
// to the page they wanted afterwards (?redirect=...). Logged-in people skip /login.
router.beforeEach(async (to) => {
  const auth = useAuthStore()
  if (!auth.checked) await auth.fetchCurrentUser()

  if (!to.meta.public && !auth.isLoggedIn) {
    return { path: '/login', query: to.fullPath === '/' ? {} : { redirect: to.fullPath } }
  }
  if (to.path === '/login' && auth.isLoggedIn) {
    return '/generate'
  }
})

// If the login runs out (or is ended in another tab), any request gets a 401: go to /login
setUnauthorizedHandler(() => {
  useAuthStore().forget()
  const current = router.currentRoute.value
  if (!current.meta.public) router.push({ path: '/login', query: { redirect: current.fullPath } })
})

export default router

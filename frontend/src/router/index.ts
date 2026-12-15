import { createRouter, createWebHistory } from 'vue-router'
import CreatePage from '@/pages/CreatePage.vue'
import BrowsePage from '@/pages/BrowsePage.vue'
import GeneratePage from '@/pages/GeneratePage.vue'
import SavedPage from '@/pages/SavedPage.vue'

const router = createRouter({
  history: createWebHistory(import.meta.env.BASE_URL),
  routes: [
    { path: '/', redirect: '/generate' },
    { path: '/create', component: CreatePage },
    { path: '/browse', component: BrowsePage },
    { path: '/generate', component: GeneratePage },
    { path: '/saved/:id?', component: SavedPage, meta: { wide: true } }, // full width, so the folder sidebar sits at the left edge
    { path: '/folders/:id', redirect: (to) => `/saved/${to.params.id}` }, // old folder links
  ],
})

export default router

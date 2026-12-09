import { createRouter, createWebHistory } from 'vue-router'
import CreatePage from '@/pages/CreatePage.vue'
import BrowsePage from '@/pages/BrowsePage.vue'
import GeneratePage from '@/pages/GeneratePage.vue'

const router = createRouter({
  history: createWebHistory(import.meta.env.BASE_URL),
  routes: [
    { path: '/', redirect: '/browse' },
    { path: '/create', component: CreatePage },
    { path: '/browse', component: BrowsePage },
    { path: '/generate', component: GeneratePage },
  ],
})

export default router

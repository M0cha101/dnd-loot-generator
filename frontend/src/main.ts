import { createApp } from 'vue'
import { createPinia } from 'pinia'
import PrimeVue from 'primevue/config';
import Aura from '@primeuix/themes/aura'
import { definePreset } from '@primeuix/themes'
import 'primeicons/primeicons.css'

import App from './App.vue'
import router from './router'

const LootTheme = definePreset(Aura, {
  semantic: {
    primary: {
      50: '{zinc.50}', 100: '{zinc.100}', 200: '{zinc.200}',
      300: '{zinc.300}', 400: '{zinc.400}', 500: '{zinc.500}',
      600: '{zinc.600}', 700: '{zinc.700}', 800: '{zinc.800}',
      900: '{zinc.900}', 950: '{zinc.950}',
    },
  },
})

const app = createApp(App)

app.use(createPinia())
app.use(router)
app.use(PrimeVue, {
  theme: {
    preset: LootTheme
  },
  license: import.meta.env.VITE_PRIMEVUE_LICENSE_KEY
})

app.mount('#app')

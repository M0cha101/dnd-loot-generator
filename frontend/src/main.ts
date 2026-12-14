import { createApp } from 'vue'
import { createPinia } from 'pinia'
import PrimeVue from 'primevue/config'
import ToastService from 'primevue/toastservice'
import Aura from '@primeuix/themes/aura'
import { definePreset } from '@primeuix/themes'
import 'primeicons/primeicons.css'
import ConfirmationService from 'primevue/confirmationservice'

import App from './App.vue'
import router from './router'

const LootTheme = definePreset(Aura, {
  semantic: {
    primary: {
      50: '{blue.50}',
      100: '{blue.100}',
      200: '{blue.200}',
      300: '{blue.300}',
      400: '{blue.400}',
      500: '{blue.500}',
      600: '{blue.600}',
      700: '{blue.700}',
      800: '{blue.800}',
      900: '{blue.900}',
      950: '{blue.950}',
    },
    colorScheme: {
      light: {
        primary: {
          color: '{blue.700}', // buttons: deeper blue
          hoverColor: '{blue.800}', // a bit darker on hover
          activeColor: '{blue.900}', // darker still when clicked
        },
        highlight: {
          background: '{blue.50}', // selected folder: very light blue
          focusBackground: '{blue.100}',
          color: '{blue.800}', // dark blue text on it
          focusColor: '{blue.900}',
        },
      },
    },
  },
})

const app = createApp(App)

app.use(createPinia())
app.use(router)
app.use(PrimeVue, {
  theme: {
    preset: LootTheme,
  },
  license: import.meta.env.VITE_PRIMEVUE_LICENSE_KEY,
})
app.use(ToastService)
app.use(ConfirmationService)
app.mount('#app')

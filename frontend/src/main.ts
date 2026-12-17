import { createApp } from 'vue'
import { createPinia } from 'pinia'
import PrimeVue from 'primevue/config'
import ToastService from 'primevue/toastservice'
import Aura from '@primeuix/themes/aura'
import { definePreset } from '@primeuix/themes'
import 'primeicons/primeicons.css'
import './theme.css'
import ConfirmationService from 'primevue/confirmationservice'
import Tooltip from 'primevue/tooltip'

import App from './App.vue'
import router from './router'

const LootTheme = definePreset(Aura, {
  components: {
    button: {
      // Text and outlined buttons (e.g. "Save" on item cards) use a lighter blue in dark mode,
      // so they stay readable on dark backgrounds
      text: { primary: { color: 'light-dark({blue.700}, {blue.400})' } },
      outlined: { primary: { color: 'light-dark({blue.700}, {blue.400})' } },
    },
  },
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
      dark: {
        primary: {
          color: '{blue.600}', // buttons: still blue, with white text
          contrastColor: '#ffffff',
          hoverColor: '{blue.500}',
          activeColor: '{blue.400}',
        },
        highlight: {
          background: 'color-mix(in srgb, {blue.400}, transparent 86%)', // picked items: a soft blue tint
          focusBackground: 'color-mix(in srgb, {blue.400}, transparent 78%)',
          color: '{blue.400}',
          focusColor: '{blue.300}',
        },
        // Slate greys, to match the app's own dark colors in theme.css
        surface: {
          0: '#ffffff',
          50: '{slate.50}',
          100: '{slate.100}',
          200: '{slate.200}',
          300: '{slate.300}',
          400: '{slate.400}',
          500: '{slate.500}',
          600: '{slate.600}',
          700: '{slate.700}',
          800: '{slate.800}',
          900: '{slate.900}',
          950: '{slate.950}',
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
    options: {
      darkModeSelector: '.app-dark', // the class useTheme() puts on <html>
    },
  },
  license: import.meta.env.VITE_PRIMEVUE_LICENSE_KEY,
})
app.use(ToastService)
app.use(ConfirmationService)
app.directive('tooltip', Tooltip)
app.mount('#app')

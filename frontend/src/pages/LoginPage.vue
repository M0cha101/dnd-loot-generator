<template>
  <!-- The front door: the whole app needs a login, so everyone lands here first -->
  <div class="login-page">
    <section class="login-card" aria-labelledby="login-title">
      <div class="login-brand">
        <!-- 38×38 pixel art, drawn at exactly 2× so the pixels stay crisp -->
        <img :src="logoUrl" alt="" class="login-logo" width="76" height="76" />
        <h1 id="login-title">Loot Generator</h1>
        <p class="tagline">
          Roll up magic items with a quirk and a history, and keep the best ones in folders.
        </p>
      </div>

      <!-- Log in / Create account switch -->
      <div class="mode-switch" role="tablist" aria-label="Log in or create an account">
        <button
          v-for="option in modeOptions"
          :key="option.value"
          type="button"
          role="tab"
          class="mode-tab"
          :class="{ active: mode === option.value }"
          :aria-selected="mode === option.value"
          @click="switchMode(option.value)"
        >
          {{ option.label }}
        </button>
      </div>

      <form class="login-form" novalidate @submit.prevent="submit">
        <div class="field">
          <label for="login-email">Email</label>
          <InputText
            id="login-email"
            v-model="email"
            type="email"
            autocomplete="email"
            placeholder="you@example.com"
            :invalid="!!errors.email"
            fluid
            autofocus
          />
          <small v-if="errors.email" class="field-error">{{ errors.email }}</small>
        </div>

        <div class="field">
          <label for="login-password">Password</label>
          <!-- The eye button sits inside the right end of the box and shows or hides the password -->
          <div class="password-box">
            <InputPassword
              id="login-password"
              v-model="password"
              v-model:mask="passwordHidden"
              :autocomplete="mode === 'signup' ? 'new-password' : 'current-password'"
              :invalid="!!errors.password"
              fluid
            />
            <button
              type="button"
              class="reveal-button"
              :aria-label="passwordHidden ? 'Show password' : 'Hide password'"
              :aria-pressed="!passwordHidden"
              @click="passwordHidden = !passwordHidden"
            >
              <i
                class="pi"
                :class="passwordHidden ? 'pi-eye' : 'pi-eye-slash'"
                aria-hidden="true"
              />
            </button>
          </div>
          <small v-if="errors.password" class="field-error">{{ errors.password }}</small>
          <small v-else-if="mode === 'signup'" class="field-hint">At least 8 characters.</small>
        </div>

        <Message v-if="errors.general" severity="error" size="small" variant="simple">{{
          errors.general
        }}</Message>

        <Button
          type="submit"
          :label="mode === 'signup' ? 'Create account' : 'Log in'"
          :loading="submitting"
          size="large"
          fluid
        />
      </form>
    </section>
  </div>
</template>

<script setup lang="ts">
// *********** Load Libraries ************
import { ref } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import { ApiError } from '@/services/api'
import logoUrl from '@/assets/logo-chest.png'

// *********** Load Stores ***************
import { useAuthStore } from '@/stores/authStore'

// *********** Load Components ***********
import Button from 'primevue/button'
import InputText from 'primevue/inputtext'
import InputPassword from 'primevue/inputpassword'
import Message from 'primevue/message'

// *********** Types *********************
type Mode = 'login' | 'signup'
type FormErrors = { email?: string; password?: string; general?: string }

// *********** Variables *****************
const route = useRoute()
const router = useRouter()
const auth = useAuthStore()

const modeOptions: { label: string; value: Mode }[] = [
  { label: 'Log in', value: 'login' },
  { label: 'Create account', value: 'signup' },
]
const mode = ref<Mode>('login')
const email = ref('')
const password = ref('')
const passwordHidden = ref(true) // false while the eye button is showing the password
const errors = ref<FormErrors>({})
const submitting = ref(false)

// *********** Methods *******************
function switchMode(value: Mode) {
  mode.value = value
  errors.value = {}
}

async function submit() {
  errors.value = checkForm()
  if (Object.keys(errors.value).length) return

  submitting.value = true
  try {
    if (mode.value === 'signup') await auth.signUp(email.value, password.value)
    else await auth.logIn(email.value, password.value)
    await router.replace(redirectTarget())
  } catch (error) {
    errors.value = errorsFrom(error)
  } finally {
    submitting.value = false
  }
}

// Quick checks before asking the server; the server checks again either way
function checkForm(): FormErrors {
  const found: FormErrors = {}
  if (!email.value.trim()) found.email = 'Enter your email.'
  if (!password.value) found.password = 'Enter your password.'
  else if (mode.value === 'signup' && password.value.length < 8)
    found.password = 'Use at least 8 characters.'
  return found
}

// Turns the backend's error into messages next to the right fields
function errorsFrom(error: unknown): FormErrors {
  if (!(error instanceof ApiError)) {
    console.error(error)
    return { general: "Couldn't reach the server. Try again in a moment." }
  }
  if (error.status === 401) return { general: 'That email and password don’t match an account.' }
  if (error.status === 429) return { general: 'Too many attempts. Wait a few minutes and try again.' }

  // Sign-up validation errors look like { email: ["has already been taken"], password: [...] }
  const data = (error.data ?? {}) as Record<string, string[]>
  const found: FormErrors = {}
  if (data.email?.length) found.email = `Email ${data.email[0]}.`
  if (data.password?.length) found.password = `Password ${data.password[0]}.`
  if (!found.email && !found.password) found.general = 'Something went wrong. Try again.'
  return found
}

// Back to the page they were trying to open, but only pages on this site
function redirectTarget() {
  const target = route.query.redirect
  return typeof target === 'string' && target.startsWith('/') && !target.startsWith('//')
    ? target
    : '/generate'
}
</script>

<style scoped>
.login-page {
  display: flex;
  align-items: center;
  justify-content: center;
  min-height: 100vh;
  padding: 2rem 1.5rem;
  box-sizing: border-box;
  background: var(--app-surface-muted);
}

.login-card {
  width: 100%;
  max-width: 24rem;
  padding: 2.25rem 2rem 2rem;
  background: var(--app-surface);
  border: 1px solid var(--app-border);
  border-radius: 16px;
  box-shadow: 0 12px 32px rgba(15, 23, 42, 0.08);
}

.login-brand {
  display: flex;
  flex-direction: column;
  align-items: center;
  text-align: center;
}

.login-logo {
  display: block;
  image-rendering: pixelated; /* keep the pixel art sharp instead of blurring it */
  /* The art fills only the left 32 of its 38 pixels (and leaves 1 blank row at the bottom),
     so nudge it by half the blank space (×2 for the 2× drawing) to look centered */
  transform: translate(6px, 1px);
}

h1 {
  margin: 0.5rem 0 0.375rem;
  font-size: 1.5rem;
  font-weight: 700;
  color: var(--app-text);
}

.tagline {
  margin: 0;
  color: var(--app-text-muted);
  font-size: 0.9375rem;
  line-height: 1.5;
}

/* Two halves of a pill; the picked one is raised */
.mode-switch {
  display: grid;
  grid-template-columns: 1fr 1fr;
  gap: 0.25rem;
  margin: 1.75rem 0 1.5rem;
  padding: 0.25rem;
  border-radius: 10px;
  background: var(--app-surface-sunken);
}

.mode-tab {
  min-height: 2.5rem;
  border: 0;
  border-radius: 8px;
  background: none;
  font: inherit;
  font-size: 0.9375rem;
  font-weight: 500;
  color: var(--app-text-muted);
  cursor: pointer;
}

.mode-tab:hover {
  color: var(--app-text);
}

.mode-tab.active {
  background: var(--app-surface);
  color: var(--app-text);
  font-weight: 600;
  box-shadow: 0 1px 3px rgba(15, 23, 42, 0.12);
}

.mode-tab:focus-visible {
  outline: 2px solid var(--p-primary-color);
  outline-offset: 2px;
}

.login-form {
  display: flex;
  flex-direction: column;
  gap: 1.125rem;
}

.field {
  display: flex;
  flex-direction: column;
  gap: 0.375rem;
}

label {
  font-size: 0.875rem;
  font-weight: 600;
  color: var(--app-text);
}

.password-box {
  position: relative;
}

/* Leave room on the right so typing doesn't run under the eye button */
.password-box :deep(input) {
  padding-right: 2.75rem;
}

.reveal-button {
  position: absolute;
  top: 50%;
  right: 0.25rem;
  translate: 0 -50%;
  display: flex;
  align-items: center;
  justify-content: center;
  width: 2.25rem;
  height: 2.25rem;
  border: 0;
  border-radius: 6px;
  background: none;
  color: var(--app-text-subtle);
  cursor: pointer;
}

.reveal-button:hover {
  color: var(--app-text);
}

.reveal-button:focus-visible {
  outline: 2px solid var(--p-primary-color);
  outline-offset: -2px;
}

.field-hint {
  color: var(--app-text-subtle);
}

.field-error {
  color: var(--p-red-600);
}

.app-dark .field-error {
  color: var(--p-red-400);
}
</style>

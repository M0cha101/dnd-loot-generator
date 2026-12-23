<template>
  <!-- Log in or create an account. Used in the login page's dialog; emits `done` once logged in. -->
  <div class="auth-form">
    <h2 :id="titleId">{{ mode === 'login' ? 'Welcome back' : 'Create your account' }}</h2>
    <p class="auth-subtitle">
      {{
        mode === 'login' ? 'Log in to get back to your loot.' : 'Free, and it only takes a minute.'
      }}
    </p>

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
          :maxlength="MAX_LENGTH.email"
          autocomplete="email"
          placeholder="you@example.com"
          :invalid="!!errors.email"
          fluid
        />
        <small v-if="errors.email" class="field-error">{{ errors.email }}</small>
      </div>

      <div class="field">
        <!-- The length hint sits on the label's line, so switching tabs doesn't make the form jump -->
        <div class="label-row">
          <label for="login-password">Password</label>
          <small v-if="mode === 'signup'" id="password-hint" class="field-hint">
            At least 8 characters
          </small>
        </div>
        <!-- The eye button sits inside the right end of the box and shows or hides the password -->
        <div class="password-box">
          <InputPassword
            id="login-password"
            v-model="password"
            v-model:mask="passwordHidden"
            :autocomplete="mode === 'signup' ? 'new-password' : 'current-password'"
            :invalid="!!errors.password"
            :aria-describedby="mode === 'signup' ? 'password-hint' : undefined"
            fluid
          />
          <button
            type="button"
            class="reveal-button"
            :aria-label="passwordHidden ? 'Show password' : 'Hide password'"
            :aria-pressed="!passwordHidden"
            @click="passwordHidden = !passwordHidden"
          >
            <i class="pi" :class="passwordHidden ? 'pi-eye' : 'pi-eye-slash'" aria-hidden="true" />
          </button>
        </div>
        <small v-if="errors.password" class="field-error">{{ errors.password }}</small>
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

    <!-- After a guest roll, the items come along to the Generate page -->
    <p v-if="mode === 'signup' && hasRoll" class="auth-carry">
      The items you just rolled come with you, so you can save them right after.
    </p>
    <p class="auth-note">Free. No credit card, no ads.</p>
  </div>
</template>

<script setup lang="ts">
// *********** Load Libraries ************
import { ref } from 'vue'
import { ApiError } from '@/services/api'
import { MAX_LENGTH } from '@/config'

// *********** Load Stores ***************
import { useAuthStore } from '@/stores/authStore'

// *********** Load Components ***********
import Button from 'primevue/button'
import InputText from 'primevue/inputtext'
import InputPassword from 'primevue/inputpassword'
import Message from 'primevue/message'

// *********** Types *********************
export type AuthMode = 'login' | 'signup'
type FormErrors = { email?: string; password?: string; general?: string }

// *********** Props and Emits ***********
defineProps<{
  titleId?: string // id for the heading, so a dialog can point aria-labelledby at it
  hasRoll?: boolean // a guest roll is on the page, so mention it comes along
}>()
const mode = defineModel<AuthMode>('mode', { default: 'login' })
const emit = defineEmits<{ done: [] }>()

// *********** Variables *****************
const auth = useAuthStore()

const modeOptions: { label: string; value: AuthMode }[] = [
  { label: 'Log in', value: 'login' },
  { label: 'Create account', value: 'signup' },
]
const email = ref('')
const password = ref('')
const passwordHidden = ref(true) // false while the eye button is showing the password
const errors = ref<FormErrors>({})
const submitting = ref(false)

// *********** Methods *******************
function switchMode(value: AuthMode) {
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
    emit('done')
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
  if (error.status === 429)
    return { general: 'Too many attempts. Wait a few minutes and try again.' }

  // Sign-up validation errors look like { email: ["has already been taken"], password: [...] }
  const data = (error.data ?? {}) as Record<string, string[]>
  const found: FormErrors = {}
  if (data.email?.length) found.email = `Email ${data.email[0]}.`
  if (data.password?.length) found.password = `Password ${data.password[0]}.`
  if (!found.email && !found.password) found.general = 'Something went wrong. Try again.'
  return found
}
</script>

<style scoped>
h2 {
  margin: 0;
  font-size: 1.25rem;
  font-weight: 700;
  color: var(--app-text);
}

.auth-subtitle {
  margin: 0.25rem 0 0;
  font-size: 0.875rem;
  color: var(--app-text-muted);
}

.auth-carry {
  margin: 1rem 0 0;
  padding: 0.75rem 0.875rem;
  border-radius: 10px;
  background: var(--cat-blue-bg);
  color: var(--cat-blue-fg);
  font-size: 0.875rem;
  line-height: 1.5;
}

.auth-note {
  margin: 1rem 0 0;
  font-size: 0.75rem;
  color: var(--app-text-subtle);
  text-align: center;
}

/* Two halves of a pill; the picked one is raised */
.mode-switch {
  display: grid;
  grid-template-columns: 1fr 1fr;
  gap: 0.25rem;
  margin: 1.25rem 0;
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

.label-row {
  display: flex;
  align-items: baseline;
  justify-content: space-between;
  gap: 0.5rem;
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

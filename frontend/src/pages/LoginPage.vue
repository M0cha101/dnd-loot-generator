<template>
  <!-- The front door: the whole app needs a login, so everyone lands here first.
       It also sells the app: a pitch, a short video tour, and how it works. -->
  <div class="login-page">
    <div class="login-inner">
      <header class="login-header">
        <div class="brand">
          <!-- 38×38 pixel art at its real size, so the pixels stay crisp -->
          <img :src="logoUrl" alt="" class="brand-logo" width="38" height="38" />
          <span>Loot Generator</span>
        </div>
        <a href="#auth" class="header-login">Log in</a>
      </header>

      <div class="hero">
        <div class="hero-text">
          <h1>Loot with a story, rolled in one click.</h1>
          <p>
            Ready-made loot for Dungeon Masters to hand out at the table. Stop giving out another
            plain longsword: roll up gear with a name and an effect to match, then keep the best
            finds in folders for your next session.
          </p>
        </div>
        <div class="hero-chest" aria-hidden="true">
          <!-- drawn at exactly 2× so the pixels stay crisp -->
          <img :src="logoUrl" alt="" class="hero-chest-img" width="76" height="76" />
        </div>
      </div>

      <!-- The video tour and the login card sit side by side, the same height -->
      <div class="showcase">
        <figure class="tour">
          <div class="tour-bar" aria-hidden="true"><span /><span /><span /></div>
          <div class="tour-screen">
            <!-- Served from frontend/public. Nothing downloads until someone presses play. -->
            <video
              ref="tourVideo"
              src="/tour.mp4"
              poster="/tour-poster.jpg"
              :controls="tourStarted"
              preload="none"
              muted
              playsinline
              aria-label="A 90-second tour of Loot Generator: rolling loot, saving it to a folder, making a new folder, searching the item library, creating your own item, and switching on dark mode"
            />
            <button
              v-if="!tourStarted"
              type="button"
              class="tour-play"
              aria-label="Play the 90-second tour"
              @click="playTour"
            >
              <i class="pi pi-play" aria-hidden="true" />
            </button>
          </div>
          <figcaption v-if="!tourStarted" class="tour-caption">
            90-second tour: roll, save, organize
          </figcaption>
        </figure>

        <section id="auth" class="login-card" aria-labelledby="login-title">
          <h2 id="login-title">{{ mode === 'login' ? 'Welcome back' : 'Create your account' }}</h2>
          <p class="login-subtitle">
            {{
              mode === 'login'
                ? 'Log in to get back to your loot.'
                : 'Free, and it only takes a minute.'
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
                autocomplete="email"
                placeholder="you@example.com"
                :invalid="!!errors.email"
                fluid
              />
              <small v-if="errors.email" class="field-error">{{ errors.email }}</small>
            </div>

            <div class="field">
              <!-- The length hint sits on the label's line, so switching tabs doesn't make the card jump -->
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
                  <i
                    class="pi"
                    :class="passwordHidden ? 'pi-eye' : 'pi-eye-slash'"
                    aria-hidden="true"
                  />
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
          <p class="login-note">Free. No credit card, no ads.</p>
        </section>
      </div>

      <section class="how" aria-labelledby="how-title">
        <h2 id="how-title">How it works</h2>
        <ol class="steps">
          <li v-for="(step, index) in steps" :key="step.title">
            <span class="step-number" aria-hidden="true">{{ index + 1 }}</span>
            <div>
              <h3>{{ step.title }}</h3>
              <p>{{ step.text }}</p>
            </div>
          </li>
        </ol>
      </section>
    </div>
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

const tourVideo = ref<HTMLVideoElement>()
const tourStarted = ref(false) // until then, our own big play button covers the video

const steps = [
  {
    title: 'Roll',
    text: 'Eight items at once. Each is real gear with a themed name and an effect to match.',
  },
  {
    title: 'Keep the good ones',
    text: "Save them into folders like Dragon's Hoard or Goblin Camp.",
  },
  {
    title: 'Bring them to the table',
    text: 'Browse the full equipment library or write your own, all in one place.',
  },
]

// *********** Methods *******************
function playTour() {
  tourStarted.value = true // shows the video's own controls from here on
  tourVideo.value?.play()
}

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
  position: relative;
  overflow: hidden;
  min-height: 100vh;
  background-color: var(--app-surface-muted);
  /* A faint dot grid */
  background-image: radial-gradient(var(--app-border-strong) 1px, transparent 1px);
  background-size: 22px 22px;
}

.login-inner {
  max-width: 1200px;
  margin: 0 auto;
  padding: 1.75rem 2rem 4rem;
  box-sizing: border-box;
  display: flex;
  flex-direction: column;
  gap: 2.25rem;
}

.login-header {
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 1rem;
}

.brand {
  display: flex;
  align-items: center;
  gap: 0.25rem;
  font-size: 1.125rem;
  font-weight: 700;
  color: var(--app-text);
}

.brand-logo,
.hero-chest-img {
  display: block;
  image-rendering: pixelated; /* keep the pixel art sharp instead of blurring it */
}

.header-login {
  display: flex;
  align-items: center;
  min-height: 2.75rem;
  padding: 0 0.5rem;
  font-size: 0.875rem;
  font-weight: 600;
  color: var(--app-accent);
  text-decoration: none;
}

.hero {
  display: flex;
  flex-wrap: wrap;
  align-items: center;
  justify-content: space-between;
  gap: 1.5rem;
}

.hero-text {
  flex: 999 1 35rem;
  min-width: 0;
  display: flex;
  flex-direction: column;
  gap: 0.875rem;
}

h1 {
  margin: 0;
  font-size: clamp(2.25rem, 5vw, 3.25rem);
  line-height: 1.05;
  font-weight: 800;
  letter-spacing: -0.02em;
  color: var(--app-text);
}

.hero-text p {
  margin: 0;
  max-width: 40rem;
  font-size: 1.125rem;
  line-height: 1.55;
  color: var(--app-text-muted);
}

/* The chest in a tile, bobbing gently */
.hero-chest {
  flex: none;
  display: flex;
  align-items: center;
  justify-content: center;
  width: 7rem;
  height: 7rem;
  margin-right: 2.5rem;
  border-radius: 28px;
  background: var(--app-surface);
  border: 1px solid var(--app-border);
  box-shadow: 0 12px 30px rgba(29, 78, 216, 0.14);
}

.hero-chest-img {
  /* The art fills only the left 32 of its 38 pixels (and leaves 1 blank row at the bottom),
     so nudge it by half the blank space (×2 for the 2× drawing) to look centered */
  transform: translate(6px, 1px);
}

@media (prefers-reduced-motion: no-preference) {
  .hero-chest {
    animation: bob 3s ease-in-out infinite alternate;
  }
}

@keyframes bob {
  from {
    translate: 0 0;
  }
  to {
    translate: 0 -10px;
  }
}

/* Video and login card in one row, stretched to the same height; stacked on phones */
.showcase {
  display: flex;
  flex-wrap: wrap;
  align-items: stretch;
  gap: 2rem;
}

.tour {
  position: relative;
  flex: 999 1 35rem;
  min-width: 0;
  margin: 0;
  border-radius: 16px;
  overflow: hidden;
  border: 1px solid var(--app-border);
  background: var(--app-surface);
  box-shadow: 0 24px 60px rgba(15, 23, 42, 0.14);
}

/* A browser window's three dots */
.tour-bar {
  display: flex;
  gap: 6px;
  padding: 10px 14px;
  border-bottom: 1px solid var(--app-border);
  background: var(--app-surface-muted);
}

.tour-bar span {
  width: 10px;
  height: 10px;
  border-radius: 50%;
  background: var(--app-border-strong);
}

.tour-screen {
  position: relative;
}

.tour-screen video {
  display: block;
  width: 100%;
  aspect-ratio: 16 / 10;
  background: var(--app-surface-muted);
}

.tour-play {
  position: absolute;
  left: 50%;
  top: 50%;
  translate: -50% -50%;
  display: flex;
  align-items: center;
  justify-content: center;
  width: 4.75rem;
  height: 4.75rem;
  border: 0;
  border-radius: 50%;
  background: var(--p-primary-color);
  color: #ffffff;
  font-size: 1.75rem;
  box-shadow:
    0 0 0 10px color-mix(in srgb, var(--p-primary-color) 18%, transparent),
    0 12px 30px rgba(15, 23, 42, 0.3);
  cursor: pointer;
  transition: scale 0.15s ease;
}

.tour-play:hover {
  scale: 1.06;
}

.tour-play:focus-visible {
  outline: 3px solid #ffffff;
  outline-offset: 4px;
}

.tour-play .pi {
  margin-left: 4px; /* the triangle looks centered when nudged right */
}

.tour-caption {
  position: absolute;
  left: 1rem;
  bottom: 1rem;
  padding: 0.375rem 0.75rem;
  border-radius: 999px;
  background: rgba(15, 23, 42, 0.82);
  color: #ffffff;
  font-size: 0.8125rem;
  font-weight: 500;
}

.login-card {
  flex: 1 1 21rem;
  max-width: 25rem;
  display: flex;
  flex-direction: column;
  justify-content: center;
  padding: 1.75rem;
  box-sizing: border-box;
  background: var(--app-surface);
  border: 1px solid var(--app-border);
  border-radius: 16px;
  box-shadow: 0 16px 40px rgba(15, 23, 42, 0.1);
}

.login-card h2 {
  margin: 0;
  font-size: 1.25rem;
  font-weight: 700;
  color: var(--app-text);
}

.login-subtitle {
  margin: 0.25rem 0 0;
  font-size: 0.875rem;
  color: var(--app-text-muted);
}

.login-note {
  margin: 1rem 0 0;
  font-size: 0.75rem;
  color: var(--app-text-subtle);
  text-align: center;
}

.how {
  display: flex;
  flex-direction: column;
  gap: 1rem;
  padding-top: 0.5rem;
}

.how h2 {
  margin: 0;
  font-size: 1.375rem;
  font-weight: 700;
  color: var(--app-text);
}

.steps {
  display: grid;
  grid-template-columns: repeat(3, minmax(0, 1fr));
  gap: 1.25rem;
  margin: 0;
  padding: 0;
  list-style: none;
}

.steps li {
  display: flex;
  align-items: flex-start;
  gap: 0.875rem;
  padding: 1.25rem;
  background: var(--app-surface);
  border: 1px solid var(--app-border);
  border-radius: 14px;
  box-shadow: 0 8px 24px rgba(15, 23, 42, 0.06);
}

.step-number {
  flex: none;
  display: flex;
  align-items: center;
  justify-content: center;
  width: 2rem;
  height: 2rem;
  border-radius: 10px;
  background: var(--cat-blue-bg);
  color: var(--app-accent);
  font-size: 0.875rem;
  font-weight: 700;
}

.steps h3 {
  margin: 0;
  font-size: 0.9375rem;
  font-weight: 700;
  color: var(--app-text);
}

.steps p {
  margin: 0.125rem 0 0;
  font-size: 0.875rem;
  line-height: 1.5;
  color: var(--app-text-muted);
}

@media (max-width: 760px) {
  .login-inner {
    padding: 1.25rem 1rem 3rem;
  }

  .login-card {
    max-width: none;
  }

  .steps {
    grid-template-columns: minmax(0, 1fr);
  }

  .hero-chest {
    display: none;
  }
}

/* Two halves of a pill; the picked one is raised */
.mode-switch {
  display: grid;
  grid-template-columns: 1fr 1fr;
  gap: 0.25rem;
  margin: 1.25rem 0 1.25rem;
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

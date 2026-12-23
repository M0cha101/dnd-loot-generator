<template>
  <!-- The front door for visitors who aren't logged in. Rolling loot comes first, so they can
       try the app straight away; saving, creating and browsing need an account. -->
  <div class="login-page">
    <div class="login-inner">
      <header class="login-header">
        <div class="brand">
          <!-- 38×38 pixel art at its real size, so the pixels stay crisp -->
          <img :src="logoUrl" alt="" class="brand-logo" width="38" height="38" />
          <span>Loot Generator</span>
        </div>
        <nav class="header-actions" aria-label="Account">
          <Button label="Log in" variant="text" @click="openAuth('login')" />
          <Button label="Sign up free" @click="openAuth('signup')" />
        </nav>
      </header>

      <div class="hero">
        <div class="hero-text">
          <h1>Loot your players will actually remember.</h1>
          <p>
            Fun magic items for tables that run on rule of cool. You get the item and what it
            does. You decide the stats.
          </p>
        </div>
        <div class="hero-chest" aria-hidden="true">
          <!-- drawn at exactly 2× so the pixels stay crisp -->
          <img :src="logoUrl" alt="" class="hero-chest-img" width="76" height="76" />
        </div>
      </div>

      <!-- Try it: a real roll, no account needed -->
      <section class="roll-card" aria-labelledby="roll-title">
        <div class="roll-header">
          <div>
            <h2 id="roll-title">Generate loot</h2>
            <p>Eight items that do something fun. You decide the stats.</p>
          </div>
          <Button
            label="Generate"
            icon="pi pi-sparkles"
            :loading="loading"
            @click="generate(true)"
          />
        </div>

        <div v-if="items.length" class="item-grid">
          <ItemCard v-for="(item, index) in items" :key="index" :item="item">
            <template #actions>
              <Button
                label="Save"
                icon="pi pi-save"
                size="small"
                variant="text"
                @click="askToSave(item)"
              />
            </template>
          </ItemCard>
        </div>
        <!-- While the first roll loads -->
        <div v-else class="item-grid" aria-hidden="true">
          <Skeleton v-for="n in 8" :key="n" height="14rem" border-radius="12px" />
        </div>

        <!-- Once they've pressed Generate themselves, offer a way to keep what they roll -->
        <Transition name="pop">
          <div v-if="rolledOnce" class="keep-banner" role="region" aria-labelledby="keep-title">
            <div class="keep-text">
              <h3 id="keep-title">Want to save these for later?</h3>
              <p>
                Sign up to get your own folders, create your own items in this style, and browse
                through the full 5e equipment list.
              </p>
              <ul class="keep-perks">
                <li><i class="pi pi-folder" aria-hidden="true" />Folders for session prep</li>
                <li><i class="pi pi-pencil" aria-hidden="true" />Write your own items</li>
                <li><i class="pi pi-search" aria-hidden="true" />Browse 5e equipment</li>
              </ul>
            </div>
            <div class="keep-actions">
              <Button label="Sign up free" fluid @click="openAuth('signup')" />
              <p>
                Have an account?
                <button type="button" class="link-button" @click="openAuth('login')">Log in</button>
              </p>
            </div>
          </div>
        </Transition>
      </section>

      <section class="tour-section" aria-labelledby="tour-title">
        <div class="tour-heading">
          <h2 id="tour-title">Take the one-minute tour</h2>
          <p>Roll, save to a folder, create your own, and search the equipment list.</p>
        </div>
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
              aria-label="A one-minute tour of Loot Generator: rolling loot, saving an item to a folder, creating your own item, and searching the equipment list"
            />
            <!-- The thumbnail as a plain image: some browsers skip a video's poster when nothing is preloaded -->
            <img v-if="!tourStarted" class="tour-poster" src="/tour-poster.jpg" alt="" />
            <button
              v-if="!tourStarted"
              type="button"
              class="tour-play"
              aria-label="Play the one-minute tour"
              @click="playTour"
            >
              <i class="pi pi-play" aria-hidden="true" />
            </button>
            <figcaption v-if="!tourStarted" class="tour-caption">
              One-minute tour: roll, save, create
            </figcaption>
          </div>
        </figure>
      </section>
    </div>

    <!-- Saving needs an account: explain, then offer to sign up -->
    <Dialog
      v-model:visible="saveDialogOpen"
      modal
      dismissableMask
      :draggable="false"
      header="Sign up to save your loot"
      class="save-dialog"
      :style="{ width: '28rem' }"
      :breakpoints="{ '520px': '92vw' }"
    >
      <div class="save-body">
        <p>
          Saving items into folders needs an account, so they're waiting for you next session. It's
          free and takes a minute.
        </p>
        <p>
          Your roll stays right here, so you can save
          <strong>{{ itemToSave?.name }}</strong> as soon as you're in.
        </p>
      </div>
      <template #footer>
        <div class="save-actions">
          <Button label="Sign up free" fluid @click="openAuth('signup')" />
          <Button
            label="Not now"
            severity="secondary"
            outlined
            fluid
            @click="saveDialogOpen = false"
          />
          <p>
            Already have an account?
            <button type="button" class="link-button" @click="openAuth('login')">Log in</button>
          </p>
        </div>
      </template>
    </Dialog>

    <!-- Log in / sign up -->
    <Dialog
      v-model:visible="authDialogOpen"
      modal
      dismissableMask
      :draggable="false"
      aria-labelledby="auth-title"
      :pt="{ header: { style: 'justify-content: flex-end; padding-bottom: 0' } }"
      :style="{ width: '26rem' }"
      :breakpoints="{ '520px': '92vw' }"
    >
      <AuthForm
        v-model:mode="authMode"
        title-id="auth-title"
        :has-roll="items.length > 0"
        @done="afterLogin"
      />
    </Dialog>
  </div>
</template>

<script setup lang="ts">
// *********** Load Libraries ************
import { ref, onMounted } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import { storeToRefs } from 'pinia'
import { useToast } from 'primevue/usetoast'
import type { ItemCardData } from '@/types/item'
import { errorMessage } from '@/services/api'
import logoUrl from '@/assets/logo-chest.png'

// *********** Load Stores ***************
import { useGenerateStore } from '@/stores/generateStore'

// *********** Load Components ***********
import Button from 'primevue/button'
import Dialog from 'primevue/dialog'
import Skeleton from 'primevue/skeleton'
import ItemCard from '@/components/ItemCard.vue'
import AuthForm, { type AuthMode } from '@/components/AuthForm.vue'

// *********** Variables *****************
const route = useRoute()
const router = useRouter()
const toast = useToast()
const generateStore = useGenerateStore()
const { items, loading } = storeToRefs(generateStore) // the same roll the Generate page shows

const authDialogOpen = ref(false)
const authMode = ref<AuthMode>('signup')
const saveDialogOpen = ref(false)
const itemToSave = ref<ItemCardData | null>(null)

const rolledOnce = ref(false) // pressed Generate themselves (the roll on arrival doesn't count)

const tourVideo = ref<HTMLVideoElement>()
const tourStarted = ref(false) // until then, our own big play button covers the video

// *********** Methods *******************
async function generate(byHand = false) {
  try {
    await generateStore.generate()
    if (byHand) rolledOnce.value = true
  } catch (error) {
    toast.add({
      severity: 'error',
      summary: 'Generate failed',
      detail: errorMessage(error, 'Could not generate loot.'),
      life: 4000,
    })
    console.error(error)
  }
}

function askToSave(item: ItemCardData) {
  itemToSave.value = item
  saveDialogOpen.value = true
}

function openAuth(mode: AuthMode) {
  saveDialogOpen.value = false
  authMode.value = mode
  authDialogOpen.value = true
}

// Logged in: on to the page they wanted, or Generate, where this roll is waiting to be saved
async function afterLogin() {
  authDialogOpen.value = false
  await router.replace(redirectTarget())
}

function playTour() {
  tourStarted.value = true // shows the video's own controls from here on
  tourVideo.value?.play()
}

// Back to the page they were trying to open, but only pages on this site
function redirectTarget() {
  const target = route.query.redirect
  return typeof target === 'string' && target.startsWith('/') && !target.startsWith('//')
    ? target
    : '/generate'
}

// *********** Lifecycle Hooks ***********
onMounted(() => {
  // Something to look at straight away; keeps the last roll if there is one
  if (items.value.length === 0) generate()
})
</script>

<style scoped>
.login-page {
  min-height: 100vh;
  background-color: var(--app-surface-muted);
  /* A faint dot grid */
  background-image: radial-gradient(var(--app-border-strong) 1px, transparent 1px);
  background-size: 22px 22px;
}

.login-inner {
  max-width: 1200px;
  margin: 0 auto;
  padding: 1.25rem 2rem 4rem;
  box-sizing: border-box;
  display: flex;
  flex-direction: column;
  gap: 2rem;
}

.login-header {
  display: flex;
  flex-wrap: wrap;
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

.header-actions {
  display: flex;
  align-items: center;
  gap: 0.5rem;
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
  gap: 0.75rem;
}

h1 {
  margin: 0;
  font-size: clamp(2rem, 4.5vw, 2.875rem);
  line-height: 1.08;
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
  width: 6.5rem;
  height: 6.5rem;
  margin-right: 2rem;
  border-radius: 26px;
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

h2 {
  margin: 0;
  font-weight: 700;
  color: var(--app-text);
}

/* The roll: the first thing on the page */
.roll-card {
  display: flex;
  flex-direction: column;
  gap: 1.25rem;
  padding: 1.75rem;
  background: var(--app-surface);
  border: 1px solid var(--app-border);
  border-radius: 18px;
  box-shadow: 0 16px 40px rgba(15, 23, 42, 0.08);
}

.roll-header {
  display: flex;
  flex-wrap: wrap;
  align-items: flex-end;
  justify-content: space-between;
  gap: 1rem;
}

.roll-header h2 {
  font-size: 1.625rem;
}

.roll-header p {
  margin: 0.25rem 0 0;
  font-size: 0.9375rem;
  color: var(--app-text-muted);
}

.item-grid {
  display: grid;
  grid-template-columns: repeat(auto-fill, minmax(240px, 1fr));
  gap: 1rem;
}

/* Sign up to keep them, inside the roll card */
.keep-banner {
  display: flex;
  flex-wrap: wrap;
  align-items: center;
  gap: 1.25rem;
  padding: 1.25rem 1.5rem;
  border-radius: 14px;
  background: var(--cat-blue-bg);
  border: 1px solid color-mix(in srgb, var(--app-accent) 25%, transparent);
}

.keep-text {
  flex: 999 1 30rem;
  min-width: 0;
  display: flex;
  flex-direction: column;
  gap: 0.5rem;
}

.keep-text h3 {
  margin: 0;
  font-size: 1.125rem;
  font-weight: 700;
  color: var(--app-text);
}

.keep-text p {
  margin: 0;
  max-width: 40rem;
  font-size: 0.9375rem;
  line-height: 1.55;
  color: var(--cat-blue-fg);
}

.keep-perks {
  display: flex;
  flex-wrap: wrap;
  gap: 0.375rem 1.25rem;
  margin: 0;
  padding: 0;
  list-style: none;
  font-size: 0.875rem;
  font-weight: 600;
  color: var(--app-accent);
}

.keep-perks li {
  display: flex;
  align-items: center;
  gap: 0.5rem;
}

.keep-actions {
  flex: 1 1 13rem;
  display: flex;
  flex-direction: column;
  gap: 0.375rem;
}

/* Slides up into place when it first appears */
.pop-enter-active {
  transition:
    opacity 0.3s ease,
    translate 0.3s ease;
}

.pop-enter-from {
  opacity: 0;
  translate: 0 12px;
}

@media (prefers-reduced-motion: reduce) {
  .pop-enter-active {
    transition: none;
  }
}

.keep-actions p,
.save-actions p {
  margin: 0;
  font-size: 0.875rem;
  color: var(--app-text-muted);
  text-align: center;
}

.link-button {
  min-height: 2.75rem;
  padding: 0 0.25rem;
  border: 0;
  background: none;
  font: inherit;
  font-weight: 600;
  color: var(--app-accent);
  cursor: pointer;
}

.link-button:hover {
  text-decoration: underline;
}

.link-button:focus-visible {
  outline: 2px solid var(--p-primary-color);
  outline-offset: 2px;
}

/* The video tour */
.tour-section {
  display: flex;
  flex-direction: column;
  gap: 1rem;
}

.tour-heading {
  text-align: center;
}

.tour-heading h2 {
  font-size: 1.375rem;
}

.tour-heading p {
  margin: 0.25rem 0 0;
  font-size: 0.9375rem;
  color: var(--app-text-muted);
}

.tour {
  width: 100%;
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

.tour-poster {
  position: absolute;
  inset: 0;
  width: 100%;
  height: 100%;
  object-fit: cover;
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

/* The "sign up to save" dialog */
.save-body {
  display: flex;
  flex-direction: column;
  gap: 0.75rem;
}

.save-body p {
  margin: 0;
  font-size: 0.9375rem;
  line-height: 1.6;
  color: var(--app-text-body);
}

.save-actions {
  width: 100%;
  display: flex;
  flex-direction: column;
  gap: 0.625rem;
}

@media (max-width: 760px) {
  .login-inner {
    padding: 1rem 1rem 3rem;
  }

  .roll-card {
    padding: 1.25rem;
  }

  .keep-banner {
    padding: 1rem;
  }

  .hero-chest {
    display: none;
  }
}
</style>

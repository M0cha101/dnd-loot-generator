<template>
  <div>
    <div class="header">
      <div class="header-text">
        <h1>Generate Loot</h1>
        <p>{{ modeDescription }}</p>
      </div>
      <div class="header-actions">
        <SelectButton
          v-if="AI_ENABLED"
          v-model="mode"
          :options="modeOptions"
          optionLabel="label"
          optionValue="value"
          :allowEmpty="false"
          aria-label="Generation mode"
        />
        <Button
          @click="generate"
          label="Generate loot"
          :loading="loading"
          class="generate-button"
        />
      </div>
    </div>

    <!-- Shown when Live AI failed and Classic items were made instead -->
    <Message v-if="notice" severity="warn" closable @close="generateStore.dismissNotice()">{{
      notice
    }}</Message>

    <!-- Before the first roll -->
    <EmptyState v-if="items.length === 0" title="The chest is empty!" class="generate-empty">
      <template #backdrop>
        <div class="ghost-cards">
          <div
            v-for="ghost in ghostCards"
            :key="ghost.tint"
            class="ghost-card"
            :style="{ rotate: ghost.tilt }"
          >
            <span class="ghost-pill" :style="{ width: ghost.pill, background: ghost.tint }" />
            <span class="ghost-line ghost-title" />
            <span class="ghost-line" />
            <span class="ghost-line short" />
            <span class="ghost-rule" />
            <span class="ghost-line tiny" />
          </div>
        </div>
      </template>
      <template #icon>
        <!-- 38×38 pixel art, drawn at exactly 2× so the pixels stay crisp -->
        <div class="chest-tile">
          <img :src="emptyChestUrl" alt="" class="chest-img" width="76" height="76" />
        </div>
      </template>
      Roll for eight items at once. Keep the ones you like by saving them to a folder; anything
      unsaved is gone on the next roll.
      <template #actions>
        <Button
          label="Generate loot"
          icon="pi pi-sparkles"
          size="large"
          :loading="loading"
          @click="generate"
        />
      </template>
      <!-- Classic / Live AI picker, only while AI is switched on (see src/config.ts) -->
      <template v-if="AI_ENABLED" #footer>
        <button
          v-for="option in modeOptions"
          :key="option.value"
          type="button"
          class="mode-hint"
          :class="{ active: mode === option.value }"
          :aria-pressed="mode === option.value"
          @click="mode = option.value"
        >
          <strong>{{ option.label }}</strong> {{ option.hint }}
        </button>
      </template>
    </EmptyState>

    <div v-else class="item-grid">
      <ItemCard v-for="(item, index) in items" :key="index" :item="item">
        <template #actions>
          <Button
            label="Save"
            icon="pi pi-save"
            size="small"
            variant="text"
            @click="savePopover.open($event, item)"
          />
        </template>
      </ItemCard>
    </div>

    <SaveToFoldersPopover ref="savePopover" />
  </div>
</template>

<script setup lang="ts">
// *********** Load Libraries ************
import { ref, computed } from 'vue'
import { storeToRefs } from 'pinia'
import { useToast } from 'primevue/usetoast'
import type { GenerateMode } from '@/types/generate'
import { AI_ENABLED } from '@/config'
import { ApiError } from '@/services/api'

// *********** Load Stores ***************
import { useGenerateStore } from '@/stores/generateStore'

// *********** Load Components ***********
import Button from 'primevue/button'
import SelectButton from 'primevue/selectbutton'
import Message from 'primevue/message'
import ItemCard from '@/components/ItemCard.vue'
import EmptyState from '@/components/EmptyState.vue'
import emptyChestUrl from '@/assets/logo-chest-empty.png' // the empty chest for the empty state
import SaveToFoldersPopover from '@/components/SaveToFoldersPopover.vue'

// *********** Variables *****************
const toast = useToast()
const generateStore = useGenerateStore()
// The last roll lives in the store, so it's still here after visiting another page
const { items, loading, notice, mode } = storeToRefs(generateStore)
const savePopover = ref() // one shared "Save to…" popover for every card

const modeOptions: { label: string; value: GenerateMode; hint: string }[] = [
  { label: 'Classic', value: 'classic', hint: 'instant, built from the item tables' },
  { label: 'Live AI', value: 'ai', hint: 'brand-new items, takes a few seconds' },
]
// Faded placeholder cards behind the empty state, hinting at what a roll looks like
const ghostCards = [
  { tilt: '-1.5deg', pill: '4.5rem', tint: 'var(--cat-amber-bg)' },
  { tilt: '0deg', pill: '6rem', tint: 'var(--cat-blue-bg)' },
  { tilt: '1.5deg', pill: '4rem', tint: 'var(--cat-green-bg)' },
]

// *********** Computed Variables ********
const modeDescription = computed(() =>
  mode.value === 'ai'
    ? 'Live AI invents brand new items, each with its own quirk and history.'
    : 'Roll 8 items that do something fun. You decide the stats.',
)

// *********** Methods *******************
async function generate() {
  try {
    await generateStore.generate()
  } catch (error) {
    toast.add({
      severity: 'error',
      summary: 'Generate failed',
      detail: serverMessage(error) ?? 'Could not generate loot.',
      life: 3000,
    })
    console.error(error)
  }
}

// The backend's own explanation, when it sent one (like "There's no loot to roll yet...")
function serverMessage(error: unknown): string | undefined {
  if (!(error instanceof ApiError)) return undefined
  const data = error.data as { error?: unknown } | null
  return typeof data?.error === 'string' ? data.error : undefined
}
</script>

<style scoped>
.item-grid {
  display: grid;
  grid-template-columns: repeat(auto-fill, minmax(260px, 1fr));
  gap: 1rem;
  margin-top: 1rem;
}

.generate-empty {
  margin-top: 1rem;
}

.ghost-cards {
  display: grid;
  grid-template-columns: repeat(3, minmax(0, 1fr));
  gap: 1rem;
}

.ghost-card {
  display: flex;
  flex-direction: column;
  gap: 0.625rem;
  padding: 1.25rem;
  background: var(--app-surface);
  border: 1px solid var(--app-border);
  border-radius: 12px;
}

.ghost-pill {
  height: 1.25rem;
  border-radius: 999px;
}

.ghost-line {
  width: 85%;
  height: 0.5625rem;
  border-radius: 4px;
  background: var(--app-surface-sunken);
}

.ghost-line.ghost-title {
  width: 70%;
  height: 0.875rem;
  background: var(--app-border);
}

.ghost-line.short {
  width: 60%;
}

.ghost-line.tiny {
  width: 3.75rem;
}

.ghost-rule {
  height: 1px;
  margin-top: 0.375rem;
  background: var(--app-surface-sunken);
}

.chest-tile {
  display: flex;
  align-items: center;
  justify-content: center;
  width: 6rem;
  height: 6rem;
  border: 1px solid var(--app-border);
  border-radius: 20px;
  background: var(--app-surface);
  box-shadow: 0 8px 24px rgba(29, 78, 216, 0.12);
  color: var(--app-accent);
}

.chest-img {
  display: block;
  image-rendering: pixelated; /* keep the pixel art sharp instead of blurring it */
  /* The art fills only the left 32 of its 38 pixels (and leaves 1 blank row at the bottom),
     so nudge it by half the blank space (×2 for the 2× drawing) to look centered in the tile */
  transform: translate(6px, 1px);
}

/* Click one to switch mode; the picked one is tinted blue */
.mode-hint {
  padding: 0.375rem 0.875rem;
  border: 1px solid var(--app-border);
  border-radius: 999px;
  background: var(--app-surface);
  color: var(--app-text-muted);
  font-size: 0.8125rem;
  cursor: pointer;
}

.mode-hint strong {
  margin-right: 0.25rem;
  font-weight: 600;
  color: var(--app-text);
}

.mode-hint.active {
  border-color: var(--app-accent);
  background: color-mix(in srgb, var(--app-accent) 12%, var(--app-surface));
}

.mode-hint.active strong {
  color: var(--app-accent);
}

/* One placeholder card on phones */
@media (max-width: 640px) {
  .ghost-cards {
    grid-template-columns: minmax(0, 1fr);
  }

  .ghost-card:not(:first-child) {
    display: none;
  }
}

/* Same title styles as the Browse, Create and Saved pages */
.header {
  display: flex;
  flex-wrap: wrap;
  justify-content: space-between;
  align-items: flex-end;
  gap: 1rem;
  margin-bottom: 1.25rem;
}

.header h1 {
  margin: 0 0 0.25rem;
  font-size: 1.75rem;
  font-weight: 700;
}

.header p {
  margin: 0;
  color: var(--app-text-muted);
}

.header-actions {
  display: flex;
  flex-wrap: wrap;
  align-items: center;
  gap: 0.75rem;
}
</style>

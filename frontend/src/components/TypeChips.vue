<template>
  <!-- Shortcuts for common item types; any other type can still be typed in the field above -->
  <div role="group" aria-label="Common types" class="type-chips">
    <button
      v-for="chip in chips"
      :key="chip.label"
      type="button"
      class="type-chip"
      :class="{ active: chip.active }"
      :style="chip.style"
      :aria-pressed="chip.active"
      @click="model = chip.label"
    >
      {{ chip.label }}
    </button>
  </div>
</template>

<script setup lang="ts">
// *********** Load Libraries ************
import { computed } from 'vue'
import { SUGGESTED_TYPES, getCategoryColor, isSameCategory } from '@/helpers/categoryHelpers'

// *********** Model *********************
// The item type being typed; clicking a chip fills it in
const model = defineModel<string | null>()

// *********** Computed Variables ********
// Each chip in its category's colors; outlined in that color when it matches the typed type
const chips = computed(() =>
  SUGGESTED_TYPES.map((label) => {
    const active = isSameCategory(model.value, label)
    const { background, color } = getCategoryColor(label, 'custom')
    return { label, active, style: active ? { background, color, borderColor: color } : undefined }
  }),
)
</script>

<style scoped>
.type-chips {
  display: flex;
  flex-wrap: wrap;
  gap: 0.5rem;
  margin-top: 0.25rem;
}

.type-chip {
  min-height: 2rem;
  padding: 0 0.75rem;
  border: 1px solid var(--app-border);
  border-radius: 999px;
  background: var(--app-surface);
  color: var(--app-text-body);
  font: inherit;
  font-size: 0.8125rem;
  font-weight: 600;
  cursor: pointer;
}

.type-chip:hover:not(.active) {
  background: var(--app-surface-muted);
  border-color: var(--app-border-strong);
}

.type-chip:focus-visible {
  outline: 2px solid var(--p-primary-color);
  outline-offset: 2px;
}
</style>

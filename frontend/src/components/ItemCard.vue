<template>
  <article
    class="item-card"
    :class="{ 'reveal-actions': revealActions, 'hover-lift': !still }"
    :style="{ '--item-tint': typeColor.color }"
  >
    <div class="item-card-body">
      <span v-if="typeLabel" class="item-type" :style="typeColor">{{ typeLabel }}</span>
      <h3 class="item-name">{{ item.name }}</h3>
      <p v-if="item.description" class="item-description">{{ item.description }}</p>
    </div>
    <footer class="item-card-footer">
      <span class="item-source">{{ sourceLabel }}</span>
      <!-- Buttons for this item (edit, delete, save...) go here -->
      <div class="item-actions">
        <slot name="actions" />
      </div>
    </footer>
  </article>
</template>

<script setup lang="ts">
// *********** Load Libraries ************
import { computed } from 'vue'
import type { ItemCardData, ItemSource } from '@/types/item'
import { formatCategory, getCategoryColor } from '@/helpers/categoryHelpers'

// *********** Props *********************
const props = defineProps<{
  item: ItemCardData
  revealActions?: boolean // hide the action buttons until the card is hovered or focused
  still?: boolean // turn off the hover lift and glow (e.g. the Create page's preview)
}>()

// *********** Variables *****************
const SOURCE_LABELS: Record<ItemSource, string> = {
  official: 'Official',
  classic: 'Generated', // stored as "classic": the name from when there was also a Live AI mode
  ai: 'AI generated',
  custom: 'Custom',
}

// *********** Computed Variables ********
// Types from the SRD come in as slugs like "adventuring-gear"
const typeLabel = computed(() => formatCategory(props.item.item_type ?? ''))
const typeColor = computed(() => getCategoryColor(props.item.item_type, props.item.source))
const sourceLabel = computed(() => SOURCE_LABELS[props.item.source] ?? props.item.source)
</script>

<style scoped>
.item-card {
  display: flex;
  flex-direction: column;
  background: var(--app-surface);
  border: 1px solid var(--app-border);
  border-radius: 12px;
  box-shadow: 0 1px 2px rgba(15, 23, 42, 0.04);
}

.item-card-body {
  display: flex;
  flex-direction: column;
  gap: 0.375rem;
  flex-grow: 1;
  padding: 1.25rem 1.25rem 1rem;
}

.item-type {
  align-self: flex-start; /* shrink the pill to fit its text */
  margin-bottom: 0.25rem;
  padding: 0.25rem 0.625rem;
  border-radius: 999px;
  font-size: 0.75rem;
  font-weight: 600;
  /* color and background come from getCategoryColor() */
}

.item-name {
  margin: 0 0 0.375rem;
  font-size: 1.125rem;
  font-weight: 700;
  line-height: 1.3;
  color: var(--app-text);
}

.item-description {
  margin: 0;
  font-size: 0.875rem;
  line-height: 1.55;
  color: var(--app-text-body);
  white-space: pre-line; /* keep line breaks typed into the description */
}

.item-card-footer {
  display: flex;
  align-items: center;
  justify-content: space-between;
  min-height: 2.75rem;
  padding: 0.375rem 0.75rem 0.375rem 1.25rem;
  border-top: 1px solid var(--app-surface-sunken);
}

.item-source {
  font-size: 0.75rem;
  color: var(--app-text-muted);
}

.item-actions {
  display: flex;
  align-items: center;
  gap: 0.25rem;
}

/* Buttons that only appear on hover, or when tabbing into the card */
.item-card.reveal-actions .item-actions {
  opacity: 0;
  transition: opacity 0.15s ease;
}

.item-card.reveal-actions:hover .item-actions,
.item-card.reveal-actions:focus-within .item-actions {
  opacity: 1;
}

/* Touch screens can't hover, so always show them there */
@media (hover: none) {
  .item-card.reveal-actions .item-actions {
    opacity: 1;
  }
}

@media (prefers-reduced-motion: reduce) {
  .item-card.reveal-actions .item-actions {
    transition: none;
  }
}

/* Hover lift: on hover the card slowly rises and glows in its type's color,
   then stays still so it's easy to read. Moving away lowers it back down. */
.item-card.hover-lift {
  transition:
    transform 0.7s cubic-bezier(0.22, 1, 0.36, 1),
    box-shadow 0.7s ease,
    border-color 0.7s ease;
}

.item-card.hover-lift:hover,
.item-card.hover-lift:focus-within {
  transform: translateY(-6px);
  border-color: color-mix(in srgb, var(--item-tint) 45%, var(--app-border));
  box-shadow: 0 16px 32px color-mix(in srgb, var(--item-tint) 20%, transparent);
}

/* No movement for people who turn motion off; they still get the glow */
@media (prefers-reduced-motion: reduce) {
  .item-card.hover-lift:hover,
  .item-card.hover-lift:focus-within {
    transform: none;
  }
}
</style>

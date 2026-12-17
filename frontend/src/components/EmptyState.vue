<template>
  <!-- A dashed panel shown where a list would be when there is nothing to list -->
  <section class="empty-state" :aria-labelledby="titleId">
    <!-- Optional faded content behind the icon, e.g. placeholder cards -->
    <div v-if="$slots.backdrop" class="empty-state-backdrop" aria-hidden="true">
      <slot name="backdrop" />
    </div>

    <div class="empty-state-content" :class="{ 'over-backdrop': $slots.backdrop }">
      <div v-if="$slots.icon" class="empty-state-icon" aria-hidden="true">
        <slot name="icon" />
      </div>
      <h2 :id="titleId">{{ title }}</h2>
      <p v-if="$slots.default"><slot /></p>
      <div v-if="$slots.actions" class="empty-state-actions">
        <slot name="actions" />
      </div>
      <div v-if="$slots.footer" class="empty-state-footer">
        <slot name="footer" />
      </div>
    </div>
  </section>
</template>

<script setup lang="ts">
// *********** Load Libraries ************
import { useId } from 'vue'

// *********** Props *********************
defineProps<{
  title: string
}>()

// *********** Variables *****************
const titleId = useId()
</script>

<style scoped>
.empty-state {
  position: relative;
  overflow: hidden;
  padding: 3rem 2rem 2.5rem;
  border: 1.5px dashed var(--app-border-strong);
  border-radius: 16px;
  background: var(--app-surface-muted);
}

.empty-state-backdrop {
  opacity: 0.55;
}

.empty-state-content {
  position: relative;
  display: flex;
  flex-direction: column;
  align-items: center;
  text-align: center;
}

/* Pull the icon up so it sits over the bottom of the backdrop */
.empty-state-content.over-backdrop {
  margin-top: -4rem;
}

.empty-state-icon {
  display: flex;
  align-items: center;
  justify-content: center;
  margin-bottom: 1.25rem;
}

h2 {
  margin: 0 0 0.5rem;
  font-size: 1.375rem;
  font-weight: 700;
  color: var(--app-text);
}

p {
  margin: 0;
  max-width: 30rem;
  color: var(--app-text-muted);
  line-height: 1.55;
}

.empty-state-actions {
  display: flex;
  flex-wrap: wrap;
  justify-content: center;
  gap: 0.625rem;
  margin-top: 1.5rem;
}

.empty-state-footer {
  display: flex;
  flex-wrap: wrap;
  justify-content: center;
  gap: 0.75rem;
  margin-top: 1.75rem;
}
</style>

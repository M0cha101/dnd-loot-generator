<template>
  <div class="browse-page">
    <div class="browse-header">
      <div class="browse-heading">
        <h1>Browse items</h1>
        <p>Every item in the library. Search by name, or narrow it down by category.</p>
      </div>
      <IconField class="search">
        <InputIcon class="pi pi-search" />
        <InputText v-model="query" type="search" placeholder="Search items…" aria-label="Search items" fluid />
      </IconField>
    </div>

    <!-- Placeholders shaped like the chips and cards until the library has loaded -->
    <template v-if="loading">
      <div class="category-chips" aria-hidden="true">
        <Skeleton v-for="w in chipSkeletonWidths" :key="w" :width="w" height="2.5rem" borderRadius="999px" />
      </div>
      <Skeleton width="12rem" height="1.25rem" />
      <div class="item-grid" aria-busy="true" aria-label="Loading items">
        <div v-for="n in 12" :key="n" class="card-skeleton">
          <div class="card-skeleton-body">
            <Skeleton width="6rem" height="1.5rem" borderRadius="999px" />
            <Skeleton width="70%" height="1.375rem" />
          </div>
          <div class="card-skeleton-footer">
            <Skeleton width="3.5rem" height="0.875rem" />
            <Skeleton width="4rem" height="1.75rem" />
          </div>
        </div>
      </div>
    </template>

    <div v-else role="group" aria-label="Categories" class="category-chips">
      <button
        v-for="cat in categories"
        :key="cat.value"
        type="button"
        class="chip"
        :class="{ active: cat.value === selectedCategory }"
        :aria-pressed="cat.value === selectedCategory"
        @click="selectedCategory = cat.value"
      >
        {{ cat.label }}
        <span class="chip-count">{{ cat.count }}</span>
      </button>
    </div>

    <template v-if="!loading">
      <p class="summary">{{ summary }}</p>
      <div v-if="shownItems.length" class="item-grid">
        <ItemCard v-for="item in shownItems" :key="item.id" :item="toCardData(item)">
          <template #actions>
            <Button
              label="Save"
              icon="pi pi-save"
              size="small"
              variant="text"
              @click="savePopover.open($event, toCardData(item))"
            />
          </template>
        </ItemCard>
      </div>

      <!-- Nothing matches the search and category -->
      <EmptyState v-else-if="isFiltered" title="No items match">
        <template #icon><i class="pi pi-search empty-icon" /></template>
        Try a shorter search, or look in all categories.
        <template #actions>
          <Button label="Clear filters" icon="pi pi-filter-slash" severity="secondary" outlined @click="clearFilters" />
        </template>
      </EmptyState>

      <!-- The library came back empty (usually it failed to load) -->
      <EmptyState v-else title="The library is empty">
        <template #icon><i class="pi pi-book empty-icon" /></template>
        No items could be loaded. Check that the server is running, then try again.
        <template #actions>
          <Button label="Try again" icon="pi pi-refresh" @click="loadItems(true)" />
        </template>
      </EmptyState>
    </template>

    <SaveToFoldersPopover ref="savePopover" />
  </div>
</template>

<script setup lang="ts">
// *********** Load Libraries ************
import { ref, computed, onMounted } from 'vue'
import type { BaseItem } from '@/types/baseItem'
import type { ItemCardData } from '@/types/item'

// *********** Load Stores ***************
import { useLibraryStore } from '@/stores/libraryStore'
import { formatCategory } from '@/helpers/categoryHelpers'

// *********** Load Components ***********
import Button from 'primevue/button'
import IconField from 'primevue/iconfield'
import InputIcon from 'primevue/inputicon'
import InputText from 'primevue/inputtext'
import Skeleton from 'primevue/skeleton'
import ItemCard from '@/components/ItemCard.vue'
import EmptyState from '@/components/EmptyState.vue'
import SaveToFoldersPopover from '@/components/SaveToFoldersPopover.vue'

// *********** Variables *****************
const ALL = 'all' // The "All" chip's value
const library = useLibraryStore() // fetched once, then reused on every visit
const query = ref('') // Text typed into the search box
const selectedCategory = ref(ALL)
const savePopover = ref() // one shared "Save to…" popover for every card
const chipSkeletonWidths = ['4.5rem', '10rem', '6rem', '6rem', '7rem'] // roughly the real chips' widths

// *********** Computed Variables ********
// The whole library (small enough to filter in the browser)
const allItems = computed(() => library.items)
// Skeleton until the library is here; also on the very first paint, before load() starts
const loading = computed(() => library.status === 'idle' || library.status === 'loading')
const normalizedQuery = computed(() => query.value.trim().toLowerCase())

// Items matching the search, before the category filter (the chip counts use this)
const searchMatches = computed(() =>
  allItems.value.filter((item) => item.name.toLowerCase().includes(normalizedQuery.value)),
)

// One chip per category, counting items that match the current search
const categories = computed(() => {
  const counts = new Map<string, number>()
  for (const item of allItems.value) counts.set(item.category, 0)
  for (const item of searchMatches.value) counts.set(item.category, (counts.get(item.category) ?? 0) + 1)
  const chips = [...counts.entries()]
    .sort(([a], [b]) => a.localeCompare(b))
    .map(([value, count]) => ({ value, label: formatCategory(value), count }))
  return [{ value: ALL, label: 'All', count: searchMatches.value.length }, ...chips]
})

const shownItems = computed(() =>
  selectedCategory.value === ALL
    ? searchMatches.value
    : searchMatches.value.filter((item) => item.category === selectedCategory.value),
)

// e.g. "12 items in Weapons matching "sword""
const summary = computed(() => {
  const n = shownItems.value.length
  const where = selectedCategory.value === ALL ? 'all categories' : formatCategory(selectedCategory.value)
  const matching = normalizedQuery.value ? ` matching “${query.value.trim()}”` : ''
  return `${n} item${n === 1 ? '' : 's'} in ${where}${matching}`
})

// True when a search or a category chip is hiding some items
const isFiltered = computed(() => normalizedQuery.value !== '' || selectedCategory.value !== ALL)

// *********** Methods *******************
function clearFilters() {
  query.value = ''
  selectedCategory.value = ALL
}

// Shape a base item like a saved one so ItemCard can show it
function toCardData(item: BaseItem): ItemCardData {
  return { name: item.name, description: null, item_type: item.category, source: 'official' }
}

// Uses the cached library if it's already loaded. `force` fetches it again ("Try again").
async function loadItems(force = false) {
  try {
    await library.load(force)
  } catch (error) {
    console.error('Error loading items:', error)
  }
}

// *********** Lifecycle Hooks ***********
onMounted(() => loadItems())
</script>

<style scoped>
.browse-page {
  display: flex;
  flex-direction: column;
  gap: 1.25rem;
}

.browse-header {
  display: flex;
  flex-wrap: wrap;
  align-items: flex-end;
  justify-content: space-between;
  gap: 1rem;
}

.browse-heading h1 {
  margin: 0 0 0.25rem;
  font-size: 1.75rem;
  font-weight: 700;
}

.browse-heading p,
.summary {
  margin: 0;
  color: var(--app-text-muted);
}

.search {
  flex: 0 1 22.5rem;
  min-width: 15rem;
}

.category-chips {
  display: flex;
  flex-wrap: wrap;
  gap: 0.5rem;
}

.chip {
  display: flex;
  align-items: center;
  gap: 0.5rem;
  min-height: 2.5rem;
  padding: 0 0.875rem;
  border: 1px solid var(--app-border-strong);
  border-radius: 999px;
  background: var(--app-surface);
  color: var(--app-text-body);
  font: inherit;
  font-size: 0.875rem;
  font-weight: 500;
  cursor: pointer;
}

.chip:hover {
  border-color: var(--app-text-faint);
}

.chip.active {
  background: var(--p-primary-color);
  border-color: var(--p-primary-color);
  color: var(--p-primary-contrast-color);
}

.chip-count {
  padding: 0.0625rem 0.4375rem;
  border-radius: 999px;
  background: var(--app-surface-sunken);
  color: var(--app-text-muted);
  font-size: 0.75rem;
  font-weight: 600;
}

.chip.active .chip-count {
  background: color-mix(in srgb, var(--p-primary-contrast-color) 20%, transparent);
  color: var(--p-primary-contrast-color);
}

.card-skeleton {
  display: flex;
  flex-direction: column;
  background: var(--app-surface);
  border: 1px solid var(--app-border);
  border-radius: 12px;
}

.card-skeleton-body {
  display: flex;
  flex-direction: column;
  gap: 0.75rem;
  padding: 1.25rem 1.25rem 1.5rem;
}

.card-skeleton-footer {
  display: flex;
  align-items: center;
  justify-content: space-between;
  min-height: 2.75rem;
  padding: 0.375rem 1.25rem;
  border-top: 1px solid var(--app-surface-sunken);
}

.item-grid {
  display: grid;
  grid-template-columns: repeat(auto-fill, minmax(260px, 1fr));
  gap: 1rem;
}

.empty-icon {
  font-size: 2rem;
  color: var(--app-accent);
}
</style>

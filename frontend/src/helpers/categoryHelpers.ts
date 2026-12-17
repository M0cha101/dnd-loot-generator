// Helpers for item categories / types.
// Types come from two places: the SRD library's categories ("weapons", "adventuring-gear")
// and whatever someone types on the Create page ("Weapon", "Potion", "Ring of..."),
// so colors are matched by keyword rather than by exact name.

import type { ItemSource } from '@/types/item'

export type CategoryColor = {
  background: string
  color: string
}

// Each pair is a tint with a text color from the same hue (text contrast ≥ 4.5:1).
// The values live in theme.css, so they change with light and dark mode.
const cat = (hue: string): CategoryColor => ({
  background: `var(--cat-${hue}-bg)`,
  color: `var(--cat-${hue}-fg)`,
})

const COLORS = {
  slate: cat('slate'),
  green: cat('green'),
  amber: cat('amber'),
  teal: cat('teal'),
  purple: cat('purple'),
  pink: cat('pink'),
  indigo: cat('indigo'),
  red: cat('red'),
  cyan: cat('cyan'),
  blue: cat('blue'),
} satisfies Record<string, CategoryColor>

// The library's categories plus the Create page's suggested types.
// A custom type only gets a color if it is exactly one of these.
// Keys are normalized with normalizeCategory() below.
const CATEGORY_COLORS: Record<string, CategoryColor> = {
  weapon: COLORS.red,
  armor: COLORS.blue,
  'adventuring gear': COLORS.green,
  gear: COLORS.green,
  tool: COLORS.amber,
  potion: COLORS.teal,
  ring: COLORS.purple,
  wondrous: COLORS.pink,
  'wondrous item': COLORS.pink,
  scroll: COLORS.indigo,
  wand: COLORS.cyan,
}

// The quick-pick chips on the Create page. The type is still free text; these are shortcuts.
export const SUGGESTED_TYPES = ['Weapon', 'Armor', 'Gear', 'Tool', 'Potion', 'Ring', 'Wondrous', 'Scroll', 'Wand']

// True when two types are the same once case, plurals and dashes are ignored ("Potions" = "potion")
export function isSameCategory(a: string | null | undefined, b: string | null | undefined) {
  return normalizeCategory(a ?? '') === normalizeCategory(b ?? '')
}

// For non-custom items (e.g. AI generated later), a looser match on keywords.
// First match wins, so put more specific keywords before general ones
const KEYWORD_COLORS: [keywords: string[], color: CategoryColor][] = [
  [['weapon', 'sword', 'axe', 'bow', 'dagger', 'mace', 'spear', 'hammer'], COLORS.red],
  [['armor', 'armour', 'shield', 'helm'], COLORS.blue],
  [['gear', 'pack', 'kit'], COLORS.green],
  [['tool', 'instrument'], COLORS.amber],
  [['potion', 'elixir', 'draught', 'oil'], COLORS.teal],
  [['ring', 'amulet', 'necklace'], COLORS.purple],
  [['wondrous', 'cloak', 'boots', 'gloves'], COLORS.pink],
  [['scroll', 'book', 'tome', 'map'], COLORS.indigo],
  [['wand', 'staff', 'rod'], COLORS.cyan],
]

// Grey for custom types that aren't an existing category, and for anything without a match
const NEUTRAL_COLOR = COLORS.slate

// "adventuring-gear" → "Adventuring Gear"
export function formatCategory(category: string) {
  return category.replace(/-/g, ' ').replace(/\b\w/g, (c) => c.toUpperCase())
}

// "Adventuring-Gear" → "adventuring gear", "Weapons" → "weapon", "Armour" → "armor"
function normalizeCategory(category: string) {
  return category
    .toLowerCase()
    .replace(/[-_]+/g, ' ')
    .replace(/\s+/g, ' ')
    .trim()
    .replace(/([^su])s$/, '$1') // singular, so "Weapon" and "weapons" match (but not "Wondrous" or "Glass")
    .replace(/^armour$/, 'armor')
}

// Tag colors for a category or type, e.g. "weapons" is red.
// Custom items (typed in on the Create page) only get a color when their type is an existing
// category ("Weapon", "tools", "Adventuring Gear"); any other custom type is grey.
export function getCategoryColor(
  category: string | null | undefined,
  source?: ItemSource,
): CategoryColor {
  const exact = CATEGORY_COLORS[normalizeCategory(category ?? '')]
  if (exact) return exact
  if (source === 'custom') return NEUTRAL_COLOR

  const lower = (category ?? '').toLowerCase()
  const match = KEYWORD_COLORS.find(([keywords]) => keywords.some((k) => lower.includes(k)))
  return match ? match[1] : NEUTRAL_COLOR
}

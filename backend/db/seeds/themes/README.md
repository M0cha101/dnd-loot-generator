# Themes

One file per theme (`silly.yml`, `fire.yml`, ...). `bin/rails db:seed` loads every `.yml` file in
this folder.

Each generated item gets one **effect** (what the item does) from a theme, and the effect also
**names** the item: its prefix goes before the item's name and its suffix goes after it.

When an effect has both, each roll usually uses just one of them, half and half: *Prop Shortsword*
or *Shortsword of Theatrics*. Now and then (15% of the time, `Effect::BOTH_CHANCE`) it uses both:
*Prop Shortsword of Theatrics*. An effect with only one always uses that one, so leave the other
blank if an effect should always be named one way.

## Format

```yaml
Silly:
  effects:
    blade:
      - text: "The blade retracts into the handle on every hit like a stage prop"
        prefix: "Prop"            # "Prop Shortsword"
        suffix: "of Theatrics"    # optional: "Shortsword of Theatrics", or now and then both
```

- The top-level key is the theme's name, as it's stored in the database.
- `text` is required, and so is at least one of `prefix` or `suffix` (leave the other blank or out).
  One sentence per effect; the ending period is optional. Quote every text.
- Keep prefixes to describing words: possessives like "Gambler's" read oddly before names like
  "Tinker's Tools".
- Every theme file lists all the allowed keys in the order below, with `[]` for keys that have no
  effects yet. (A missing key or a key with nothing after it also means "no effects".)

## Allowed keys under `effects`

An item can get an effect from `any`, from its category's key, or from its subcategory's key.

| Key | Category key | Subcategory keys |
|---|---|---|
| `any` | every item | |
| | `weapon` | `reach`, `thrown`, `heavy`, `ranged`, `blade`, `blunt` |
| | `armor` | `light_armor`, `medium_armor`, `heavy_armor`, `shield` |
| | `tool` | `artisan`, `instrument`, `game`, `kit` |
| | `gear` (Adventuring Gear) | `light`, `container`, `focus`, `clothing`, `climbing`, `trap`, `camping`, `utility` |

For example, a Torch can get `any`, `gear` or `light` effects; a Longsword `any`, `weapon` or `blade`.

The subcategory keys come from [`../subcategories.yml`](../subcategories.yml): add one there and it
works here too. Any other key stops `db:seed` with an error.

## How effects are picked

A theme with no effect for an item is skipped for that item, and an item no theme has an effect
for is left out of rolls. Themes and effects are both picked least recently used first, so repeats
are rare.

## Applying changes

Re-run `bin/rails db:seed` after editing. The database is made to match all the files combined:

- new effects are added, and changed prefixes/suffixes are updated
- reworded or removed effects are deleted
- deleting a theme's file deletes that theme

`db:seed` checks every file first and lists every problem with its file name (unknown keys, a
missing text, an effect with no prefix or suffix). It changes no themes or effects until they're
all fixed.

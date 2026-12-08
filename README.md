# Loot Generator

A loot management tool for D&D Dungeon Masters. Browse official items, write your own, and organize everything into folders for session prep. Not finding the right item? Generate something new, like a *Ladder of Infinity* or a *Spoon of Mild Regret*.

> 🚧 Work in progress. This is a personal project for learning Ruby on Rails, Vue, and working with external APIs. It starts as a single-user tool for my own session prep, with room to grow into a multi-user app later.

## How It Works

1. Open the app and your folders (**Scrolls**, **Weapons**, **Funny**, etc.) are in the sidebar on the left.
2. Search and browse official magic items and equipment from the [D&D 5e API](https://5e-bits.github.io/docs/).
3. Save any item into a folder.
4. Not liking anything you see? Click **Generate Random Loot** to get a few new options.
5. Save the ones you like. Everything lives together in your folders, whether it's official, generated, or written by hand.

### Generation modes

The user picks how loot is generated with a toggle next to the Generate button:

- **Classic (no AI):** combines a real SRD item with a hand-written quirk and history. Instant, free, and every word is either open-licensed or written by me.
- **Live AI:** an AI invents brand-new items on the spot from mixed-and-matched prompts. Wilder, but slower and limited per day.
- **Automatic fallback:** if Live AI can't be used (daily limit reached, service down, too slow), the app uses Classic instead and lets the user know, so generating never breaks.

### How Classic generation works

Each item is built from whole sentences, not stitched-together adjectives, so it reads naturally:

| Piece | Source | Example |
|---|---|---|
| **Base item** | Real SRD item (seeded from the 5e API) | Ladder (10 ft.) |
| **Quirk** | Hand-written | It hums softly whenever someone nearby is lying. |
| **History** *(optional)* | Hand-written | Taken from a goblin who swore it was cursed. |

> **Ladder (10 ft.)** — *It hums softly whenever someone nearby is lying. Taken from a goblin who swore it was cursed.*

A few hundred hand-written sentences produce hundreds of thousands of combinations. Quirks and histories go on a short cooldown after being used so the same ones don't keep showing up.

### Where saved loot comes from

| Source | How it gets in |
|---|---|
| **Official** | Searched from the D&D 5e API and saved |
| **Classic** | Generated from SRD base items + hand-written quirks and histories |
| **AI** | Invented live by an AI |
| **Custom** | Written by hand |

Saving makes a copy of the item, so it can be freely edited without affecting anything else.

## Data Model

| Table | Purpose | Key columns |
|---|---|---|
| `folders` | Folders in the sidebar | `name` |
| `items` | Saved loot | `folder_id`, `name`, `description`, `rarity`, `item_type`, `source`, `srd_index` (optional) |
| `base_items` | SRD items used for Classic generation, seeded once from the 5e API | `name`, `category`, `srd_index` |
| `quirks` | Hand-written quirks | `text`, `tone`, `last_used_at` |
| `histories` | Hand-written backstories | `text`, `last_used_at` |

## Planned Features

### MVP
- [ ] Sidebar with folders
- [ ] Create, rename, and delete folders
- [ ] Search and browse official items from the D&D 5e API
- [ ] Save items into folders
- [ ] View, edit, and delete saved items
- [ ] Create custom items by hand
- [ ] Deploy it so it's always one click away

### Next
- [ ] Seed `base_items` from the 5e API (`bin/rails base_items:seed`)
- [ ] Write starter lists of quirks and histories (seeded from a file)
- [ ] Generate Random Loot button with a loading state (Classic mode)
- [ ] Cooldown so recently used quirks and histories don't repeat
- [ ] Live AI generation using prepared prompts
- [ ] Classic / Live AI toggle
- [ ] Automatic fallback to Classic when AI is unavailable
- [ ] Daily usage limit on AI generations, with a visible "generations left today" counter
- [ ] Generation options (item category, tone)
- [ ] Add new quirks and histories from inside the app
- [ ] Simple password protection

### Future: Scaling to Other Users

The app starts as a personal tool, but it's designed so it could grow. The main challenge is AI cost and rate limits, since every user would share the same API quota. Ideas for handling that:

- [ ] **User accounts** so saved items and folders belong to each user
- [ ] **Per-user AI limits** (e.g. a set number of Live AI generations per day)
- [ ] **Per-user cooldowns** so one user's rolls don't affect another's
- [ ] **Bring your own API key** for users who want more AI generations (stored encrypted, never sent back to the browser)
- [ ] **Classic mode for everyone**, which costs nothing per click at any scale

## Architecture

```
Vue (browser)  →  Rails API  →  D&D 5e API    (official items, base item seeding)
                      │      →  AI API        (Live AI mode)
                      ↓
                   Postgres     (folders, saved items, base items, quirks, histories)
```

- **Browsing and generating** return items to the browser. Nothing is saved yet.
- **Saving** copies the item into a folder in the database, tagged with where it came from.
- The frontend only talks to the Rails API, so API keys stay on the server.
- AI calls live behind a single generator class, so the AI provider can be swapped without touching the rest of the app.

## Tech Stack

- **Backend:** Ruby on Rails (API mode), PostgreSQL
- **Frontend:** Vue 3, TypeScript
- **External APIs:** D&D 5e API, AI text generation API

## Project Structure

```
loot-generator/
├── backend/    # Rails API
└── frontend/   # Vue app
```

## Goals

- Practice calling external APIs: starting simple with the 5e API, then handling secrets, slow responses, failures, and usage limits with an AI API
- Get comfortable with Rails models, associations, and CRUD endpoints
- Build a clean Vue frontend that talks to my own API
- End up with a tool I actually use when prepping sessions

## Attribution

This work includes material from the System Reference Document 5.1 ("SRD 5.1") by Wizards of the Coast LLC, available at https://dnd.wizards.com/resources/systems-reference-document. The SRD 5.1 is licensed under the Creative Commons Attribution 4.0 International License, available at https://creativecommons.org/licenses/by/4.0/legalcode.
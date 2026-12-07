# Loot Generator

A loot management tool for D&D Dungeon Masters. Browse official items, invent your own, and organize everything into folders for session prep. Not finding the right item? Generate something brand new, like a *Ladder of Infinity* or a *Spoon of Mild Regret*.

> 🚧 Work in progress. This is a personal project for learning Ruby on Rails, Vue, and working with external APIs. It starts as a single-user tool for my own session prep, with room to grow into a multi-user app later.

## How It Works

1. Open the app and your folders (**Scrolls**, **Weapons**, **Funny**, etc.) are in the sidebar on the left.
2. Search and browse official magic items and equipment from the [D&D 5e API](https://5e-bits.github.io/docs/).
3. Save any item into a folder.
4. Not liking anything you see? Click **Generate Random Loot** to get a few brand-new, made-up options.
5. Save the ones you like. Everything lives together in your folders, whether it's official or invented.

### Where the loot comes from

| Source | How it gets in |
|---|---|
| **Official** | Searched from the D&D 5e API and saved |
| **AI** | Invented by an AI using prepared prompts (item type, tone, theme, etc.) |
| **Tables** | Built from hand-written random tables (names, materials, quirks, effects) |
| **Custom** | Written by hand |

### Generation modes

- **AI mode (default):** the AI invents items from mixed-and-matched prompts so results stay varied and weird.
- **AI toggle:** switch AI off to use only the random tables.
- **Automatic fallback:** if the AI can't be used (daily limit reached, service down, etc.), the app switches to the tables so generating never breaks.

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
- [ ] Generate Random Loot button with a loading state
- [ ] Generate items from random tables
- [ ] AI-generated items using prepared prompts
- [ ] AI toggle (AI or tables only)
- [ ] Automatic fallback to tables when AI is unavailable
- [ ] Daily usage limit on AI generations, with a visible "generations left today" counter
- [ ] Generation options (item type, rarity, tone)
- [ ] Simple password protection

### Future: Scaling to Other Users

The app starts as a personal tool, but it's designed so it could grow. The main challenge is AI cost and rate limits, since every user would share the same API quota. Ideas for handling that:

- [ ] **Pre-generated loot pool:** a background job asks the AI for items in bulk ahead of time and stores them. Clicking Generate pulls unseen items from the pool instantly, and the job refills it when it runs low.
- [ ] **User accounts** so saved items and folders belong to each user
- [ ] **Per-user AI limits** (e.g. a set number of fresh AI generations per day)
- [ ] **Bring your own API key** for users who want more AI generations (stored encrypted, never sent back to the browser)
- [ ] **Tables-only mode** for anonymous users, which costs nothing at any scale

## Architecture

```
Vue (browser)  →  Rails API  →  D&D 5e API    (official items)
                      │      →  AI API        (invented items)
                      ├──→  Random tables     (fallback / tables-only mode)
                      ↓
                   Postgres     (folders and saved items)
```

- **Browsing and generating** return items to the browser. Nothing is saved yet.
- **Saving** writes the item into a folder in the database, tagged with where it came from.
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
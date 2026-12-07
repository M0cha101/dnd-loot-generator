# Loot Generator

A loot management tool for D&D Dungeon Masters. Browse official items, invent your own, and organize everything into folders for session prep. Not finding the right item? Generate something brand new, like a *Ladder of Infinity* or a *Spoon of Mild Regret*.

> 🚧 Work in progress. This is a personal project for learning Ruby on Rails, Vue, and working with external APIs.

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
- [ ] Usage limit on AI generations
- [ ] Generation options (item type, rarity, tone)
- [ ] Simple password protection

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
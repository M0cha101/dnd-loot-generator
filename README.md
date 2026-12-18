# Loot Generator

A loot tool for D&D Dungeon Masters. Generate one-of-a-kind items, browse the official equipment library, write your own, and keep the good ones in folders for session prep. Need something odd for the goblin's pocket? Roll up a *Weeping Lantern of Lost Hope* that feels cold even in sunlight, or a sword that hums a marching tune before a fight.

> 🚧 Work in progress. This is a personal project for learning Ruby on Rails, Vue, and working with external APIs.

## Features

### Accounts
- Sign up with an email and password, or log in. The whole app sits behind the login.
- Each person has their own folders and saved items, and nobody else can see or change them.
- The profile menu in the header shows who you're signed in as and holds **Send feedback**, a **Dark mode** switch, and **Log out**.

### Generate
- One click rolls **eight new items** at once.
- Each item is a real piece of gear from the SRD with a **theme** on top: the theme supplies the title words, a quirk, and a short history, so everything on one item fits together.

  > **Weeping Lantern of Lost Hope**: *Feels cold even in sunlight. Was left on a grave every winter for forty years.*

- Nothing is saved until you pick a folder. The last roll stays on the page while you look around the rest of the app.

### Browse
- The full library of SRD equipment (weapons, armor, tools, adventuring gear and more), searchable by name and filterable by category.
- Save anything straight into one or more folders.

### Create
- Write your own item (name, type, description) with a live preview of how its card will look.
- Save it to one or more folders.

### Saved
- Your folders in a sidebar: create, rename, and delete them.
- Open a folder to see its items, then edit or delete any of them.
- Every card shows where the item came from: **Official**, **Generated**, or **Custom**.

### Also
- Light and dark mode, remembered between visits.
- A **Support me** link to Ko-fi in the header.

## How generation works

Every generated item is built from whole, hand-written sentences, not stitched-together adjectives, so it reads naturally:

| Piece | Source | Example |
|---|---|---|
| **Base item** | Real SRD item, imported from the [D&D 5e API](https://5e-bits.github.io/docs/) | Lantern |
| **Title words** | Hand-written, from the item's theme | *Weeping* … *of Lost Hope* |
| **Quirk** | Hand-written, from the item's theme | Feels cold even in sunlight. |
| **History** | Hand-written, from the item's theme | Was left on a grave every winter for forty years. |

- **Themes** (Silly, Mournful, Fire, and more) live in [`backend/db/seeds/themes.yml`](backend/db/seeds/themes.yml). Add or edit one there and re-run `bin/rails db:seed`.
- **Categories are weighted** so the big ones don't crowd out the rest (half the library is adventuring gear).
- **Least recently used first:** themes, title words, quirks and histories that were used recently go to the back of the line, so repeats are rare.

### AI generation (switched off)

The app can also have an AI (Google Gemini) invent brand-new items. The code is still in the repo, but it's **switched off**: every request makes regular generated loot, the AI is never called, and the Classic / Live AI picker is hidden.

To turn it back on:
1. Add a Gemini key with `bin/rails credentials:edit` (`gemini: api_key: ...`).
2. Start Rails with `AI_ENABLED=true`.
3. Set `VITE_AI_ENABLED=true` in `frontend/.env.development`.

If the AI fails (quota, timeout, service down), the app falls back to regular loot and says so, so generating never breaks.

## Data Model

| Table | Purpose | Key columns |
|---|---|---|
| `users` | Accounts | `email` (unique), `password_digest` (bcrypt hash) |
| `folders` | A user's folders | `user_id`, `name` (unique per user), `position` |
| `items` | Saved loot | `folder_id`, `name`, `description`, `item_type`, `source` (`official`, `classic`, `ai`, `custom`) |
| `base_items` | The SRD equipment library, used by Browse and Generate | `name`, `category`, `srd_index` |
| `themes` | Moods for generated items | `name`, `last_used_at` |
| `title_parts` | A theme's title words | `theme_id`, `kind` (`prefix` or `suffix`), `text`, `last_used_at` |
| `quirks` | A theme's quirks | `theme_id`, `text`, `last_used_at` |
| `histories` | A theme's backstories | `theme_id`, `text`, `last_used_at` |

Saving makes a copy of an item, so it can be edited freely without affecting anything else. Generated items are stored with the source `classic`, from when there were two generation modes; the app shows them as **Generated**.

## Architecture

```
Vue (browser)  →  Rails API  →  D&D 5e API   (seeding the base item library)
                      │      →  Gemini API   (AI generation, switched off)
                      ↓
                   Postgres    (users, folders, items, base items, themes)
```

- The frontend only talks to the Rails API, so API keys stay on the server.
- **Logging in** uses Rails' encrypted session cookie. It's `HttpOnly`, so page scripts can't read it, and every request after login sends it automatically.
- Every folder and item lookup goes through the logged-in user (`current_user.folders`), so someone else's folder or item simply comes back as "not found".
- **Generating and browsing** return items to the browser without saving anything. **Saving** copies an item into a folder.

## Tech Stack

- **Backend:** Ruby on Rails 7.2 (API mode), PostgreSQL, bcrypt
- **Frontend:** Vue 3, TypeScript, Vite, Pinia, Vue Router, PrimeVue
- **External APIs:** D&D 5e API, Google Gemini (optional)

## Running it locally

You'll need Ruby 3.3, Node 22.18+ (or 24.12+), and PostgreSQL.

```sh
# Backend: http://localhost:3000
cd backend
bundle install
bin/rails db:prepare   # creates the database and runs migrations
bin/rails db:seed      # imports the SRD library from the 5e API and loads the themes
bin/rails server

# Frontend: http://localhost:5173
cd frontend
npm install
npm run dev
```

Open http://localhost:5173 and create an account.

Running the tests:

```sh
cd backend && bin/rails test
cd frontend && npm run type-check && npm run lint
```

## Project Structure

```
loot-generator/
├── backend/                  # Rails API
│   ├── app/controllers/      # sessions, users, folders, items, base items, generate
│   ├── app/services/         # loot generators, the 5e API importer, the Gemini client
│   └── db/seeds/themes.yml   # every theme's title words, quirks and histories
└── frontend/                 # Vue app
    ├── src/pages/            # Login, Generate, Browse, Create, Saved
    ├── src/stores/           # Pinia stores (auth, folders, generate, library)
    ├── src/services/         # API calls (all through apiFetch in api.ts)
    └── src/config.ts         # switches: AI on/off, Ko-fi and feedback links
```

## What's next

- [ ] Deploy it so it's always one click away
- [ ] Rate limits on login and sign-up
- [ ] Password reset, and changing your email or password
- [ ] Generation options (category, theme)
- [ ] Add new themes, quirks and histories from inside the app
- [ ] A demo video on the login page

## Goals

- Practice calling external APIs: starting simple with the 5e API, then handling secrets, slow responses, failures, and usage limits with an AI API
- Get comfortable with Rails models, associations, authentication, and CRUD endpoints
- Build a clean Vue frontend that talks to my own API
- End up with a tool I actually use when prepping sessions

## Attribution

This work includes material from the System Reference Document 5.1 ("SRD 5.1") by Wizards of the Coast LLC, available at https://dnd.wizards.com/resources/systems-reference-document. The SRD 5.1 is licensed under the Creative Commons Attribution 4.0 International License, available at https://creativecommons.org/licenses/by/4.0/legalcode.

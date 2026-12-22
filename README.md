# Loot Generator

A loot tool for D&D Dungeon Masters. Generate one-of-a-kind items, browse the official equipment library, write your own, and keep the good ones in folders for session prep. Need something odd for the goblin's pocket? Roll up a *Weeping Lantern of Lost Hope* that feels cold even in sunlight, or a sword that hums a marching tune before a fight.

**Try it: [loot-generator-app-750ed32a4613.herokuapp.com](https://loot-generator-app-750ed32a4613.herokuapp.com/)** (free; just create an account)

<img src="docs/screenshots/generate.png" alt="The Generate page showing eight generated items, each with a category, a themed name and an effect" width="800">

## Features

### Accounts
- The login page shows what the app does before you sign up: a short pitch, a video tour, and how it works in three steps.
- Sign up with an email and password, or log in. The whole app sits behind the login.
- Logins and sign-ups are rate limited, and a login ends after two weeks without use.
- Each person has their own folders and saved items, and nobody else can see or change them.
- The profile menu in the header shows who you're signed in as and holds **Send feedback**, a **Dark mode** switch, and **Log out**.

<img src="docs/screenshots/login.png" alt="The login page: a pitch, a video tour beside the login card, and three How it works steps" width="800">

<img src="docs/screenshots/profile-menu.png" alt="The open profile menu: signed in as demo@example.com, Send feedback, a Dark mode switch, and Log out" width="420">

### Generate
- One click rolls **eight new items** at once.
- Each item is a real piece of gear from the SRD with a **theme** on top: the theme supplies one **effect** (what the item does), and the effect names the item, so the name always matches what it does: *Prop Shortsword*.
- Effects are written for the kind of item they go on, so a torch gets a torch's effect and a sword gets a weapon's.

- Nothing is saved until you pick a folder. The last roll stays on the page while you look around the rest of the app.

### Browse
- The full library of SRD equipment (weapons, armor, tools, adventuring gear and more), searchable by name and filterable by category.
- Save anything straight into one or more folders.

<img src="docs/screenshots/browse.png" alt="The Browse page: category filters with counts, a search box, and a grid of SRD items" width="800">

### Create
- Write your own item (name, type, description) with a live preview of how its card will look.
- Save it to one or more folders.

<img src="docs/screenshots/create.png" alt="The Create page: name, type and description fields beside a live preview card" width="800">

### Saved
- Your folders in a sidebar: create, rename, and delete them.
- Open a folder to see its items, then edit or delete any of them.
- Every card shows where the item came from: **Official**, **Generated**, or **Custom**.

<img src="docs/screenshots/saved.png" alt="The Saved page: a folder sidebar and the open folder with its saved items" width="800">

### Also
- Light and dark mode, remembered between visits.

- A **Support me** link to Ko-fi in the header.

<img src="docs/screenshots/generate-dark.png" alt="The Generate page in dark mode, before the first roll, with the empty chest" width="800">

## How generation works

Every generated item is built from whole, hand-written sentences, not stitched-together adjectives, so it reads naturally:

| Piece | Source | Example |
|---|---|---|
| **Base item** | Real SRD item, imported from the [D&D 5e API](https://5e-bits.github.io/docs/) | Lantern |
| **Effect** | Hand-written, from the item's theme, for that kind of item | What the item does, in one sentence |
| **Name words** | A prefix and/or suffix written with each effect; when it has both, a roll usually uses one, now and then both | *Prop* … or … *of Theatrics* |

- **Themes** (Fire, Frost, Time, Luck, and more) live in [`backend/db/seeds/themes/`](backend/db/seeds/themes/), one file per theme (its README explains the format). Add or edit one there and re-run `bin/rails db:seed`.
- **Categories are weighted** so the big ones don't crowd out the rest (half the library is adventuring gear).
- **Effects fit the item:** each effect says what it applies to: any item, a category (weapon, armor, tool, gear), or a subcategory (like reach weapons, heavy armor, instruments or light sources). Subcategories are set in [`backend/db/seeds/subcategories.yml`](backend/db/seeds/subcategories.yml).
- **Some items are never rolled** (packs, potions, scrolls, plain supplies). They're listed in [`backend/db/seeds/non_generatable.yml`](backend/db/seeds/non_generatable.yml) and still show up in Browse.
- **Least recently used first:** themes and effects that were used recently go to the back of the line, so repeats are rare.

## Data Model

| Table | Purpose | Key columns |
|---|---|---|
| `users` | Accounts | `email` (unique), `password_digest` (bcrypt hash) |
| `folders` | A user's folders | `user_id`, `name` (unique per user), `position` |
| `items` | Saved loot | `folder_id`, `name`, `description`, `item_type`, `source` (`official`, `classic`, `custom`) |
| `base_items` | The SRD equipment library, used by Browse and Generate | `name`, `category`, `subcategory`, `generatable`, `srd_index` |
| `themes` | Moods for generated items | `name`, `last_used_at` |
| `effects` | What a theme's items can do, and the words that name them | `theme_id`, `applies_to`, `text`, `prefix`, `suffix`, `last_used_at` |

Saving makes a copy of an item, so it can be edited freely without affecting anything else. Generated items are stored with the source `classic` and shown as **Generated**.

## Architecture

```
Vue (browser)  →  Rails API  →  D&D 5e API   (seeding the base item library)
                      ↓
                   Postgres    (users, folders, items, base items, themes)
```

- **Logging in** uses Rails' encrypted session cookie. It's `HttpOnly`, so page scripts can't read it, and every request after login sends it automatically.
- Every folder and item lookup goes through the logged-in user (`current_user.folders`), so someone else's folder or item simply comes back as "not found".
- **Generating and browsing** return items to the browser without saving anything. **Saving** copies an item into a folder.
- **In production** it's one Heroku app: Rails answers `/api/...` and also serves the built Vue files for every other page, so the browser only ever talks to one site.

## Tech Stack

- **Backend:** Ruby on Rails 7.2 (API mode), PostgreSQL, bcrypt
- **Frontend:** Vue 3, TypeScript, Vite, Pinia, Vue Router, PrimeVue
- **External API:** D&D 5e API
- **Hosting:** Heroku (with Heroku Postgres), deployed by GitHub Actions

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

The frontend finds the backend through `VITE_API_URL`: `frontend/.env.development` points it at `http://localhost:3000/api`, and `frontend/.env.production` at `/api` (the same site that served the page).

Running the tests:

```sh
cd backend && bin/rails test
cd frontend && npm run type-check && npm run lint
```

## Deployment

Every push to `main` deploys to Heroku through [`.github/workflows/deploy.yml`](.github/workflows/deploy.yml):

1. Builds the Vue app into `backend/public`.
2. Pushes only the `backend/` folder (with the built files) to Heroku.
3. Heroku runs the database migrations (the `release` line in [`backend/Procfile`](backend/Procfile)), then restarts the app.

It needs two GitHub repository secrets: `HEROKU_API_KEY`, and the PrimeVue license key. On Heroku, `RAILS_MASTER_KEY` is set as a config var, and `DATABASE_URL` comes from the Postgres add-on.

## Project Structure

```
loot-generator/
├── .github/workflows/        # deploy to Heroku on every push to main
├── backend/                  # Rails API (in production, it serves the built Vue app too)
│   ├── app/controllers/      # sessions, users, folders, items, base items, generate
│   ├── app/services/         # loot generators, the 5e API importer
│   └── db/seeds/themes/      # one file per theme: its effects, with the words that name each item
└── frontend/                 # Vue app
    ├── src/pages/            # Login, Generate, Browse, Create, Saved
    ├── src/stores/           # Pinia stores (auth, folders, generate, library)
    ├── src/services/         # API calls (all through apiFetch in api.ts)
    └── src/config.ts         # Ko-fi and feedback links
```

## Goals

- Practice calling external APIs, starting with the 5e API
- Get comfortable with Rails models, associations, authentication, and CRUD endpoints
- Build a clean Vue frontend that talks to my own API
- End up with a tool I actually use when prepping sessions

## Attribution

This work includes material from the System Reference Document 5.1 ("SRD 5.1") by Wizards of the Coast LLC, available at https://dnd.wizards.com/resources/systems-reference-document. The SRD 5.1 is licensed under the Creative Commons Attribution 4.0 International License, available at https://creativecommons.org/licenses/by/4.0/legalcode.

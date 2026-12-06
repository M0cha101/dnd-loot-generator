# D&D Encounter Builder

Plan D&D 5e encounters and see how difficult they'll be for your party.

This is a small practice project. The goal is to learn **Rails**, **Vue** and **PostgreSQL** by writing the code by hand, using a layered architecture where each layer has one job.

---

## Features

- [ ] **Monster search:** look up 5e SRD monsters and filter by name, CR and type to see key stats like CR, HP and AC
- [ ] **Party setup:** add players and set each one's level
- [ ] **Encounter builder:** add monsters to an encounter and adjust quantities
- [ ] **Difficulty rating:** see how hard the encounter is for the party, plus total XP
- [ ] **Saved encounters:** save encounters and reopen them later

---

## What I'm practicing

| Area | Skills |
|---|---|
| **Rails** | API-only app, routing, controllers, ActiveRecord models, migrations, associations, validations, scopes, service objects, seeds, error handling, tests |
| **PostgreSQL** | Designing related tables, foreign keys, indexes, unique constraints, choosing column types, case-insensitive search |
| **Vue 3 + TypeScript** | Composition API, components with props and emits, Pinia stores, Vue Router, typed API calls, forms, computed values |
| **Architecture** | Keeping each layer focused on one job, and passing data between a JSON API and a separate frontend |

The [Build order](#build-order) section shows where each skill comes in.

---

## Architecture

The app is two separate programs that talk over HTTP with JSON:

- **`frontend/`** is a Vue app that runs in the browser (dev server on port `5173`).
- **`backend/`** is a Rails API that owns the data (port `3000`).

Each side is split into layers. A layer only talks to the layer directly next to it.

```
 FRONTEND (Vue)                                  BACKEND (Rails)
 ──────────────                                  ───────────────
 Views (pages)          what the user sees       Routes          which URL goes where
    │                                               │
 Components             reusable UI pieces       Controllers     read the request, send JSON back
    │                                               │
 Stores (Pinia)         shared state + actions   Services        business logic (difficulty math)
    │                                               │
 API client             the only code that       Models          data rules, relationships, queries
    │                   calls fetch()               │
    └──────── HTTP / JSON ──────────────────────▶ Database      PostgreSQL tables
```

### Backend layers

| Layer | Folder | Job | Should NOT |
|---|---|---|---|
| **Routes** | `config/routes.rb` | Map URLs like `GET /api/monsters` to a controller action | Contain logic |
| **Controllers** | `app/controllers/api/` | Read params, call a model or service, render JSON with the right status code | Do calculations or build complex queries |
| **Services** | `app/services/` | Plain Ruby classes for logic that isn't about one record, such as `DifficultyCalculator` | Know about HTTP or params |
| **Models** | `app/models/` | Validations, associations, scopes (named queries) | Know about HTTP or JSON requests |
| **Database** | `db/migrate/`, `db/schema.rb` | Store data, enforce constraints (`NOT NULL`, foreign keys, unique indexes) | n/a |

**Rule of thumb:** keep controllers thin. If a controller action is more than a few lines, the logic probably belongs in a model or a service.

### Frontend layers

| Layer | Folder | Job | Should NOT |
|---|---|---|---|
| **Views** | `src/views/` | One per page, connected to the router. Arranges components. | Call `fetch()` directly |
| **Components** | `src/components/` | Reusable UI. Get data through **props**, report actions through **emits**. | Know where data comes from |
| **Stores** | `src/stores/` | Pinia stores for state shared between components, such as the current party and encounter. Actions call the API client. | Touch the DOM |
| **API client** | `src/api/` | Small typed functions like `searchMonsters(query)`. The only place that knows the backend's URL. | Hold state |
| **Types** | `src/types.ts` | TypeScript interfaces that match the JSON the API returns | n/a |

**State rule of thumb:** if only one component needs the data, use a `ref` inside that component. If several components need it, put it in a Pinia store.

---

## Data model

```
parties ──< players

parties ──< encounters ──< encounter_monsters >── monsters
```

`──<` means "has many". `encounter_monsters` is a **join table**: it connects encounters and monsters and also stores the `quantity`.

| Table | Columns | Notes |
|---|---|---|
| `monsters` | `name`, `slug`, `size`, `monster_type`, `cr`, `xp`, `hit_points`, `armor_class` | Loaded from SRD data with `db/seeds.rb`. `cr` is a `decimal` so fractional CRs like 1/8 (0.125) work. Unique index on `slug`. |
| `parties` | `name` | |
| `players` | `party_id`, `name`, `level` | `level` must be 1–20 |
| `encounters` | `party_id`, `name` | |
| `encounter_monsters` | `encounter_id`, `monster_id`, `quantity` | `quantity` must be at least 1. Unique index on `[encounter_id, monster_id]`, so the same monster is listed once with a quantity, not twice. |

### How the models connect

```ruby
class Party < ApplicationRecord
  has_many :players, dependent: :destroy
  has_many :encounters
end

class Encounter < ApplicationRecord
  belongs_to :party
  has_many :encounter_monsters, dependent: :destroy
  has_many :monsters, through: :encounter_monsters
end
```

Validations live in two places on purpose:

- **Model validations** (for example `validates :level, inclusion: 1..20`) give friendly error messages to show in the UI.
- **Database constraints** (`null: false`, foreign keys, unique indexes) are the safety net if something slips past the model.

---

## API

All endpoints are under `/api` (`namespace :api` in `routes.rb`) and return JSON.

| Method | Path | What it does |
|---|---|---|
| `GET` | `/api/monsters?q=gob&type=humanoid&cr_min=0&cr_max=2&page=1` | Search and filter monsters |
| `GET` | `/api/monsters/:id` | One monster's details |
| `GET` `POST` | `/api/parties` | List or create parties |
| `GET` `PATCH` `DELETE` | `/api/parties/:id` | One party, including its players |
| `POST` | `/api/parties/:party_id/players` | Add a player |
| `PATCH` `DELETE` | `/api/players/:id` | Change a level or remove a player |
| `GET` `POST` | `/api/encounters` | List saved encounters or create one |
| `GET` `PATCH` `DELETE` | `/api/encounters/:id` | One encounter with its monsters and difficulty |
| `POST` | `/api/encounters/:encounter_id/encounter_monsters` | Add a monster to an encounter |
| `PATCH` `DELETE` | `/api/encounter_monsters/:id` | Change a quantity or remove a monster |

**Status codes to practice:**

| Code | When |
|---|---|
| `200 OK` | Successful read or update |
| `201 Created` | Something new was saved |
| `204 No Content` | Successful delete |
| `404 Not Found` | The record doesn't exist. Handle it once in `ApplicationController` with `rescue_from ActiveRecord::RecordNotFound`. |
| `422 Unprocessable Entity` | Validation failed. Return the model's `errors` so the form can show them. |

---

## Following one request through every layer

Here's what happens when the user clicks **Add** next to "Goblin" in the search results:

1. **Component:** `MonsterSearchResult.vue` emits `add` with the monster's id.
2. **View:** `EncounterView.vue` hears the event and calls `encounterStore.addMonster(id)`.
3. **Store:** the action calls the API client and updates `encounter` with the response.
4. **API client:** `addMonsterToEncounter(encounterId, monsterId)` sends `POST /api/encounters/7/encounter_monsters`.
5. **Routes:** Rails sends the request to `Api::EncounterMonstersController#create`.
6. **Controller:** uses **strong params** to accept only `monster_id` and `quantity`, then finds or creates the `EncounterMonster`.
7. **Model:** validations run (quantity at least 1, monster exists). If they fail, the controller returns `422` with the errors.
8. **Database:** Postgres inserts the row. The unique index blocks duplicates.
9. **Controller:** renders the updated encounter as JSON with `201 Created`. The difficulty comes from `DifficultyCalculator`.
10. **Back in Vue:** the store's state changes, and every component showing the encounter (monster list, XP total, difficulty badge) updates automatically.

If a feature doesn't fit this path cleanly, that's a sign some logic is in the wrong layer.

---

## Difficulty calculation

This is the most "business logic" part of the app, so it lives in a **service object**: `app/services/difficulty_calculator.rb`.

- **Input:** the party's player levels, plus each monster's XP and quantity.
- **Output:** total XP, the party's XP thresholds and a difficulty label.
- Keep the XP-by-level thresholds in **one constant** in that class so they're easy to check against the rules.
- **Decision to make:** use the **2014** rules (Easy / Medium / Hard / Deadly, with a multiplier for groups of monsters) or the **2024** rules (Low / Moderate / High, no multiplier). Pick one and note it here.

The class doesn't know about HTTP or the database. It takes plain numbers and returns plain data, which makes it the easiest thing in the app to test.

---

## Monster data

- Monsters come from the **5e System Reference Document (SRD)**, which is free to use under [CC-BY-4.0](https://creativecommons.org/licenses/by/4.0/) with attribution (see [Credits](#credits)).
- Save a JSON export of the SRD monsters in `backend/db/data/monsters.json`.
- `db/seeds.rb` reads the file and creates the records with `find_or_create_by!(slug: ...)`, so running `bin/rails db:seed` twice doesn't create duplicates.
- Only use SRD content. Monsters that appear only in the published books aren't covered by the license.

---

## Project structure

Items marked *(planned)* don't exist yet.

```
dnd-encounter-builder/
├── backend/                              Rails API (api_only = true)
│   ├── app/
│   │   ├── controllers/api/              (planned) monsters, parties, players, encounters, encounter_monsters
│   │   ├── models/                       (planned) monster, party, player, encounter, encounter_monster
│   │   └── services/                     (planned) difficulty_calculator.rb
│   ├── config/
│   │   ├── routes.rb
│   │   └── initializers/cors.rb          lets the Vue dev server (localhost:5173) call the API
│   ├── db/
│   │   ├── migrate/                      (planned)
│   │   ├── data/monsters.json            (planned)
│   │   └── seeds.rb
│   └── test/                             (planned) model, service and request tests
└── frontend/                             Vue 3 + TypeScript + Vite
    └── src/
        ├── api/                          (planned) typed functions that call the backend
        ├── components/                   PartyPanel.vue, more planned
        ├── router/index.ts
        ├── stores/party.ts               more stores planned (encounter)
        ├── types.ts
        └── views/                        (planned) pages
```

---

## Build order

Each step works on its own, so there's something running early.

- [ ] **1. Monsters (backend):** migration, model, seed data, `GET /api/monsters` with search.
  *Practices:* migrations, column types, seeds, scopes, query params, `ILIKE` search, pagination.
- [ ] **2. Monster search (frontend):** API client, types, a search page with results.
  *Practices:* `fetch` with TypeScript, a search input with `v-model`, loading and empty states, components with props and emits.
- [ ] **3. Parties and players:** models, nested routes, a party panel to add players and set levels.
  *Practices:* `has_many` / `belongs_to`, validations, strong params, `422` errors shown in a form, a Pinia store.
- [ ] **4. Encounters:** join table, add, remove and change quantity of monsters.
  *Practices:* `has_many :through`, unique indexes, nested JSON responses, keeping store state in sync with the server.
- [ ] **5. Difficulty:** `DifficultyCalculator` service, shown in an XP and difficulty panel.
  *Practices:* service objects, constants, unit tests, `computed` values in Vue.
- [ ] **6. Saved encounters:** a list page with open, rename and delete.
  *Practices:* Vue Router with route params (`/encounters/:id`), `204` deletes, confirm-before-delete UI.
- [ ] **7. Tests and cleanup:** model, service and request tests; empty states and error messages in the UI.
- [ ] **Stretch:** user accounts so each person sees only their own parties and encounters.

---

## Running locally

Developed in **WSL (Ubuntu)**.

**Requirements:** Ruby 3.3.8 (rbenv), PostgreSQL, Node 24 (nvm).

**Backend** (in one terminal):

```bash
cd backend
bundle install
bin/rails db:create db:migrate db:seed
bin/rails server
```

The API runs at http://localhost:3000. Check http://localhost:3000/up to confirm it started.

**Frontend** (in a second terminal):

```bash
cd frontend
npm install
npm run dev
```

The app runs at http://localhost:5173.

**Connecting them:** put the API address in `frontend/.env.development`:

```
VITE_API_URL=http://localhost:3000/api
```

Then read it in the API client with `import.meta.env.VITE_API_URL`, so the URL lives in one place.

**Tests:**

```bash
cd backend
bin/rails test
```

---

## Tech stack

- **Frontend:** Vue 3, TypeScript, Vite, Pinia, Vue Router
- **Backend:** Ruby on Rails 7.2 (API mode), Puma, rack-cors
- **Database:** PostgreSQL

---

## Credits

This work includes material from the System Reference Document 5.1 / 5.2 by Wizards of the Coast LLC, licensed under the [Creative Commons Attribution 4.0 International License](https://creativecommons.org/licenses/by/4.0/legalcode).

Inspired by [Kobold Fight Club](https://koboldplus.club/).

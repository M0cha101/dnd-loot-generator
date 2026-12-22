# Loot Generator

Strange, rule-light magic items for D&D tables that run on rule of cool, in the spirit of the Immovable Rod and the Bag of Holding.

Each item is a piece of ordinary gear with one effect that says what it does, and its name comes from that effect: *Plate Armor of Heat Debt*, *Rod of the Pet Cemetery*, *Dice of the Equine Conspiracy*. There are no stat blocks, bonuses or rarities. The DM decides the numbers.

**Live app: [loot-generator-app-750ed32a4613.herokuapp.com](https://loot-generator-app-750ed32a4613.herokuapp.com/)** (free, needs an account)

<img src="docs/screenshots/tour.gif" alt="Rolling eight items, zooming in on a few, saving one to a folder and opening the folder" width="800">

## Features

- **Generate:** roll eight items at once. Effects are matched to the type of item, so a lantern gets a light source's effect and a sword gets a weapon's.
- **Folders:** save the items you like, then rename, edit or delete them later. Unsaved items are gone on the next roll.
- **Browse:** search the SRD equipment list by name or category, and save from it.
- **Create:** write your own item with a live preview.
- **Accounts:** each person's folders are private to them.
- **Dark mode**, remembered between visits.

## How the generator works

For each of the eight items in a roll:

1. **Pick an item.** A category is chosen by weight (weapons 35%, adventuring gear 25%, tools 20%, armor 20%), then a random item from it. No item appears twice in one roll. Plain supplies such as rations and packs are left out.
2. **Find the effects that fit.** Every effect says what it applies to: any item, a category (weapon, armor, tool, gear) or a subcategory (blade, heavy armor, instrument, light source and so on). If at least three effects are made for the item's own category or subcategory, it gets one of those 80% of the time and an "any item" effect the other 20%. With fewer than three, it picks from both groups together.
3. **Pick one effect.** Effects are grouped into themes such as Fire, Cursed and Silly. The theme that has gone unused the longest goes first, preferring one this roll hasn't used yet, then the effect in it that has gone unused the longest. This keeps repeats down.
4. **Name the item.** Each effect comes with a prefix, a suffix or both. An effect with both usually uses one of them (*Prop Shortsword* or *Shortsword of Theatrics*), and uses both 15% of the time.

The code is in [`classic_item_generator.rb`](backend/app/services/classic_item_generator.rb). The data is in YAML files:

- [`themes/`](backend/db/seeds/themes/): the effects, one file per theme. Its [README](backend/db/seeds/themes/README.md) explains the format.
- [`subcategories.yml`](backend/db/seeds/subcategories.yml): which items are blades, light sources and so on.
- [`non_generatable.yml`](backend/db/seeds/non_generatable.yml): items that show up in Browse but are never rolled.

Run `bin/rails db:seed` after editing any of them.

## Tech stack

- **Backend:** Ruby on Rails 7.2 (API mode), PostgreSQL
- **Frontend:** Vue 3, TypeScript, Vite, Pinia, PrimeVue
- **Item data:** SRD equipment from the [D&D 5e API](https://5e-bits.github.io/docs/), imported once by `db:seed`
- **Hosting:** Heroku, deployed by GitHub Actions

## Running it locally

You need Ruby 3.3.8, Node 22.18+ (or 24.12+) and PostgreSQL.

```sh
# Backend: http://localhost:3000
cd backend
bundle install
bin/rails db:prepare
bin/rails db:seed      # imports the SRD items and loads the effects
bin/rails server
```

```sh
# Frontend, in a second terminal: http://localhost:5173
cd frontend
npm install
npm run dev
```

Open http://localhost:5173 and create an account.

To run the checks:

```sh
cd backend && bin/rails test
cd frontend && npm run type-check && npm run lint
```

The demo video and GIF are recorded by a script in [`docs/demo/`](docs/demo/record-demo.mjs).

## Deployment

It runs as one Heroku app: Rails serves the API under `/api` and the built Vue files for everything else.

Every push to `main` runs [`deploy.yml`](.github/workflows/deploy.yml), which builds the frontend into `backend/public` and pushes the `backend/` folder to Heroku. Heroku then runs the database migrations.

Seeding is not part of the deploy. After changing effects or the other YAML files, run it by hand:

```sh
heroku run bin/rails db:seed --app loot-generator-app
```

The workflow needs two GitHub secrets, `HEROKU_API_KEY` and `VITE_PRIMEUI_LICENSE_KEY` (the PrimeVue license). Heroku needs `RAILS_MASTER_KEY` and a Postgres add-on.

## Attribution

This work includes material from the System Reference Document 5.1 ("SRD 5.1") by Wizards of the Coast LLC, available at https://dnd.wizards.com/resources/systems-reference-document. The SRD 5.1 is licensed under the Creative Commons Attribution 4.0 International License, available at https://creativecommons.org/licenses/by/4.0/legalcode.

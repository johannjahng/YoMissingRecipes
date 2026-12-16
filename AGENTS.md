# Agent Instructions

Read [`docs/development.md`](docs/development.md) before you change anything.
It describes the tooling, how to build and test, and the conventions for code,
commits, branches, and pull requests.

## Project Overview

YoMissingRecipes is an addon for World of Warcraft: Forever (the modern
client, Interface 16001). It adds the recipes the player hasn't learned to the
recipe list of the game's profession window (`ProfessionsFrame`), greyed out
under their category, with a tooltip of every source: trainers, vendors,
quests and drops. Clicking a recipe pins its nearest source on the map. When
the game's recipe list can't be found, a side pane on the profession window
shows the same recipes instead.

The recipe and source data ship in a second, load-on-demand addon in the same
download: YoMissingRecipes: Data (`YoMissingRecipes_Data/`), which holds
Glowey's Recipes: Data's files, copied unchanged under their GPL-3.0-only
license (see [Recipe Data](docs/recipe-data.md)). Players need no other addon
for it.

It is for players in every game language, so every text a player sees is
translated.

## File Structure

- `YoMissingRecipes.toc`: the addon's metadata and the order its files load in.
- `Locales/`: the translations. `enUS.lua` makes `ns.L`, which returns the
  English key for any text not translated; every other file fills it for one
  game language (`esES.lua` also serves `esMX`).
- `Data.lua`: loads `YoMissingRecipes_Data`, reads it and the player's known
  recipes, and answers what is missing and where to get it.
- `Rows.lua`: what one missing recipe shows: its name, colours, summary line,
  tooltip, clicks, filters and search.
- `Waypoint.lua`: map pins, through the game's waypoint and TomTom.
- `Settings.lua`: the saved settings (`YoMissingRecipesDB`): the Filter
  menu's switch and filters, and whether the side pane is folded.
- `List.lua`: the rows inside the game's recipe list, and the options in its
  Filter menu.
- `ListView.lua` and `Pane.lua`: the fallback side pane. Other addons build
  the same list through the API.
- `API.lua`: the `YoMissingRecipes` global, for other addons (see
  [API](docs/api.md)).
- `Core.lua`: events and wiring.
- `tests/`: headless tests run with LuaJIT (see
  [Development](docs/development.md)).
- `YoMissingRecipes_Data/`: the data addon. `Data/` and `LICENSE.md` are
  Glowey's Recipes: Data's; the `.toc` and `Export.lua` are this repository's
  own (see [Recipe Data](docs/recipe-data.md)).
- `.pkgmeta`: how the CurseForge packager builds the release zip, with the data
  addon as a folder of its own.
- `.github/workflows/release.yml`: packages and uploads a release when a tag is
  pushed (see [Development](docs/development.md#releases)).

### What Not to Touch

- Do not edit vendored code, such as Git submodules and third-party
  directories. Change it upstream and update the pinned version instead.
- Do not edit the files in `YoMissingRecipes_Data/Data/` or
  `YoMissingRecipes_Data/LICENSE.md`: they are Glowey's Recipes: Data's, copied
  unchanged. Update them as [Recipe Data](docs/recipe-data.md) says.
- Do not edit `YoMissingRecipes_Data/Extra/`: `Sources.lua` is generated, and
  `LICENSE.md` is its MIT notice, copied unchanged.
- Do not edit `LICENSE`; it is the text of the GNU AGPL v3 as published.
- Do not copy code, data or art from other addons into this repository, except
  Glowey's Recipes: Data's files in `YoMissingRecipes_Data/` and the MIT
  recipe sources in `YoMissingRecipes_Data/Extra/`. Daylight UI,
  DaylightMogul and Glowey's Recipes itself are All Rights Reserved; only
  Glowey's Recipes: Data is free software (GPL-3.0-only).
- Do not add support for other addons' user interfaces, such as Daylight UI or
  DaylightMogul, here. That belongs in separate compatibility addons, such as
  YoDaylight.
- Do not change what the `YoMissingRecipes` global's functions take or return
  without updating [API](docs/api.md): other addons depend on them. Add to it
  rather than change it.

## Design Rules

The agreed design rules live in `docs/design-rules.md`. Follow them, and do not
change them without asking.

## Documentation

`README.md` is the entry point. Keep it brief so that readers see at a glance
what the project is for. Besides a short description, include only what helps
with that: the project's logo, badges such as the build status, and a
screenshot if the program has a graphical interface.

Put everything else in documents under `docs/`:

- `docs/development.md`: the development environment, how to build and test,
  and the conventions to follow.
- `docs/usage.md`: how to use the project.
- `docs/design-rules.md`: the agreed design rules.
- Any other subject gets a document of its own, such as `docs/wiring.md` or
  `docs/configuration.md`.

`README.md` is also the index of these documents. It holds a table with one row
per document, which links to the document and says in one line what it covers.
Update the table whenever a document is added, renamed, or removed.

End every document under `docs/` with a link back to the README:

```markdown
[Back to the README](../README.md)
```

Write the documents in English. The addon's player-facing texts are translated
in `Locales/`, not in the documents.

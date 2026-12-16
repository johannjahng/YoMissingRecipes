# Design Rules

## Show It Where the Player Already Looks

- Put the missing recipes inside the window the player already uses: the
  game's own profession window and its recipe list, in the list's own style.
  Do not open a window of its own for them.
- Give the addon no settings window: no window of its own, no page in the
  game's Settings panel, and no slash command. It works as soon as it is
  installed; a player who doesn't want it turns it off in the game's AddOns
  list, or removes it.
- Controls built into the window the player already uses are not settings, as
  long as they look as if the game had them all along: the recipe list's Filter
  menu holds the addon's switch and filters.
- A side pane is only a fallback, for when the game's recipe list can't be
  found.

## Fit In With the Game

- Follow the game's own filters and search. Missing recipes are greyed out and
  sorted after the learned ones of their category, and hide while a filter for
  craftable recipes is on.
- Never break the game's secure code, and never change how its own rows
  behave.

## Every Language

- Translate every text a player sees into every language the game offers.
- Take names from the game wherever it knows them, so that they show in the
  player's language.

## Others' Work

- Copy no code, data or art from other addons, with two exceptions, both in
  the recipe data. It ships in YoMissingRecipes: Data, a load-on-demand addon
  in the same download, which holds Glowey's Recipes: Data's files copied
  unchanged, with their license and notices, and sources for recipes they name
  none for from a third-party data set under the MIT License, with its notice.
  Players need no other addon for it, and Glowey's Recipes' own interface never
  comes with it. Credit where the data comes from.
- Keep no game data in the addon's own code, not even fallback names:
  everything it shows comes from the game or from YoMissingRecipes: Data at run
  time, so a game update needs only the data to follow it.
- Support for other addons' user interfaces, such as Daylight UI and
  DaylightMogul, lives in separate compatibility addons, not in this one. They
  read this one's [API](api.md), YoDaylight among them.

## Name

- The addon's name starts with `Yo` and says what it shows:
  YoMissingRecipes.

[Back to the README](../README.md)

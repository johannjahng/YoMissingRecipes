# Usage

## What You Need

- World of Warcraft: Forever.
- Glowey's Recipes: Data (`DaylightRecipes_Data`), which comes with Glowey's
  Recipes. YoMissingRecipes reads all its recipe and source data from it, and
  shows nothing without it. The data addon only has to be enabled in the
  AddOns list; Glowey's Recipes itself may be turned off.
- Optional: TomTom, for an arrow to the pinned source, and Auctionator, for
  the recipe's auction house price.

## Where the Recipes Show

Open a profession. The recipes you haven't learned appear greyed out in the
recipe list, after the learned recipes of their category. Categories you have
learned nothing in yet appear too, with a grey header. Each row shows the skill
the recipe needs on the right, in red while your skill is too low.

The game's search box finds missing recipes by their name, the item they make,
their materials, the vendors and enemies that have them, and the quests that
give them.

The game's own filters, such as those for recipes you have the materials for
or that give skill ups, and its slot and category filters, are about recipes
you can craft, so missing recipes hide while one of them is on.

If a game patch changes the profession window so that the addon can't find the
recipe list, a pane on the right of the window shows the missing recipes
instead. Its arrow folds it into a narrow strip.

## Each Recipe

- Hover a recipe to see every source: the nearest trainers and vendors with
  their place, distance, price, limited stock and reputation needed; the
  quests and who gives them; the enemies likeliest to drop it; the level range
  of a world drop; and the auction house price when Auctionator knows it.
- Click: pin the nearest source on the map, with a TomTom arrow when TomTom is
  installed.
- Right-click: pick which source to pin.
- Shift-click: link the recipe in chat.
- Hold Shift while hovering: show the recipe item itself.

## Options

The Filter menu over the recipe list has a **Show missing recipes** check box
and a **Missing recipes** submenu:

- **Show recipes from**: all sources, or only trainers, vendors, quests, drops,
  or recipes whose source is unknown.
- **Learnable now**: only recipes your skill is high enough to learn.
- **Recipes with no known source**: recipes the data names no source for. Some
  of them may no longer be in the game.
- **The other faction's NPCs**: count the other faction's trainers, vendors and
  quests as sources too, in red.
- **More options...**: opens the addon's page in the game's Settings panel
  (Options, AddOns, YoMissingRecipes), which also sets how many trainers,
  vendors, quests and drops a tooltip lists.

## Slash Commands

- `/yomr`, or `/yomissingrecipes`: show or hide the missing recipes.
- `/yomr options`: open the addon's settings.

## Languages

The addon's texts are translated into every language the game offers: English,
German, Spanish (Spain and Mexico), French, Italian, Korean, Brazilian
Portuguese, Russian, and Simplified and Traditional Chinese. Recipe, item,
zone, faction, quest and NPC names come from the game itself, in your
language. An NPC's name may show in English until the game has seen it.

## Data and Credits

The recipe and source data come from Glowey's Recipes: Data (GPL-3.0), which
credits ForeverRecipes by Ismail, ForeverDB.net, Polestar, QuestieDB and
Efficient Games (CC BY 4.0). YoMissingRecipes reads it when you first open a
profession and copies none of it.

[Back to the README](../README.md)

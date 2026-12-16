# Usage

## What You Need

- World of Warcraft: Forever.
- Optional: TomTom, for an arrow to the pinned source, and Auctionator, for
  the recipe's auction house price.

The recipe and source data come in the same download, as a second addon:
YoMissingRecipes: Data (`YoMissingRecipes_Data`). Keep both turned on in the
AddOns list. The game doesn't load the data at login; YoMissingRecipes loads it
the first time you open a profession. You don't need Glowey's Recipes.

## Professions

The addon lists the missing recipes of Alchemy, Blacksmithing, Enchanting,
Engineering, Leatherworking, Tailoring, Cooking, First Aid, and Mining
(smelting). Gathering professions such as Herbalism, Skinning and Fishing
have no recipes to learn.

## Where the Recipes Show

Open a profession. The recipes you can learn now appear greyed out in the
recipe list, after the learned recipes of their category: those you haven't
learned yet, that your skill is high enough for, and that a trainer, vendor or
quest of your faction, or a drop, gives. Categories you have learned nothing in
yet appear too, with a grey header. Each row shows the skill the recipe needs
on the right.

Turn off **Learnable now** in the Filter menu (see below) to see every missing
recipe, each marked:

- those that need more skill, with the skill they need in red;
- those only the other faction's trainers, vendors and quests give: "Only the
  other faction has it", in red;
- those the recipe data names no trainer, vendor, quest or drop for, or marks
  as having no known way to learn them: "Source unknown". Many are new in
  Forever, and the openly licensed data the addon uses hasn't recorded where
  they come from yet; some may not be in the game at all.

The other faction's own version of a recipe never shows.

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

## The Filter Menu

The addon has no settings window: it works as soon as it is installed. To turn
it off for good, disable it in the game's AddOns list.

The Filter menu over the recipe list has a **Show missing recipes** check box
and a **Missing recipes** submenu:

- **Show recipes from**: all sources, or only trainers, vendors, quests or
  drops.
- **Learnable now**: only the recipes you can learn now, as above. It is on
  until you turn it off.

The addon remembers these choices between sessions.

## Languages

The addon's texts are translated into every language the game offers: English,
German, Spanish (Spain and Mexico), French, Italian, Korean, Brazilian
Portuguese, Russian, and Simplified and Traditional Chinese. Recipe, item,
zone, faction, quest and NPC names come from the game itself, in your
language. An NPC's name may show in English until the game has seen it.

## Data and Credits

The recipe and source data are Glowey's Recipes: Data by Glowey, under the GNU
GPL version 3 only, copied unchanged into YoMissingRecipes: Data. It holds data
from Polestar by the Polestar authors (GPL-3.0), QuestieDB by the Questie team
(used under the GPLv3 terms the Questie team offers), CMaNGOS classic-db
(GPL-3.0), ForeverDB.app (<https://foreverdb.app/>), and Efficient Games
(<https://efficient.games>), licensed under CC BY 4.0. Data from ForeverDB.net
(<https://foreverdb.net>). `YoMissingRecipes_Data/LICENSE.md` says whose each
file is. Sources for some recipes that data names none for come from a
third-party data set under the MIT License, whose notice is
`YoMissingRecipes_Data/Extra/LICENSE.md`.

[Back to the README](../README.md)

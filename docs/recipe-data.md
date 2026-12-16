# Recipe Data

YoMissingRecipes reads its recipe and source data from a second addon in the
same download: YoMissingRecipes: Data, in the folder `YoMissingRecipes_Data`.
It is load-on-demand (`## LoadOnDemand: 1`): the game doesn't load it at login,
and `Data.lua` loads it with `C_AddOns.LoadAddOn` the first time a profession
opens.

## What Is in It

- `Data/`: files of Glowey's Recipes: Data by Glowey, copied unchanged from
  [Glowey-Glow/DaylightRecipes](https://github.com/Glowey-Glow/DaylightRecipes),
  folder `DaylightRecipes_Data/Data`, at commit
  `36c75934128ecfd838892310ac951ce9f34369e2`.
- `LICENSE.md`: Glowey's Recipes: Data's license, copied unchanged. It says
  whose each file is and holds the text of the GNU GPL version 3.
- `Extra/Sources.lua`: recipe sources the files in `Data/` lack, from a
  third-party data set under the MIT License: for recipes they name no source
  for, and kinds of source they lack for others, such as a drop for a recipe
  they know only a vendor for. Trainers, vendors, drops, quests, fishing, and
  the NPCs and quests they need. It adds them to
  `Data/`'s tables when it loads, only where those hold nothing, so a source
  `Data/` gains later wins. It also lifts the `knownOnly` mark from a recipe it
  knows a way to learn. It is generated; do not edit it by hand.
- `Extra/LICENSE.md`: that data set's MIT notice, copied unchanged. It ships
  with `Extra/Sources.lua`.
- `YoMissingRecipes_Data.toc` and `Export.lua`: this repository's own.
  `Export.lua` hands the tables to YoMissingRecipes in the global
  `YoMissingRecipesData = { format = 1, tables = ... }`. The name is its own, so
  that it never meets Glowey's Recipes' `DaylightRecipesData` when a player has
  both installed.

Only the files YoMissingRecipes needs are copied, and the `.toc` loads them in
the order Glowey's Recipes: Data's own `.toc` does: `Recipes`, `Sources`,
`Client`, `Fixes`, `Npcs`, `Polestar`, `Corrections`, `VendorLimited`, `Specs`,
`ForeverDB`, `NpcFactions`, `EGLink` and `Shelves`, then `Extra/Sources.lua`.
Several of them change the
tables of the files before them as they load, so keep that order.
`NpcFactions` is there because `EGLink` writes into it. `Disenchant`,
`GatherItems` and `ToolVendors` are left out: nothing here reads them.

The tables are in Glowey's Recipes: Data's format 1, which its `README.md`
describes. `Data.lua` reads these: `Recipes`, `RecipeMeta`, `RecipeNames`,
`ItemNames`, `Trainers`, `AutomaticRecipes`, `AutomaticQuests`, `Sellers`,
`Drops`, `OtherDrops`, `QuestRewards`, `RecipeVendorCosts`,
`RecipeItemBinding`, `Npcs`, `Quests`, `ClientRanges`, `PolestarTeach`,
`PolestarRep`, `PolestarSources`, `PolestarNpcs`, `PolestarNames`,
`CorrectionSources`, `CorrectionNpcs`, `CorrectionNames`, `VendorLimited`,
`SpecTrainers`, `QuestGivers`, `QuestSides`, `ShelfSpellCats` and `ShelfOrder`.

## License

The folder is under the GNU GPL version 3 only, as Glowey's Recipes: Data is:
Polestar's data in `Data/Polestar.lua` is GPL-3.0-only. YoMissingRecipes itself
is under the GNU AGPL version 3, and section 13 of each license lets the two be
conveyed together. Glowey's Recipes itself, its interface in the
`DaylightRecipes` folder, is All Rights Reserved: copy nothing from it.

`Extra/` is under the MIT License, which lets it be conveyed with the rest.
Keep `Extra/LICENSE.md` beside `Extra/Sources.lua`.

Keep:

- `LICENSE.md` and every notice in the data files, unchanged, such as the
  `-- Data: ForeverDB.net (https://foreverdb.net)` lines.
- The credits in both `.toc` files' `X-Credits` and in
  [Usage](usage.md#data-and-credits), with the line "Data from ForeverDB.net
  (<https://foreverdb.net>)" that ForeverDB.net's additional term (GPL section
  7(b)) asks for, and Efficient Games' CC BY 4.0 credit.

`Data/Corrections.lua` comes from QuestieDB. The Questie team offers it under
the GPLv3 terms, but says it cannot promise that every contributor to the data
agrees; `LICENSE.md` quotes them.

## Updating It

1. Get the latest
   [Glowey-Glow/DaylightRecipes](https://github.com/Glowey-Glow/DaylightRecipes).
2. Read its `DaylightRecipes_Data/LICENSE.md` and `README.md` for changes: a
   new license or source, a new file, or a `format` other than 1.
3. Copy the files listed above from `DaylightRecipes_Data/Data` into
   `YoMissingRecipes_Data/Data`, and `DaylightRecipes_Data/LICENSE.md` into
   `YoMissingRecipes_Data`, unchanged and with LF line endings. Add a new file
   to `YoMissingRecipes_Data.toc` only when YoMissingRecipes or a copied file
   reads its tables, at the place Glowey's `.toc` lists it.
4. Update the commit above, and the credits when the sources changed.
5. Run the tests (see [Development](development.md#build-and-test-commands)).

[Back to the README](../README.md)

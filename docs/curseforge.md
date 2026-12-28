# CurseForge Listing

The text of the project's page on CurseForge
([yomissingrecipes](https://www.curseforge.com/wow/addons/yomissingrecipes),
project 1876726), kept here so that it changes with the addon. When a change
alters what the page says, update this document in the same change, and paste
the description into the project's settings on CurseForge after the release.

## Project Settings

- **Name:** YoMissingRecipes
- **Summary:** Lists the recipes you haven't learned in the profession window,
  with who teaches, sells or drops each one.
- **Main category:** Professions
- **License:** AGPL-3.0-only
- **Source:** <https://github.com/johannjahng/YoMissingRecipes>
- **Relations:** set by `.pkgmeta` on each uploaded file: TomTom and
  Auctionator, both optional.

## Description

Paste this into the description in Markdown mode. The two images at the top are
the before and after screenshots, uploaded to CurseForge.

```markdown
![](https://media.forgecdn.net/attachments/description/null/description_58b8c04f-bae5-4d7c-92e1-0e58cd176475.png) ![](https://media.forgecdn.net/attachments/description/1876726/description_27adcebd-d8e9-43cc-9eec-8161351f3346.png)

**YoMissingRecipes** shows the recipes you haven't learned yet, right in WoW: Forever's own profession window, and tells you where to get each one.

## Supported professions

Alchemy, Blacksmithing, Enchanting, Engineering, Leatherworking, Tailoring, Cooking, First Aid, and Mining (smelting): every profession with recipes to learn. Gathering professions such as Herbalism, Skinning and Fishing have no recipes, so there is nothing to list for them.

## What it does

*   The recipes you're missing appear **greyed out in the recipe list**, after the learned recipes of their category. Categories you've learned nothing in yet show up too.
*   By default, it lists only the recipes **you can learn now**: your skill is high enough, and a trainer, vendor or quest of your faction, or a drop, gives them.
*   Turn off **Learnable now** in the Filter menu to see every missing recipe, each marked: the skill in red when you need more, **Only the other faction has it** when only the other faction's NPCs give it, and **Source unknown** when nobody knows where it comes from yet.
*   **Hover** a recipe to see every source: the nearest trainers and vendors with their place, distance, price, limited stock and the reputation they need; the quests and who gives them; the enemies most likely to drop it; the level range of a world drop; and the auction house price when [Auctionator](https://www.curseforge.com/wow/addons/auctionator) knows it.
*   **Click** to pin the nearest source on your map (with a [TomTom](https://www.curseforge.com/wow/addons/tomtom) arrow if TomTom is installed). **Right-click** to pick which source to pin. **Shift-click** to link the recipe in chat.
*   The game's **search box** finds missing recipes too: by name, the item they make, their materials, the vendors and enemies that have them, and the quests that give them.

## The Filter menu

There is no settings window: it works as soon as it's installed. The Filter menu over the recipe list gets a **Show missing recipes** check box and a **Missing recipes** submenu:

*   **Show recipes from:** all sources, or only trainers, vendors, quests or drops.
*   **Learnable now:** only the recipes you can learn now. On until you turn it off.

Your choices are remembered between sessions.

## Good to know

*   The download holds **two addons**: YoMissingRecipes and its data, **YoMissingRecipes: Data**. Keep both turned on. The data isn't loaded at login, only the first time you open a profession.
*   It needs no other addon. **[TomTom](https://www.curseforge.com/wow/addons/tomtom)** (waypoint arrow) and **[Auctionator](https://www.curseforge.com/wow/addons/auctionator)** (auction prices) are optional.
*   If a game patch changes the profession window, a pane beside the window lists the missing recipes instead.
*   It speaks every language the game does: English, German, Spanish, French, Italian, Korean, Brazilian Portuguese, Russian, and Simplified and Traditional Chinese. Recipe, item, zone, quest and NPC names come from the game, in your language.
*   Using **[Daylight UI](https://www.curseforge.com/wow/addons/daylightui)**? Add **[YoDaylight (DaylightUI Plugin)](https://www.curseforge.com/wow/addons/yodaylight-daylightui-plugin)** to see the missing recipes in its profession window too. Using **[DaylightMogul](https://www.curseforge.com/wow/addons/daylightmogul)**? Add **YoMogul (DaylightUI Plugin)** for the same in its window.
*   Found a problem? Report it on [GitHub](https://github.com/johannjahng/YoMissingRecipes/issues).

## Credits and license

YoMissingRecipes is free software under the [GNU Affero General Public License, version 3](https://www.gnu.org/licenses/agpl-3.0.html) (AGPL-3.0-only).

The recipe and source data in YoMissingRecipes: Data are **[Glowey's Recipes: Data](https://github.com/Glowey-Glow/DaylightRecipes)** by Glowey, under the [GNU General Public License, version 3](https://www.gnu.org/licenses/gpl-3.0.html) only (GPL-3.0-only), included unchanged. They hold data from ForeverRecipes by Ismail (GPL-3.0), [Polestar](https://github.com/Polestar-Guides/polestar) by the Polestar authors (GPL-3.0), [QuestieDB](https://github.com/Questie/QuestieDB) by the Questie team (used under the GPLv3 terms the Questie team offers) and [CMaNGOS classic-db](https://github.com/cmangos/classic-db) (GPL-3.0).

Data from ForeverDB.net ([foreverdb.net](https://foreverdb.net/)).

Data from Efficient Games ([efficient.games](https://efficient.games/)), licensed under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/), as changed by Glowey's Recipes: Data.

Recipe sources that data lacks come from a third-party data set under the MIT License.

The LICENSE.md files in the YoMissingRecipes\_Data folder and its Extra folder say whose each data file is.
```

[Back to the README](../README.md)

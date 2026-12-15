-- YoMissingRecipes: Data. Hands the tables the files in Data wrote into this addon's namespace to
-- YoMissingRecipes, which loads this addon itself (## LoadOnDemand: 1) when a profession opens and
-- reads them from this one global. The tables are in Glowey's Recipes: Data's format 1; `format`
-- goes up only when a table changes shape in a way YoMissingRecipes would misread.
-- GPL-3.0-only, like the rest of this folder (LICENSE.md).
local _, ns = ...

YoMissingRecipesData = { format = 1, tables = ns }

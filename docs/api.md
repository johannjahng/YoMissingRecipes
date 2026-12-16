# API

Other addons, such as YoDaylight, which shows the missing recipes in Daylight
UI's and DaylightMogul's profession windows, read YoMissingRecipes through the
`YoMissingRecipes` global. List YoMissingRecipes in their `.toc` file's
`## Dependencies` or `## OptionalDeps` so that it loads first.

## Fields

| Field     | What it holds                                                             |
| --------- | ------------------------------------------------------------------------- |
| `version` | The addon's version, from its `.toc` file.                                |
| `L`       | The addon's texts in the client's language, keyed by their English.       |
| `SOURCES` | The source filter's keys, in menu order: `"all"`, `"trainer"`, and so on. |

## Reading the Missing Recipes

### `Read()`

Reads the open profession's missing recipes, as the addon's own list does.
Returns a table `{ prof, items }`, or `nil` and three more values when it can't:

1. A sentence for the player saying why, such as "Open a profession to see the
   recipes you haven't learned."
2. The profession, when one is open.
3. `true` when the game is still handing the recipes over: ask again in half a
   second.

`prof` is a table: `line` (the skill line ID), `name`, `skill` and `max`.
`items` holds one entry per missing recipe the player can learn, in no order:
never one only the other faction's trainers, vendors and quests give, nor one
the recipe data knows no way to learn. One the data names no source for is
there. Treat an entry as opaque, except for these fields:

- `id`: the recipe's spell ID.
- `learn`: the skill it is learned at.
- `category`: the game's recipe category ID, or `nil`.
- `item`: the recipe item, or `nil` when it is only taught.
- `product`: the item it makes, or `nil`.

### `Pick(read, search)`

Returns two lists of the entries the player's settings and `search` (a string,
or `nil`) let through: those the player's skill can learn now, and those that
need more skill, each sorted by the skill they are learned at. The second list
is empty while the `learnableOnly` setting is on, as it is by default. An entry
the data names no source for comes through only while `source` is `"all"`. It
may only be called with a table `Read` returned.

### `Matches(entry, query)`

Whether the entry matches a search, as the game's search box finds it: by its
name, the item it makes, its materials, the vendors and enemies that have it,
and the quests that give it. An empty query matches everything.

## Showing One

| Function                                  | What it returns or does                                                                                                                                 |
| ----------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `Name(entry)`                             | The recipe's name in the client's language.                                                                                                             |
| `Icon(entry)`                             | A texture for it: the icon of the item it makes, or else the recipe's.                                                                                  |
| `Summary(entry)`                          | Its main source in one line, and that line's color `{ r, g, b }`.                                                                                       |
| `NameColor(entry, skill)`                 | The color of its name at that skill, as the game colors a recipe's difficulty.                                                                          |
| `Category(id)`                            | The name of a recipe category in the client's language and its place in the game's list, or `nil` for one the game doesn't know.                        |
| `Materials(entry)`                        | The names of its materials, for a search that looks at materials.                                                                                       |
| `Colors()`                                | The addon's text colors, each `{ r, g, b }`: `TEXT`, `HEAD`, `LABEL`, `OFF`, `BAD`, `GOOD`, `WARN`.                                                     |
| `ShowTooltip(owner, entry, prof, anchor)` | Shows its tooltip of every source on `owner`; `anchor` is `"right"` or `"left"`.                                                                        |
| `Click(owner, entry, button)`             | Does what a click on its row does: `"LeftButton"` pins the nearest source, `"RightButton"` opens a menu of sources, and a Shift-click links it in chat. |

## A List of Its Own

### `NewListView(parent, opts)`

Builds the addon's list of missing recipes on `parent`, with the source
filter, "Learnable now" and the recipes under "Learnable now" and "Needs more
skill". Returns a table:

- `frame`: the list's frame. Anchor it where it goes.
- `Refresh()`: reads the recipes again and draws them, when the frame shows.
- `Soon(delay)`: the same, after `delay` seconds; calls before then count once.
- `Render()`: draws again without reading, as after a new search.
- `ToTop()`: the next drawing starts at the top.

`opts`, all optional:

- `compact`: `true` leaves out the title, the profession's skill and the
  search box, for a place inside another window.
- `searchText`: a function returning the search to use, such as the text of
  the window's own search box, in place of the list's.
- `onFold`: a function for the fold arrow in the list's corner, which shows
  only when this is given.

## Settings

| Function                 | What it does                                                                                                              |
| ------------------------ | ------------------------------------------------------------------------------------------------------------------------- |
| `GetSetting(key)`        | Reads one of the player's settings.                                                                                       |
| `SetSetting(key, value)` | Saves one, as the Filter menu over the recipe list does. Returns `false` for an unknown key, a value of the wrong type, or a `source` not in `SOURCES`. |
| `OnSettingChanged(fn)`   | Calls `fn(key, value)` each time one changes.                                                                             |

The keys:

| Key             | Type    | What it is                                                             |
| --------------- | ------- | ---------------------------------------------------------------------- |
| `enabled`       | boolean | Show missing recipes at all.                                           |
| `source`        | string  | One of `SOURCES`.                                                      |
| `learnableOnly` | boolean | Only recipes the player's skill can learn now. On by default.          |
| `collapsed`     | boolean | The side pane folded.                                                  |

Gone since 1.0.2, so `SetSetting` returns `false` for them: `otherFaction`,
which counted the other faction's NPCs as sources (those recipes can't be
learned and never show), and `showUnknown`, which showed recipes the data names
no source for (they always show under the `"all"` source). The `"unknown"`
source is gone from `SOURCES` too; a saved one is back to `"all"`.

## Example

```lua
local Yo = YoMissingRecipes
local read, why = Yo.Read()
if not read then
    print(why)
    return
end
local now, later = Yo.Pick(read, "")
for _, entry in ipairs(now) do
    print(Yo.Name(entry), entry.learn, (Yo.Summary(entry)))
end
```

[Back to the README](../README.md)

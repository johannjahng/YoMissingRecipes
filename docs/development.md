# Development

The addon is plain Lua and XML-free: the game loads the files listed in
`YoMissingRecipes.toc`, in that order, and there is nothing to build. Each file
starts with `local ADDON, ns = ...` and shares state through `ns`.

The game's own interface code is the reference for how the profession window
works. Read it in [Gethe/wow-ui-source](https://github.com/Gethe/wow-ui-source),
branch `forever`, especially `Blizzard_Professions` and
`Blizzard_ProfessionsTemplates`.

## Tooling

- World of Warcraft: Forever, the modern client (Interface 16001), to try the
  addon in the game.
- [LuaJIT](https://luajit.org/) 2.1, for the tests.
- [uv](https://docs.astral.sh/uv/), whose `uvx` runs the Markdown formatter
  rumdl.

## Build and Test Commands

Run these from the repository root. `<AddOns>` stands for the game's
`_forever_\Interface\AddOns` folder.

- `luajit tests/locales.lua`: checks the translations.
- `luajit tests/harness.lua YoMissingRecipes_Data zhTW Horde`: the headless
  test of the addon, with the data addon in `YoMissingRecipes_Data`. The
  arguments after the data folder are the game language, the faction and an
  optional mode: `fallback` takes the game's recipe list away so that the side
  pane shows, and `nodata` takes the data addon away.
- `uvx rumdl@0.4.2 fmt .` and `uvx rumdl@0.4.2 check .`: format and check the
  Markdown files.

To try the addon in the game, link its folder and its data addon's folder into
`<AddOns>` once, then `/reload` in the game after each change. The game finds
addons only at the top of `<AddOns>`, so the data addon needs a link of its
own. In PowerShell:

```powershell
New-Item -ItemType Junction -Path "<AddOns>\YoMissingRecipes" -Target "<repository>"
New-Item -ItemType Junction -Path "<AddOns>\YoMissingRecipes_Data" -Target "<repository>\YoMissingRecipes_Data"
```

To try a worktree, point the links at the worktree instead, and back again when
you are done.

## Testing Instructions

- `tests/harness.lua` stands in for the game. It stubs the client's API and
  rebuilds the parts of the profession window the addon works with, as the
  game's interface code builds them: the recipe list's tree data provider and
  scroll box, and the Filter menu. It then loads the addon, opens each
  profession with the real recipe data, and checks the rows, their order,
  tooltips, clicks, filters, search and saved settings. It also checks that
  the addon adds no page to the game's Settings panel and no slash command.
- When the addon starts using another part of the game's interface, add it to
  the harness the way the game's code builds it, and add checks for it.
- Check each thing once. Repeat a check for another profession, recipe or
  setting only when the addon does something different there.
- Before you commit, run the harness with `zhTW Horde`, `enUS Alliance`,
  `zhTW Horde fallback` and `zhTW Horde nodata`.
- `tests/locales.lua` fails when a translation lacks a text the code uses,
  keeps a text the code no longer uses, or changes the placeholders (`%d`,
  `%s`, `%.1f`) of a text.
- The harness cannot show how the rows look or whether the game's code is
  tainted. After changes to `List.lua`, `ListView.lua` or `Pane.lua`, try the
  addon in the game as well, and craft something from the list to be sure.

## Security Considerations

- Never taint the game's secure code. Do not replace or wrap the game's
  functions or frames' scripts; use `hooksecurefunc`, `HookScript`, callbacks
  and `Menu.ModifyMenu`. The rows added to the recipe list carry no
  `recipeInfo`, so the game's selection, crafting and search code leaves them
  alone.
- Check that each part of the game's interface exists before using it, and
  fall back to the side pane when it doesn't. The game's interface changes
  with patches.
- Call the client's API through `pcall` where a failure would break the
  profession window, and report errors through `geterrorhandler()`.

## Code Style

- Do not add unnecessary comments; follow the Linux kernel's practice. Explain
  what a change does and why in the commit message, not in comments. Comment
  only where the code truly needs it, such as an odd-looking workaround that
  someone could break while refactoring without knowing why it is there.
- Indent with four spaces. Keep everything `local` or in `ns`; the only
  globals are `YoMissingRecipesDB` and the side pane's frame name, and the data
  addon's `YoMissingRecipesData`.
- Every text a player sees goes through `L["..."]`, keyed by its English text.
  When you add or change one, add it to every file in `Locales/` and run
  `luajit tests/locales.lua`.
- Use the game's names wherever the client knows them, such as recipe, item,
  zone, faction and quest names, so that they show in the player's language.

### Logging

Keep each log message short: a label, not a sentence.

- Start every message with a lowercase letter and do not end it with a period.
  Write `device not responding`, not `The device was not responding.`
- Exception: keep the original casing of a first word that is an acronym
  (`GPIO`, `UART`, `I2C`, `SPI`), an identifier, or a proper noun such as a
  brand name (`Linux`).

Messages the addon prints in the chat frame for the player are interface text,
not logs: write them as sentences and translate them.

## Workflow

- Make changes only in a git worktree of your own, never in the main checkout.
  Several AI sessions may work in the same file system at once, and their edits
  to a shared checkout would collide. Create a worktree with
  `git worktree add .agents/worktrees/<branch> -b <branch> origin/main`, work
  and commit there, and remove it with `git worktree remove` once the branch is
  merged. The repository's `.gitignore` excludes `/.agents/worktrees/`, so
  worktrees never show up as untracked files; keep that entry.
- Never commit directly to the default branch; create a feature branch instead
  (see [Branches](#branches)).
- Run the formatters before committing: `uvx rumdl@0.4.2 fmt .` for Markdown,
  then `uvx rumdl@0.4.2 check .` for what it cannot fix itself. rumdl uses its
  default rules unless the repository root contains a configuration file
  (`.rumdl.toml`, `rumdl.toml`, or a `[tool.rumdl]` section in
  `pyproject.toml`); add one to customize the rules.
- rumdl is pinned to version 0.4.2, its latest release when the project
  started. A new version can format the same files differently, so that an
  unpinned run would reformat files nobody changed. Bump the version only on
  purpose, in a commit of its own that also holds the reformatted files.
- Run formatters only over the files this repository owns, never over vendored
  code such as Git submodules or third-party directories. Exclude those paths
  in the formatter's configuration, such as `exclude` in `.rumdl.toml`, so
  that a plain run leaves them alone.

### Commits

- Write commit messages in the Conventional Commits format, using types such
  as `feat`, `fix`, `docs`, `chore`, and `refactor`. Other types are allowed
  when none of these fits. For guidance on writing good messages, see
  [Git commit message](https://github.com/joelparkerhenderson/git-commit-message)
  and [How to Write a Git Commit Message](https://cbea.ms/git-commit/).
- The first commit of the repository is an empty `chore: add placeholder`
  commit on the default branch. Keep it empty and never rewrite it. Every
  branch starts from it or from a later commit on the default branch.

### Branches

- Do not use a forward slash in a branch name; the slash already separates the
  remote name from the branch name, as in `origin/main`.
- Name feature branches `<type>-<description>`, where `<type>` is a
  Conventional Commits type, for example `docs-readme`.
- Prefix branches that are meant for pull requests with `pr-`, for example
  `pr-feat-flash-skip` or `pr-fix-crash-on-boot`. The prefix makes it easy to
  find and delete pull request branches that were left behind after merging.

### Pull Requests

- If the pull request belongs to a ticket in an issue tracker such as Jira,
  start the title with the ticket ID followed by a short summary, for example
  `FW-1000 Add WROVER support`, so that the tracker can link the pull request
  to the ticket. Separate multiple IDs with spaces, as in
  `FW-1000 FW-1001 Add WROVER support`, but a pull request that spans several
  tickets is usually a sign that it should be split; prefer one ticket per pull
  request.
- Pull request titles do not use the Conventional Commits format; the commit
  messages inside the pull request still do.
- Request reviews from the code owners listed in `CODEOWNERS`, excluding
  yourself if you are the author.

### Releases

- When a change alters what the CurseForge page says, update
  [CurseForge Listing](curseforge.md) in the same change, and paste its
  description into the project's settings on CurseForge after the release.
- Put the changelog in the release itself, such as a GitHub release, so that
  whoever downloads a version reads what changed in it on the same page.
- List the changes since the previous release, grouped by kind, such as
  Fixed, Added, Changed, and Documentation. Describe each change by what it
  means for the people who use the project, not by its commits, and link the
  pull request it came in.
- End the notes with a link that compares the previous release with this one,
  such as `https://github.com/<owner>/<repo>/compare/v1.0.1...v1.0.2`.
- Attach what the release ships, such as built programs, and say which
  systems each file is for.
- Raise `## Version` in `YoMissingRecipes.toc` and
  `YoMissingRecipes_Data/YoMissingRecipes_Data.toc` in the release's own
  commit. The two always ship together.
- Tag the release `v<version>`, such as `v0.3.0`, with `git tag -a` (the
  packager reads annotated tags), and push the tag. That runs
  `.github/workflows/release.yml`: the
  [BigWigs packager](https://github.com/BigWigsMods/packager) builds the zip as
  `.pkgmeta` says, with `YoMissingRecipes_Data` as a folder of its own, uploads
  it to the CurseForge project that `## X-Curse-Project-ID` in
  `YoMissingRecipes.toc` names, and attaches it to a GitHub release of the tag.
  It needs the repository secret `CF_API_TOKEN`, a CurseForge API token. A tag
  with `alpha` or `beta` in it uploads an alpha or beta file. The packager
  writes the commits since the previous tag as the changelog; replace the
  GitHub release's notes with the ones above.

[Back to the README](../README.md)

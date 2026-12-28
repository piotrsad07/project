---
name: update-vault-notes
description: Update the Obsidian vault (Claude notes, then the user's Settlement Game notes) after a change, even when the Obsidian app or its MCP is not running. Use after any step that adds, moves or changes features, files, tests or controls.
---

# Update the vault notes

The vault is `C:\Users\48667\Desktop\projekt\settlement-game\Banners over Thornvale`. The Obsidian MCP only works while the app is open; otherwise edit the Markdown files directly. This is allowed because the vault is the sibling folder named in CLAUDE.md.

## Read little
- Work from what this session changed. Use `git log` and `git diff` only for changes made elsewhere (merge, cloud).
- Never read a whole note. Grep `^## ` (with line numbers) in the area file, then Read only the sections you will change (offset and limit). In `index.md` and `Start here.md`, Grep for the line and read a few lines around it.
- Never Read `Mind map.canvas`; the Python script below loads and edits it.
- Collect all changes first, edit each section once, and don't re-read after editing. No subagents.

## Cloud threads
The vault is on my PC, so a cloud thread can't reach it unless my PC is connected. Don't write copies of the notes somewhere else. A stage part leaves the notes to the merge; any other step says in its report that the notes are still to do, and saves the commit in project memory so the next connected session updates them from `git log`.

## Claude notes (`Claude notes/`), every change
- One `## Feature` section per feature in the area file (`world`, `buildings`, `settlers`, `work`, `village`, `screen`, `saving`, `dev`): terse rules, then `files`, `T:` tests, `!` gotchas, TODO, UNPLAYED. No history; remove what is no longer true.
- New feature: add the section and its name under Topics in `index.md`. A new data number also goes in "Where a number lives".

## User's notes (`Settlement Game/`), only when what the player sees changes
- Feature notes live in `Features/<area>/`: a plain sentence under the title, `Back to [[Code map]]`, `## What it does` in plain language, `## What's next`. Code detail belongs in Claude notes, not here.
- Not tried in the game yet = frontmatter `playtested: false` (To playtest view of `Features.base`); remove it, and UNPLAYED, once the user has tried it.
- New feature: note, line in `Start here.md`, file card in `Mind map.canvas` inside the area's group (edit the JSON with a small Python script, ids unique).

## Finish
1. After all edits, from the project folder run `python .claude/scripts/check_notes.py` once and fix what it lists; run it again only if it listed something.
2. Say in the step report which notes changed.

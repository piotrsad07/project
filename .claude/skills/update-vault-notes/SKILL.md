---
name: update-vault-notes
description: Update the Claude notes in the Obsidian vault after a change, even when the Obsidian app or its MCP is not running. Use after any step that adds, moves or changes features, files, tests or controls.
---

# Update the vault notes

The vault is `C:\Users\48667\Desktop\projekt\settlement-game\Banners over Thornvale`. The Obsidian MCP only works while the app is open; otherwise edit the Markdown files directly. This is allowed because the vault is the sibling folder named in CLAUDE.md.

## Read little
- Work from what this session changed. Use `git log` and `git diff` only for changes made elsewhere (merge, cloud).
- Never read a whole note. Grep `^## ` (with line numbers) in the area file, then Read only the sections you will change (offset and limit). In `index.md`, Grep for the line and read a few lines around it.
- Write only in `Claude notes/`. Don't create or update notes in `Settlement Game/`.
- Collect all changes first, edit each section once, and don't re-read after editing. Haiku helpers may do the reading; the main session writes the notes itself.

## Cloud threads
The vault is on my PC, so a cloud thread can't reach it unless my PC is connected. Don't write copies of the notes somewhere else. A stage part leaves the notes to the merge; any other step says in its report that the notes are still to do, and saves the commit in project memory so the next connected session updates them from `git log`.

## Claude notes (`Claude notes/`), every change
- One `## Feature` section per feature in the area file (`world`, `buildings`, `settlers`, `work`, `village`, `screen`, `saving`, `dev`): terse rules, then `files`, `T:` tests, `!` gotchas, TODO, UNPLAYED. No history; remove what is no longer true.
- New feature: add the section and its name under Topics in `index.md`. A new data number also goes in "Where a number lives".

## Finish
1. After all edits, from the project folder run `python .claude/scripts/check_notes.py` once and fix what it lists; run it again only if it listed something.
2. Say in the step report which notes changed.

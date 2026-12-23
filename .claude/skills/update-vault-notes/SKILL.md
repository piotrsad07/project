---
name: update-vault-notes
description: Update the Obsidian vault (Settlement Game notes, Code map, Mind map canvas) after a change, even when the Obsidian app or its MCP is not running. Use after any step that adds, moves or changes features, files, tests or controls.
---

# Update the vault notes

The vault is the folder `C:\Users\48667\Desktop\projekt\settlement-game\Banners over Thornvale\Settlement Game`. The Obsidian MCP only works while the Obsidian app is open (port 27124). If it refuses the connection, edit the Markdown files directly: they are plain files. This is allowed because the vault is the sibling folder named in CLAUDE.md.

## Rules
- One feature = one note in `Features/<area>/` (World and movement, Buildings, Settlers, Work, Village life, Screen and menus, Saving, Under the hood) with the parts What it does, Files, Tests, What's next, and frontmatter `tags`, `area` (the folder name), `status`.
- Under the title, one plain sentence for a player (no code names), then the `Back to` line. Code detail goes under Files.
- Not tried in the game yet = frontmatter `playtested: false` (the To playtest view of `Features.base`); remove the line once the user has tried it. Leave out an empty What's next.
- A new feature gets its own note; a small addition to an existing topic goes into that topic's note. Joined notes have a `###` heading per old topic (link: `[[Note#Topic|Topic]]`). Don't add history sections ("UI step 2", "moved from ..."): change the part it belongs to.
- Every note links back with `Back to [[Code map]]` and names related notes as `[[wikilinks]]`.
- A new note needs: its line in `Code map.md` under its area, its line in `Start here.md` (the same plain sentence), and a file card in `Mind map.canvas` inside that area's group box.
- Shared code is described once, in the note that owns it; other notes link to it.

## Steps
1. Read `Code map.md`, then only the notes of the features you changed.
2. Update What it does, Files and Tests of those notes. Remove statements that are no longer true (numbers, "labels only", "not built").
3. Keep the feature's line in `Code map.md` right (main files, first tests). New feature: create the note and its line; a new data number also goes in "Where does X live?".
4. Mind map: edit the JSON with a small Python script (json.load, append a `{"type":"file","file":"Settlement Game/Features/<area>/<Name>.md",...}` node of size 300x60 inside the group's box, check ids stay unique, json.dump with tab indent). A new area needs a new `group` node and one edge from the hub card.
5. From the project folder run `python .claude/scripts/check_notes.py` and fix what it lists.
6. Say in the step report which notes changed.

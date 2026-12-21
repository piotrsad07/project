---
name: update-vault-notes
description: Update the Obsidian vault (Settlement Game notes, Code map, Mind map canvas) after a change, even when the Obsidian app or its MCP is not running. Use after any step that adds, moves or changes features, files, tests or controls.
---

# Update the vault notes

The vault is the folder `C:\Users\48667\Desktop\projekt\settlement-game\Banners over Thornvale\Settlement Game`. The Obsidian MCP only works while the Obsidian app is open (port 27124). If it refuses the connection, edit the Markdown files directly: they are plain files. This is allowed because the vault is the sibling folder named in CLAUDE.md.

## Rules (from CLAUDE.md)
- One feature = one note in `Features/` with the parts What it does, Files, Tests, What's next, and frontmatter `tags`, `area`, `status`. Never add a new feature as a section in another note.
- Every note links back with `Back to [[Code map]]` and names related notes as `[[wikilinks]]`.
- A new note needs: a link in `Code map.md` under its area, and a file card in `Mind map.canvas` inside that area's group box.
- Shared code is described once, in the note that owns it.

## Steps
1. Read `Code map.md`, then only the notes of the features you changed.
2. Update What it does, Files and Tests of those notes. Remove statements that are no longer true (numbers, "labels only", "not built").
3. New feature: create the note, add it to `Code map.md` ("Features" list and, if it is a new data number, "Where does X live?").
4. Mind map: edit the JSON with a small Python script (json.load, append a `{"type":"file","file":"Settlement Game/Features/<Name>.md",...}` node of size 300x60 inside the group's box, check ids stay unique, json.dump with tab indent). A new area needs a new `group` node and one edge from the hub card.
5. Say in the step report which notes changed.

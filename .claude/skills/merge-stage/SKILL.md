---
name: merge-stage
description: Wrap up a finished round (one or two roadmap stages) built on main - full tests, What is new, notes, push. Use when I say "merge stage N" or when all parts of an approved stage are built.
---

# Finish a round

My yes to the plans already covers this and the push. Stop and ask if a test fails or a plan has to change. All parts are already committed on `main` in the main game folder: there is no branch to merge and no folder to delete.

## Steps
1. Read the project memory notes for this round (marked "read before merging").
2. In the main game folder: `git status`, then `git pull --ff-only`. Never overwrite uncommitted work. If `project.godot` only has Godot's input-entry rewrite, put it in a named stash and keep it. Leave backup folders. No force-push, no history rewriting.
3. Add What is new (with the next version number) and Help lines in `data/guide.tres`, take screenshots of the new screens and look at them, and clear script warnings you can find (ask me to check the Błędy tab for the rest).
4. Don't run the full set on my PC: GitHub runs it on every push to `main`.
5. Commit, push `main`, and wait for the GitHub test run. If a test fails, stop and ask me; for `test_speed`, first check whether the commit before the round fails too and say so.
6. Mark the stages in the roadmap doc (project memory says where; there are two roadmaps, so check which).
7. Update the Claude notes (skill `update-vault-notes`) for everything since the last notes update, and the overview page `C:\Users\48667\Desktop\projekt\settlement-game\project-overview\index.html` (version, date, counts, finished stages, roadmap, known faults).
8. Tidy project memory: move lasting facts into the lasting notes, delete the round's notes, and update the current state.
9. Report: the version, the commit, the test result, what to try in the game, and anything not done. Ask the coordinator to close the part threads.

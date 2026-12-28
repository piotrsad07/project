---
name: merge-stage
description: Merge the finished branches of one or two roadmap stages into main, check them, and bring my PC folder and notes up to date. Use when I say "merge stage N" or when all parts of an approved stage are built.
---

# Merge a stage

My yes to a stage's plans already covers this merge and the push, as long as every test passes. Stop and ask only if a test fails for a reason the approved plans can't fix, or a plan has to change. Merge two stages at once where possible. No extra agents unless I ask.

## Steps
1. Read the project memory notes for these branches (stage notes marked "read before merging"). They list known clashes.
2. `git fetch`, start from the newest `origin/main` on one branch, and merge the local part branches one by one. Settle clashes so both features keep working. No force-push, no history rewriting.
3. Run the merge set (skill `run-all-tests`). If `test_speed` fails, compare with main before blaming the merge.
4. Add What is new (with the next version number) and Help lines in `data/guide.tres`.
5. Take screenshots of the new screens and look at them. Clear script warnings you can find; ask me to check the Błędy tab for the rest.
6. Run the merge set again if steps 4 or 5 changed anything, then push main. Check that the GitHub test run passes.
7. Mark the stages in the roadmap doc (project memory says where; there are two roadmaps, so check which).
8. Main game folder and notes: `git status` first. Never overwrite uncommitted work or copy files in. If `project.godot` only has Godot's input-entry rewrite, put it in a named stash and keep it. Leave backup folders. Then `git pull --ff-only`, and update both sets of notes (skill `update-vault-notes`) for everything since the last notes update. Stop and tell me if it can't fast-forward.
   Then delete each merged branch and its folder (`git worktree remove`, then `git branch -d`, and its GitHub copy if it has one). Keep any folder with uncommitted or unmerged work and tell me.
   Also update the overview page `C:\Users\48667\Desktop\projekt\settlement-game\project-overview\index.html` (version, date, counts, finished stages, roadmap, known faults).
9. Tidy project memory: move lasting facts into the lasting notes, delete the merged branches' notes, and update the current state.
10. Report: the version, the commit, the test result, what to try in the game, and anything not done. Ask the project chat to close the part threads.

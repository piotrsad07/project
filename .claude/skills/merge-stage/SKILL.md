---
name: merge-stage
description: Merge the finished branch of a round (one or two roadmap stages) into main, check them, and bring my PC folder and notes up to date. Use when I say "merge stage N" or when all parts of an approved stage are built.
---

# Merge a stage

My yes to the plans already covers this merge and the push. Stop and ask if a test fails or a plan has to change. A round (one stage, or two run together) has one branch in its own folder.

## Steps
1. Read the project memory notes for this round (marked "read before merging").
2. In the main game folder: `git status`, then `git pull --ff-only`. Never overwrite uncommitted work or copy files in. If `project.godot` only has Godot's input-entry rewrite, put it in a named stash and keep it. Leave backup folders. Then in the round's folder merge `main` into the branch. No force-push, no history rewriting.
3. In the round's folder add What is new (with the next version number) and Help lines in `data/guide.tres`, take screenshots of the new screens and look at them, clear script warnings you can find (ask me to check the Błędy tab for the rest), and commit.
4. Run the full set once (skill `run-all-tests`). If a test fails, stop and ask me; for `test_speed`, first check whether `main` fails too and say so.
5. In the main game folder merge the branch and push `main`. Check that the GitHub test run passes.
6. Mark the stages in the roadmap doc (project memory says where; there are two roadmaps, so check which).
7. Update the Claude notes (skill `update-vault-notes`) for everything since the last notes update, and the overview page `C:\Users\48667\Desktop\projekt\settlement-game\project-overview\index.html` (version, date, counts, finished stages, roadmap, known faults).
8. Delete the merged branch and its folder (`git worktree remove`, then `git branch -d`). Keep a folder with uncommitted or unmerged work and tell me.
9. Tidy project memory: move lasting facts into the lasting notes, delete the round's notes, and update the current state.
10. Report: the version, the commit, the test result, what to try in the game, and anything not done. Ask the project chat to close the part threads.

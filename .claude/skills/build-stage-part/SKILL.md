---
name: build-stage-part
description: Build one part of a roadmap stage on its own branch - plan, wait for my yes, build, run the related tests, and leave a note for the merge. Use when a thread's job is one part or feature of a stage.
---

# Build one part of a stage

No extra agents unless I ask. One part per thread. Work on my PC, not in the cloud. Plans may be made in several threads side by side, but only one thread writes code at a time.

In a project thread, keep `hearthbot` calls few: post the plan, questions that block you and the final report. Update the progress checklist only when the plan is approved, the build is done and the tests are done.

## 1. Plan
- Read only the roadmap item and the notes on this area: Grep for the heading, then Read just that section (offset and limit). Do the same with source files: Grep for the function, read those lines, and don't re-read what you already have.
- Post a short plan in plain language and wait: what I will see in the game, which files and data change, the tests, and any question only I can answer. Say which other parts touch the same files.
- Then carry it out without asking again. Ask only if the plan has to change.

## 2. Build
- Start coding only when the thread coding before you is finished. If you can't tell, ask the project chat.
- `git fetch`, then make the branch in its own folder beside the main game folder: `git worktree add ../<part-name> -b <part-name> origin/main`. If this part shares code with a part already built, start from that branch instead and say so.
- Follow CLAUDE.md: rules in `/logic`, numbers in `/data`, player actions as Commands (skills `add-player-command`, `add-game-definition`, `write-logic-tests`).
- Don't edit What is new, Help or the roadmap: the merge does that once.

## 3. Check and hand over
- `git fetch`, then `SUITE=changed` once (skill `run-all-tests`). After a fix, rerun only the tests that failed. Never the full set on a branch.
- Commit by file name in the branch folder. Don't push: the stage merge pushes main.
- Save one short project memory note marked "read before merging": branch, what it adds, likely clashes, anything left open.
- Report in plain language: what it does, the test result, and what to try after the merge.

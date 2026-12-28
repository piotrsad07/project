---
name: build-stage-part
description: Build one part of a roadmap stage on the round's shared branch - plan, wait for my yes, build, run the related tests, and leave a note for the merge. Use when a thread's job is one part or feature of a stage.
---

# Build one part of a stage

One part per thread: the same thread plans its part and later builds it. All parts of a round (one stage, or two run together) share one branch in one folder.

In a project thread, keep `hearthbot` calls few: post the plan, questions that block you and the final report. Update the progress checklist only when the plan is approved, the build is done and the tests are done.

## 1. Plan
- Read only the roadmap item and the notes on this area: Grep for the heading, then Read just that section (offset and limit). Do the same with source files: Grep for the function, read those lines, and don't re-read what you already have.
- Post a short plan in plain language and wait: what I will see in the game, which files and data change, the tests, and any question only I can answer. Say which other parts touch the same files.
- Nothing is built before my yes. Then carry it out without asking again; ask only if a test fails or the plan has to change.

## 2. Build
- Start coding only when the thread coding before you is finished. If you can't tell, ask the project chat.
- The first part to build makes the round's branch and folder beside the main game folder: `git fetch`, then `git worktree add ../stage-<N> -b stage-<N> origin/main`. Later parts work in that same folder, after `git status` shows it clean.
- Follow CLAUDE.md: rules in `/logic`, numbers in `/data`, player actions as Commands (skills `add-player-command`, `add-game-definition`, `write-logic-tests`).
- Don't edit What is new, Help or the roadmap: the merge does that once.

## 3. Check and hand over
- `BASE=HEAD SUITE=changed` once before committing, so only this part's changes pick the tests (skill `run-all-tests`). After a fix, rerun only the tests that failed. Never the full set here.
- Commit by file name in the round's folder. Don't push: only `main` is pushed, at the merge.
- Save one short project memory note marked "read before merging": part, what it adds, likely clashes, anything left open.
- Report in plain language: what it does, the test result, and what to try after the merge. The thread that builds the last part then merges (skill `merge-stage`).

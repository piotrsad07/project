---
name: build-stage-part
description: Build one part of a roadmap stage on its own branch - plan, wait for my yes, build, run the related tests, and leave a note for the merge. Use when a thread's job is one part or feature of a stage.
---

# Build one part of a stage

No extra agents unless I ask. One part per thread.

## 1. Plan
- Read the roadmap item and the vault or memory notes on the same area. In a cloud thread without my PC, read the code instead of the vault.
- Post a short plan in plain language and wait: what I will see in the game, which files and data change, the tests, and any question only I can answer. Say which other parts touch the same files.
- Then carry it out without asking again. Ask only if the plan has to change.

## 2. Build
- Branch from the newest `origin/main`. If this part shares code with a part already built, start from that branch and say so.
- Follow CLAUDE.md: rules in `/logic`, numbers in `/data`, player actions as Commands (skills `add-player-command`, `add-game-definition`, `write-logic-tests`).
- Don't edit What is new, Help or the roadmap: the merge does that once.

## 3. Check and hand over
- `git fetch`, then `SUITE=changed` (skill `run-all-tests`). Never the full set on a branch.
- Commit by file name and push this branch, never main.
- Save one short project memory note marked "read before merging": branch, what it adds, likely clashes, anything left open.
- Report in plain language: what it does, the test result, and what to try after the merge.

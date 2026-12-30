---
name: build-stage-part
description: Build one part of a roadmap stage straight on main - plan, wait for my yes, build, run the related tests, commit, push and leave a note for the round wrap-up. Use when a thread's job is one part or feature of a stage.
---

# Build one part of a stage

One part per thread: the same thread plans its part and later builds it. All parts of a round (one stage, or two run together) are built on `main` in the main game folder, one after another.

In a project thread, keep `hearthbot` calls few: post the plan, questions that block you and the final report. Update the progress checklist only when the plan is approved, the build is done and the tests are done.

## 1. Plan
- Read only the roadmap item and the notes on this area: Grep for the heading, then Read just that section (offset and limit). Do the same with source files: Grep for the function, read those lines, and don't re-read what you already have.
- Post a short plan in plain language and wait: what I will see in the game, which files and data change, the tests, and any question only I can answer. Say which other parts touch the same files.
- Nothing is built before my yes. Then carry it out without asking again; ask only if a test fails or the plan has to change.

## 2. Build
- Start coding only when the thread coding before you is finished. If you can't tell, ask the coordinator.
- Work in the main game folder, on `main`: no branch and no extra folder. First `git status` (never overwrite uncommitted work) and `git pull --ff-only`.
- Follow CLAUDE.md: rules in `/logic`, numbers in `/data`, player actions as Commands (skills `add-player-command`, `add-game-definition`, `write-logic-tests`).
- Don't edit What is new, Help or the roadmap: the round wrap-up does that once.

## 3. Check and hand over
- Once before committing, run only this part's new tests and the key ones: `bash .claude/scripts/run_all_tests.sh .claude/test_summary.txt '^(test_definitions|test_game_state|test_save_load|test_new_game|test_scrolls_in_main|test_ui_fits|<new tests>)$'`. After a fix, rerun only the tests that failed. Never the full set here.
- Commit by file name, then `git push origin main`. No force-push.
- Save one short project memory note marked "read before merging": part, what it adds, likely clashes, anything left open.
- Report in plain language: what it does, the test result, the commit, and what to try. The thread that builds the last part then does the wrap-up (skill `merge-stage`).

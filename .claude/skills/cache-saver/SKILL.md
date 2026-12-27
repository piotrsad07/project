---
name: cache-saver
description: How to spend as few tokens as possible on this project. Load it at the start of every session and project thread, before reading files, and when I ask why something used so much.
---

# Cache saver (usage saving)

I am on a tight budget and prefer slower work over higher usage. Never save by skipping a required test, a plan or a `git status`.

## What costs the most
Measured on five finished threads of this project (Sonnet 5.6, December 2026):

| Part of the cost | Share | Price against a re-read |
|---|---|---|
| New text entering the conversation (files, tool output, screenshots) | 47-68% | 40x |
| Re-reading the conversation at every step | 17-37% | 1x |
| What Claude writes, thinking included | 10-18% | 100x |

So: **bring in less first**, then take fewer steps, then write less.
After an hour without activity the whole conversation is charged again as new text. That was roughly a quarter to a third of the cost of the big threads.

## 1. Bring in less
- Order: the feature's section in the Claude notes (when my PC is reachable), then grep, then only the lines you need. Never a whole big file: `scripts/main.gd` and `ui/theme/thornvale_theme.tres` are about 60 KB each; `ui/building_panel.gd`, `logic/worker.gd`, `logic/game_state.gd` and `logic/worker_system.gd` about 30 KB each.
- Leave `addons/` out of every code search. It is a plugin, not the game.
- Limit output you can't predict: `git diff --stat` first, `grep -l` or `| head -n 40`, no whole logs, `.tscn`, `.tres` or JSON.
- Don't re-read a file you just read or edited, and don't check what a tool already confirmed.
- Tests: `bash .claude/scripts/run_all_tests.sh .claude/test_summary.txt '^(test_a|test_b)$'` prints only the failures and catches script errors. Don't pipe a test through `grep`: that hides its exit code.
- Screenshots: only for a change I will see, cropped to it, one look per fix.
- Web pages: search first, then open the one page that answers the question.

## 2. Fewer steps
- Send reads, searches and commands that don't depend on each other together.
- Make all edits to a file in one go, then test once. Not edit, test, edit, test.
- While fixing, re-run only the tests that failed. The wide set runs once, at the end (`run-all-tests`).

## 3. Waiting for me
- I may answer hours later. Before posting a plan, read only what the plan needs; read the rest after my yes.
- Put all questions in one message.
- Finish everything that doesn't need me (tests, commit, notes) before you stop.

## 4. One job per conversation
- New job, or a second topic: tell me to type /clear or start a new thread. The same after a break of over an hour if the conversation is long (about 40 steps or 150k tokens).
- A small follow-up on the same job within the hour stays where it is.
- /compact only when the same job must go on.
- A bug check covers what changed since the last one. The whole-game check, including its 44 fixes, cost about 13 times as much as merging two stages.

## 5. Model and helpers
- Opus costs twice as much as Sonnet for everything. Suggest Sonnet for building from an approved plan, small edits and warnings; Opus for planning and hard logic.
- Changing the model charges the whole conversation again, so suggest it only at the start or right after /clear. In Claude Code with `opusplan`, go into plan mode once, early, and leave it once (OpenCode has no `opusplan`).
- Helpers: in OpenCode use the free ones in `.opencode/agents/` for searches across files and single tests, so long reads stay out of this conversation. In Claude Code only when I ask, and never on Opus.

## 6. Write less
- Report the result, what to try in the game and the commit. No recaps, no pasted files or diffs.
- CLAUDE.md is loaded in every session and memory is listed in every thread. Keep feature details in the vault, and delete a branch's memory note once it is merged.

## When I ask what something cost
- On my PC: `/usage` (cost, cache misses and tips) and `/context` (what fills the conversation).
- In a project thread: `get_session` from the claude-code-remote tools shows the size, and the cost once a turn has ended. The numbers are estimates.
- Name the biggest cause and one thing to do differently.

---
name: cache-saver
description: How to spend as few tokens as possible on this project. Load it at the start of every session and project thread, before reading files, and when I ask why something used so much.
---

# Cache saver (usage saving)

Tight budget: prefer slower work over higher usage. Never save by skipping a required test, a plan or a `git status`.

New text entering the conversation costs the most (40x a re-read; Claude's own writing 100x). So bring in less first, then take fewer steps, then write less. After an hour idle the whole conversation is charged again.

## Bring in less
- Order: the feature's section in the Claude notes, then grep, then only the lines you need. Never a whole big file: `scripts/main.gd` and the theme `.tres` are about 60 KB; `building_panel.gd`, `worker.gd`, `game_state.gd`, `worker_system.gd` about 30 KB.
- Leave `addons/` out of code searches.
- Limit unpredictable output: `git diff --stat` first, `grep -l` or `| head`, no whole logs, `.tscn`, `.tres` or JSON.
- Don't re-read what you just read or edited, or check what a tool already confirmed.
- Tests: `bash .claude/scripts/run_all_tests.sh .claude/test_summary.txt '^(test_a|test_b)$'` prints only failures. Don't pipe a test through `grep`: that hides its exit code.
- Screenshots only for a change I will see, cropped, one look per fix. Web: search first, open one page.

## Fewer steps, less writing
- Send independent reads and commands together. Make all edits to a file at once, then test once; while fixing, re-run only the failed tests.
- Read only what a plan needs before posting it. Ask all questions in one message, and finish what doesn't need me before stopping.
- Report the result, what to try in the game and the commit. No recaps or pasted diffs. Feature details go in the vault, not CLAUDE.md or memory.

## One job per conversation
- New job, second topic, or a break over an hour in a long conversation (about 150k tokens): tell me to /clear or start a new thread. /compact only if the same job must go on.
- A bug check covers only what changed since the last one (the whole-game check cost about 13x a two-stage merge).

## Model
- Opus costs twice Sonnet: Sonnet for building from an approved plan, small edits and warnings; Opus for planning and hard logic.
- Changing model recharges the conversation, so suggest it only at the start or after /clear (with `opusplan`, enter and leave plan mode once). Lowering `/effort` is always safe.

## When I ask what something cost
- On my PC: `/usage` and `/context`. In a project thread: `get_session` (claude-code-remote tools), estimates.
- Name the biggest cause and one thing to do differently.

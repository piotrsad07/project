---
name: cache-saver
description: The one usage-saving skill for this project - fewer steps, small tool outputs, no re-reads, short answers, cheap helpers, and an early /clear. Use in every session and project chat, and when I ask why a session used so many tokens.
---

# Cache saver (usage saving)

Sir is on a tight budget and prefers slower work over higher usage.

Every step (each tool call) makes the model read the whole conversation again from the cache: CLAUDE.md, the tool list, every file and output so far. Cache-read cost is roughly **conversation size x number of steps**. Shrink both.

## 1. Fewer steps
- When several reads, searches or commands don't depend on each other, send them together in one message, not one after another.
- Make all edits to one file in one go where possible; don't edit, check, edit, check.
- Don't take a step just to confirm something a tool already reported (an Edit that succeeded doesn't need a re-read).

## 2. Keep big output out of the conversation
- Find the lines first (Grep with a tight pattern), then Read only that range with `offset`/`limit`. Never read a whole large file to find one function.
- Cut shell output: `| head -n 40`, `| grep`, `--quiet`, `--stat`. Never print a whole log, a whole `.tscn`/`.tres` or a long JSON.
- Run single tests through the `test-runner` agent (it reports failures only; wider sets use the `run-all-tests` skill), or pipe a headless run through `grep -E "FAIL|ERROR|passed"`.
- Don't paste files or long diffs back into replies; name the file and the lines.
- Keep answers short: the result, what to test, and the commit hash. No recaps of earlier work.
- While fixing, run only the tests for the changed files; run the set from `run-all-tests` once at the end.

## 3. Read once
- Never re-read a file you just read or edited.
- Read the feature's section in the vault's Claude notes (start at `Claude notes/index.md`) first and open only the files it names; don't explore the code to rediscover what the note says.
- Don't scroll back through old conversation; CLAUDE.md, the notes and the files are the source of truth.

## 4. Wide searches go to one helper
- A search over many files goes to one `code-explorer` agent with a precise question; only its short answer enters this conversation. Don't spawn helpers for one or two lookups (each helper starts cold and costs its own tokens).
- Pick the cheapest helper that can do the job: `quick-search` (Haiku) for a single lookup or short summary, `code-explorer` (Haiku) for following several systems, `test-runner` (Haiku) for single test runs. Never give a helper an Opus model.

## 5. Reset early
- After a finished step, or once the session passes about 30 steps or wanders into a second topic, tell Sir: "Type /clear (or start a new thread) before the next step; CLAUDE.md and the notes reload by themselves."
- Use /compact only when the current step must continue; /clear is cheaper.
- In claude.ai project chats, start a new thread for each new step instead of continuing a long one.
- For small edits, questions or warning fixes, suggest a cheaper model (`/model sonnet`, haiku for trivial ones); keep the big model for planning and tricky logic.

## 6. Keep always-loaded files small
- CLAUDE.md is read on every step. Keep it to rules and pointers; feature details go in the Obsidian feature notes, never back into CLAUDE.md.

## Checking
- `/cost` shows the session's tokens.

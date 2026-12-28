---
name: finish-step
description: Wrap up a finished step of work - run its tests, update the vault notes, explain the change in plain language, list what to test in the game, then commit and push the step. Use at the end of every finished step, or when I say "wrap up" or "finish".
---

# Finish a step

Claude commits and pushes each finished step itself.

## Steps
1. Run the tests with the `run-all-tests` skill. After any change, run `SUITE=changed` before committing; only a round's merge runs the full set. `test_year` (2 to 3 minutes) may be skipped when the step doesn't impact gameplay (third argument `test_year`). Gameplay = any change in `/logic` (except read-only HUD helpers that never change the game, such as `SettlementSummary` and `ResourcePins`), in a `/data` file the rules read, in `scripts/main.gd`'s simulation or in `tests/test_year.gd` itself. Report the counts and whether `test_year` ran. If your change broke a test, fix it within the plan; if it still fails, or the plan has to change, stop and ask me. Never commit with failing tests.
2. Update the feature's section in the Claude notes: its rules, files, keys and tests (skill `update-vault-notes`, which also works when the Obsidian app is closed; it ends with `check_notes.py`, which must pass). A stage part leaves this to the merge. Change `CLAUDE.md` only when a rule or convention changes.
3. Explain what changed in plain language: what the player will notice, and why it was built this way. Keep it short.
4. "What to test in the game": a numbered list of things to click or watch in the Godot editor, each with what I should see. Remind me to check the Błędy tab for warnings.
5. Commit and push:
   - `git status`, then `git add` the exact files of this step by name (include new `.uid` files). Never `git add -A` / `git add .`; never stage secrets or local settings (`.claude/settings.local.json`, `.env`) or unrelated changes.
   - `git commit -m "<short summary in English>"` with the attribution lines from the session's system reminder.
   - `git push origin main` (a part of a stage only commits on the round's branch; the merge pushes main). No force-push, no history rewriting, no other branches unless I ask.
   - Report the commit hash and that the push succeeded (or the error, without retrying destructively).

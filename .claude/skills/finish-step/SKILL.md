---
name: finish-step
description: Wrap up a finished step of work - run all tests, update CLAUDE.md, explain the change in plain language, list what to test in the game and give the git commands, without committing. Use when I say a step is done, "wrap up", or "finish".
---

# Finish a step

I am a beginner and I commit myself. Never run `git commit` or `git push`.

## Steps
1. Run every test in `/tests` headless (except the window tests, which I run). Report PASS/FAIL per file in a short table. If something fails, fix it first.
2. Update `CLAUDE.md`: "What exists so far", "Controls" (new keys) and "Current tests".
3. Explain what changed in plain language: what the player will notice, and why it was built this way. Keep it short.
4. "What to test in the game": a numbered list of things to click or watch in the Godot editor, each with what I should see. Remind me to check the Błędy tab for warnings.
5. Git commands, ready to paste in PowerShell:
   ```
   git status
   git add <the exact files and folders changed>
   git commit -m "<short summary in English>"
   git push
   ```
   List the real file paths, not `git add .`, and include new `.uid` files.

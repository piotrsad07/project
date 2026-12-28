---
name: bug-check
description: Look for bugs in what changed since the last bug check and list them before fixing anything. Use when I ask for a bug check, a sweep, or "check the game".
---

# Bug check

Check only what changed since the last check, not the whole game, unless I ask for that.

## Steps
1. Find the last checked commit in the bug-check project memory note. If there is none, ask me where to start.
2. `git log --stat <commit>..origin/main` and pick the changed rules and screens.
3. Run only the tests for what changed: `BASE=<that commit> SUITE=changed` (skill `run-all-tests`).
4. Read the changes looking for: rules with no signal to the screen, state lost on save and load, jobs or routes not released when something is removed, wrong or misleading texts, and two new features that clash. Also: code that waits (`await`, a timer, a signal) and then uses something that may have been deleted meanwhile; a shared data file (`.tres`) changed during play, which changes every building or unit that uses it; nodes taken off the screen but never freed.
5. Confirm each suspect with a small test or script. Say which ones are unconfirmed.
6. List the bugs, worst first, each with what I would see and a simple fix. Change no game code yet; ask which to fix.
7. Save the commit you checked up to in the project memory note.
8. Fixes after my yes: a failing test first, then the fix (skill `fix-game-bug`), then `finish-step`.

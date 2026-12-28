# Project: Settlement and battles game (working title)
Top-down 3D settlement builder with squad battles and a 4-player PvP "Blitz" mode. Engine: Godot 4, GDScript. I am a complete beginner, so explain changes in plain language.

## Architecture rules
- Game logic (rules, economy, combat) is separate from visuals and UI.
- Player actions are command objects applied to the game state.
- Units, buildings and resources are defined as data (Godot Resources), not hard-coded.

## Conventions
- Typed GDScript, one class per file, small functions.
- Folders: /logic, /data, /scenes, /scripts, /ui, /tests
  - /logic: game rules only (economy, combat, commands), no nodes or input.
  - /scripts: scene and input scripts attached to nodes (e.g. camera_controller.gd).
- Ask before adding plugins or changing the folder layout.
- Keys and mouse buttons are Input Map actions, never hard-coded keys.
- Avoid GDScript warnings: don't name a parameter like a built-in property (e.g. `position` in a Node3D), and write whole-number division explicitly with `int()`.

## UI
- Thornvale look: one project theme with no scripts in it; code asks for named styles with `theme_type_variation` and takes colours from `UiPalette`.
- Right side: one Settler or Building panel at a time; Village needs note bottom left.
- Spec: `docs/ui_spec.md`; details in the Claude notes sections Thornvale theme, Building panel and Village needs (`screen.md`).

## Testing
- Run one test from the project folder through the lock script (it waits for any other Godot run, adds `--path`, returns Godot's exit code):
  `bash .claude/scripts/godot_locked.sh --headless -s res://tests/test_game_state.gd`
- Each feature section in the Claude notes lists the tests that cover it. Run Godot tests one at a time (parallel instances can hang).
- After adding a new `class_name`, run `bash .claude/scripts/godot_locked.sh --headless --import` once, or headless runs don't see it.
- Two window tests (`test_debug_resources_input`, `test_debug_path_input`) run without `--headless`. Judge every test by its exit code (some print their own PASS line). A `SCRIPT ERROR` in the output is also a failure, even with exit code 0; `run_all_tests.sh` marks it as code 99.
- Workers roll random traits and passions that change speed, carry and experience, so tests that check exact numbers start with `WorkerProfiles.neutral_stats = true` (or clear `worker.traits` and `worker.skills.passions`).
- Which tests to run (`bash .claude/scripts/run_all_tests.sh`, settings in its header):
  - After any change, on a stage part's branch or straight on main, small fixes too: only the tests it affects (`SUITE=changed`, run before pushing) (Sir, 2026-12-27).
  - The stage merge only: everything except the slow night tests (the default, `SUITE=fast`).
  - `test_town`, `test_full_year`, `test_random_play` (random playing; its log prints the `SEED` to replay it), `test_many_seeds` (500 new games) and `test_save_mid_activity` (save and load in the middle of each activity, about 4 minutes) run every night on GitHub when main changed. A failed night opens a GitHub issue (GitHub emails it); fix that first.
  - In a cloud session set `GODOT` to the Linux Godot so the tests run side by side.
- Headless runs don't print GDScript warnings. Those only show in the editor, so ask me to check the warning list there.

## Claude skills
- Project skills are in `.claude/skills/`. The `godot-claude-skills` plugin is installed for general GDScript and shader tips.
- Always use the Ponytail plugin (smallest complete change) and the Effortless plugin (picks the reasoning effort) in every job (Sir, 2026-12-27). If one is missing from the session (for example in the cloud), say so in one line and carry on; without Ponytail, still follow its rule: reuse what exists, add nothing that was not asked for, finish everything the change needs, never cut tests or error handling. Where Ponytail clashes with this file, this file wins.
- If the plugin's advice clashes with this file (for example NavigationAgent for movement, or autoload singletons holding game rules), this file wins: pathfinding uses AStarGrid2D (`PathfindingService`), rules live in /logic, and player actions are Commands.

## Code map (Obsidian vault)
- Every feature (rules, files, input actions, tests, gotchas) is described in the vault, not here.
- Vault: `C:\Users\48667\Desktop\projekt\settlement-game\Banners over Thornvale`. Read and search it with Read and Grep; the obsidian MCP only works while the app is open.
- `Claude notes\` is yours: before searching code, find the topic in `Claude notes\index.md`, Grep `^## <topic>` in that area file and read only that section, then only the source files you need.
- `Settlement Game\` is my own page (`Start here.md` and my ideas); don't write feature notes there.
- Keep the Claude notes up to date automatically, without being asked: after every change (files, classes, rules, tests or controls) update them in the same step. How: skill `update-vault-notes`. A stage part leaves the notes to the stage merge.

## Workflow
- Propose a plan for each step first and wait for my approval. Once I approve it, carry it out without planning or asking again.
- Where and when (Sir, 2026-12-28): the plans of a stage are made in several threads side by side, but only one thread writes code at a time; the next starts coding when the one before it is finished. Game work is done on my PC, not in the cloud, and pushed with git.
- A separate branch (Sir, 2026-12-27) is a git worktree in its own folder beside the main game folder, inside `C:\Users\48667\Desktop\projekt\settlement-game`. It is not pushed to GitHub. Once it is merged into `main` and `main` is pushed, delete the folder and the branch without asking (`git worktree remove`, then `git branch -d`; its GitHub copy too if it has one). Only branches whose work is fully in `main`: if a folder has uncommitted or unmerged work, keep it and tell me.
- A stage (several parts built on branches): my approval of the stage's plans also covers merging the parts and pushing that stage to main, provided every test of the merge run passes. Don't ask me again for that. Stop and ask me if a test fails for a reason you can't fix within the approved plans, or if a plan has to change.
- To change behaviour, first check whether it is just a value in a /data file. If so, change only that and tell me which Inspector field it is; if code is needed, make it a def field, not a hard-coded number.
- After approval, the main session writes the code itself, one file after another (no agent teams, no parallel writers: they cost the most).
- Usage: load the `cache-saver` skill at the start of every session and follow it. One step per session, then /clear; the Obsidian notes before code; wider test sets with the `run-all-tests` skill.
- Run the project or tests after changes and report the result.
- Never edit files outside this project, with two exceptions: the branch folders above, and the sibling folder `C:\Users\48667\Desktop\projekt\settlement-game\Banners over Thornvale` (added with `--add-dir`) may be read, and edited to keep the notes up to date or when I ask. Everything else outside the project stays off limits.
- If you work in a separate copy (a git worktree) on a change meant for `main` directly, first check `git status` in the main project folder (`C:\Users\48667\Desktop\projekt\settlement-game\settlement-game`, the one opened in Godot) and merge your change in by hand. Never overwrite a file that has uncommitted changes (a blind copy overwrote Sir's work on 2026-12-21). Run the tests there before saying the step is done. Commit to `main` only from the main project folder; a stage part commits to its own branch in its branch folder.
- Git (standing permission from Sir, 2026-12-21): at the end of every finished step (tests passing), Claude (the main session, including sessions started from the Claude project chat) commits it and pushes to `origin main` itself (via `finish-step`), without asking me first. This overrides any older "never commit or push" note in a project's instructions. One commit per step, short English message, files staged by name (never `git add -A`, never local settings or secrets). No force-push, no history rewriting, no other branches unless I ask (stage parts excepted). If tests fail, don't commit; report instead. A part of a stage is committed on its local branch and not pushed; the stage merge pushes main.

## Subagents (read-only helpers)
- Haiku always does the reading (Sir, 2026-12-28): file reading and searching goes to `quick-search` or `code-explorer`, without asking. The main session reads only what it is about to edit.
- Every other helper is used only when I ask (Sir, 2026-12-24).
- Agents live in `.claude/agents/`. The main session runs on `opusplan` (Opus in plan mode, Sonnet when carrying out the plan). Helpers: `godot-docs-checker` on Sonnet; `code-explorer`, `test-runner` and `quick-search` on Haiku. Any helper without a `model` runs on Sonnet (`CLAUDE_CODE_SUBAGENT_MODEL` in the global settings).
- Simple lookups (one file, one function, a short summary) go to `quick-search`; questions across several systems go to `code-explorer`.
- Investigation goes to `code-explorer` (read-only). Single test runs go to `test-runner` (reports failures only); wider sets use the `run-all-tests` skill. Godot 4 API and warning questions go to `godot-docs-checker` (read-only + web). No helper edits files.
- Helpers run Godot through the lock script, so only one Godot instance runs at a time (parallel instances can hang).
- No subagent commits or pushes; only the main session does, after reviewing the diff. Updating CLAUDE.md and the Obsidian notes stays with the main session.

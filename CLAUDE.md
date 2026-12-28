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
  - After any change: only the tests it affects (`SUITE=changed`, run before pushing).
  - Only at a round's merge: the full set, everything except the slow night tests (the default, `SUITE=fast`).
  - `test_town`, `test_full_year`, `test_random_play` (random playing; its log prints the `SEED` to replay it), `test_many_seeds` (500 new games) and `test_save_mid_activity` (save and load in the middle of each activity, about 4 minutes) run every night on GitHub when main changed. A failed night opens a GitHub issue (GitHub emails it); fix that first.
- Headless runs don't print GDScript warnings. Those only show in the editor, so ask me to check the warning list there.

## Skills and plugins
- At the start of a job, and again when the work changes, load the skills that fit it and no others, without waiting to be asked. Project skills are in `.claude/skills/`; the `godot-claude-skills` plugin has general GDScript and shader tips.
- Always use the Ponytail plugin (smallest complete change) and the Effortless plugin (picks the reasoning effort). If one is missing, say so in one line and carry on; without Ponytail, still follow its rule: reuse what exists, add nothing that was not asked for, finish everything the change needs, never cut tests or error handling.
- `cache-saver` fits every job: load it at the start of every session.
- Where a plugin's advice clashes with this file (for example NavigationAgent for movement, or autoload singletons holding game rules), this file wins: pathfinding uses AStarGrid2D (`PathfindingService`), rules live in /logic, and player actions are Commands.

## Code map (Obsidian vault)
- Every feature (rules, files, input actions, tests, gotchas) is described in the vault, not here.
- Vault: `C:\Users\48667\Desktop\projekt\settlement-game\Banners over Thornvale`. Read and search it with Read and Grep; the obsidian MCP only works while the app is open.
- `Claude notes\` is yours: before searching code, find the topic in `Claude notes\index.md`, Grep `^## <topic>` in that area file and read only that section, then only the source files you need.
- `Settlement Game\` is my own page (`Start here.md` and my ideas); don't write feature notes there.
- Keep the Claude notes up to date automatically, without being asked: after every change (files, classes, rules, tests or controls) update them in the same step. How: skill `update-vault-notes`. A stage part leaves the notes to the stage merge.

## Workflow
Only one thread in the project writes code at a time; a job that needs to write waits its turn.

### A stage (run two stages together as one round where possible)
1. **Plan:** each part gets its own thread. The threads plan side by side and change no code.
2. **Approve:** I get all the plans in one post. Nothing is built before I say yes. That yes covers everything up to the push to `main`.
3. **Build:** the same threads build their own parts, one at a time; the next starts when the one before is finished. The whole round shares one branch, in its own folder (skill `build-stage-part`).
4. **Merge:** when all parts are built, run the full test set once. If every test passes, merge into `main`, push, and delete the branch and its folder (skill `merge-stage`).

### Any other job
- One fresh thread makes a plan, waits for my yes, then builds it on `main`, tests, commits and pushes (skill `finish-step`).
- If it is too big for one thread, plan it like a stage.

### In every job
- If a test fails or the plan has to change, stop and ask me. While building, first fix failures your own change caused, if the fix stays within the plan.
- All work is done on my PC. Each thread does its own coding and testing.
- Reading: use Haiku for reading and searching files.
- To change behaviour, first check whether it is just a value in a /data file. If so, change only that and tell me which Inspector field it is; if code is needed, make it a def field, not a hard-coded number.
- While building, run only the affected tests and report the result.

## Git and branches
- Claude commits finished work itself, without asking: one commit per finished step, short English message, only when its tests pass. Only `main` is pushed.
- Check `git status` first and stage files by name (never `git add -A`; never local settings or secrets). Never overwrite uncommitted work. No force-push, no history rewriting.
- Only a stage round gets a branch: a git worktree in its own folder beside the main game folder, inside `C:\Users\48667\Desktop\projekt\settlement-game`. The branch stays on my PC.
- `main` is committed and merged only in the main game folder (`C:\Users\48667\Desktop\projekt\settlement-game\settlement-game`, the one opened in Godot). Bring a change in with git, never by copying files over.
- Once a branch is merged into `main` and `main` is pushed, delete the branch and its folder without asking (`git worktree remove`, then `git branch -d`; its GitHub copy too if it has one). Only branches whose work is fully in `main`: if a folder has uncommitted or unmerged work, keep it and tell me.
- Never edit files outside this project, except: a round's folder; the notes vault `C:\Users\48667\Desktop\projekt\settlement-game\Banners over Thornvale` (to keep the notes up to date, or when I ask); and the overview page `project-overview\index.html` beside the game folder at a stage merge.

# Handoff: Banners Over Thornvale, from Claude Code to OpenCode

Written 2026-12-27, game code at commit e4c7612, version 0.5. Check `git log` for anything newer.

Read `CLAUDE.md` first. It still holds the rules. This file adds what lived only in the old Claude project.

## Sir's part: the move, step by step

1. Install OpenCode from https://opencode.ai/docs/ (on Windows: the desktop installer).
2. Connect a model with `/connect`.
   - OpenCode offers a "Claude Agent" option that signs in through Claude Code (2.1.248 or newer, `claude auth login`).
   - Anthropic limits how other tools may use a Claude subscription. Check their current terms before relying on it, or use an API key or another provider.
3. Open the game folder: `C:\Users\48667\Desktop\projekt\settlement-game\settlement-game`.
4. Pick the **Plan** agent (Shift+Tab, Tab in older versions, or `/agents`). Send:
   > Run git status, then git pull --ff-only, then read docs/handoff/HANDOFF.md and tell me where we are.
   If the Plan agent may not pull, switch to Build for that one message.
5. **Do not run `/init`.** It creates `AGENTS.md`, and OpenCode then ignores `CLAUDE.md`.

Handy: `/new` starts a fresh conversation (was `/clear`), `/undo` takes back the last message and its changes, `/models` changes the model.

## What carries over

| Thing | Under OpenCode |
| --- | --- |
| `CLAUDE.md` | Read automatically while there is no `AGENTS.md`. |
| `.claude/skills/` | Found automatically. Call one by name, e.g. `@finish-step`. The three skills from Sir's Claude account (fix-game-bug, balance-check, playtest-notes) are now copied here. |
| `.claude/scripts/` | Plain bash scripts, work as before. On Windows they need Git Bash. |
| GitHub tests | Unchanged. |
| `.claude/agents/` | Not loaded by OpenCode. Replaced by free read-only helpers in `.opencode/agents/` (see Subagents in `CLAUDE.md`). |
| `.claude/settings.json` | Claude only: the vault folder and the plugins `godot-claude-skills` and `ponytail`. |
| Claude tools on the PC | The RTK hook and the effortless and Reflect mods stop working. If there is no global OpenCode `AGENTS.md`, OpenCode reads `~/.claude/CLAUDE.md`, which mentions RTK. |
| Project chat, threads, cloud computers, shared project files | Gone. OpenCode works on the PC. |
| Weekly roadmap review | Already paused (last ran 20 December). Nothing to switch off. |

## Important difference: permissions

OpenCode by default edits files and runs commands **without asking**, also outside the project folder. "Plan first" is then only a written rule. Use the Plan agent for planning, or add permission rules (https://opencode.ai/docs/permissions/), for example ask for `external_directory` and allow only the vault.

## How Sir wants work done

- Start messages with "Sir,". English unless Sir writes in another language. Sir is a complete beginner: plain language. The Godot editor is in Polish (Errors tab = Błędy).
- If a request is unclear, ask, and ask for screenshots when they help.
- Plan first and wait for a yes. Then commit and push finished work without asking again: `git status` first, stage files by name, never overwrite uncommitted work, never drop a git stash without asking.
- The free helpers in `.opencode/agents/` may be used without asking (Sir, 2026-12-27); no paid helpers unless Sir asks. Edit files one after another.
- A feature branch runs only the tests for what it touched. The full set runs once, at the stage merge. A yes to a stage's plans also covers its merge and push if every test passes.
- A new job gets a new conversation. Split long jobs. A bug check covers only what changed since the last one. Merge two stages at once where possible.
- The `cache-saver` skill's cost numbers were measured on Claude Code. Its reading habits still apply.

## Where the project stands

- Second roadmap (`roadmap-2.md`): stages 1 to 7 merged, plus 44 bug fixes. **Sir has not playtested the recent stages** as far as we know.
- New stages are **paused** since 24 December; small clean-ups only. Don't start a stage until Sir asks. Stages 8 to 14 are open; stage 11 (catching bugs) was suggested before 8.
- First roadmap (`roadmap-1.md`): battles, look and sound, wider world and multiplayer are still ahead. It says less is done than really is; `roadmap-2.md` is newer. "Stage N" can mean either roadmap, so ask.
- `test_speed` measures time and fails by chance on slower machines. It failed the last two GitHub runs on main (0b06df4 and e4c7612), which changed only skills and notes.
- A failed nightly test opens a GitHub issue that says "Ask Claude"; ask OpenCode instead.

## Still to do on the PC

- `git pull --ff-only` in the game folder.
- Check the vault notes against main. A note "Friends build" (command, `build_friends.sh`, `license.gd`, `check_packed_scrolls.gd`; checks scroll sizes only, not real Windows) and its Code map line may be missing. `Features/Settler panel.md` may still call job priorities a later step.

## Friends build and balance

- New zip: `bash .claude/scripts/build_friends.sh [commit] [out.zip]`. It is made for Linux, so on Windows ask OpenCode to check it first. It fails if a scroll does not open in the packed game.
- Friends still test an old zip (d59cfd8); its Market - and + buttons most likely do nothing (fixed since). Make a new zip only when Sir asks.
- Change no balance numbers until Sir has compared the friends' feedback with `balance-suggestions.md`.
- When releasing: raise `config/version` in `project.godot` together with the news in `data/guide.tres`, and add a save from that version to `tests/saves/` (never edit the old ones).

## Known faults and open questions

Not rechecked, so check before fixing.

- A staffed mill without a baker turns wheat into flour nobody can eat, and villages starve.
- Bucket carriers don't stop to eat during a long fire.
- Two settlers with the same name share wishes.
- With 100 settlers the worst step is 60 to 170 ms and the settler list takes about 100 ms to open.
- In a long Market list, the total and Trade button scroll out of sight. Arrival news is hard to read on the ground.
- A settler was seen stuck walking to their workplace for days (scripted test villages, around day 55 to 60).
- Kitchen gardens were never checked on screen.

## Easy-to-miss rules before building a feature

Names checked on e4c7612 where marked *.

Goods and buildings
- A new good goes into the `storage` list of storehouse AND large_storehouse, or it is never hauled. New food: set `ResourceDef.eat_order`. `silver_value` 0 = can't be traded.
- A new field on a base workplace (farmhouse, sawmill, quarry, woodcutter) must be copied to its bigger tier (large_farmhouse, large_sawmill, large_quarry, lumber_camp).
- Read places from `PlacedBuilding.worker_places()`*, not `type.worker_slots`. "Can be built now" = `can_be_worked_on()`*.
- Beds: subtract `PlacedBuilding.guests`*. A burned building sets homes to null before `building_burned`.
- Village rank: `state.ranks.has_reached(&"village")`*, or the rank's `unlocks_buildings`.
- Selling and reserves go through `Market.sellable` / `spare_above_keep`*. Trees (`CropDef.is_tree`) never tire the soil.
- Every new game start must afford a storehouse and a woodcutter.

Settlers
- Away is not dead: `family.is_away(id)`*. Old-age death at 70, elder at 40; elders can't do heavy_work jobs.
- Change names only through `FamilySystem.change_name`*. Happiness events: `HappinessSystem.add_moment`*.
- Settlers without own work help by priorities (`Worker.has_own_work()`*). Evening events: `DailyRoutine.call_gathering`*.

Saving and commands
- `SAVE_VERSION` is 4*: new saved data is an optional key, plus its shape in `SaveValidator.SHAPE`*. Changing `GENERATOR_VERSION` (6*) makes old saves unreadable.
- A new Command needs a line in `CommandCodec.ARGS`*, or `test_action_replay` fails.

Screen
- Village news: `game_state.messages.add(kind, ...)`, kinds in `data/message_log.tres`; chronicle kinds in `ChronicleDef.kind_filters`*; auto-pause kinds in `GameClockDef.pause_events`*.
- Marks drawn in the world call `PhotoMode.mark_overlay`*. Keys allowed in photo mode: `PhotoMode.ALLOWED`*. New HUD goes under a CanvasLayer.
- New keys go in `_unhandled_input`. Every letter A to Z is taken; F2 quick save, F4 quick load, F5 to F12 belong to the Godot editor.
- Map colour views share `scripts/map_overlay_view.gd`, one at a time. On hills use `MapView.ground_height`* / `ground_transform`.
- From a panel to a person or building: `Main.jump_to_worker`*, `Main.open_building`*.

Tests
- 2-year runs aren't fully repeatable, so compare averages over many villages.
- Replay a bug: `tests/replay.gd -- <file> [frames]`, same game version. Crowded village: `tests/crowded_village.gd`. Village to play in: `tests/make_village.gd`.
- List script warnings without the editor: set `gdscript/warnings/*=2` in a scratch copy and load every script.

## Decisions that still matter

- Vision: top-down settlement builder, then squad battles with Simulate Battle, then 4-player Blitz. Premade assets first. Sir's dream game, not a learning project.
- Art: stylized hand-painted (Warcraft-like), mixed free packs.
- Keep the job system skeleton and tile size. Road and path visuals wait for textures.
- AStarGrid2D with tile weights, never NavigationAgent.
- Battles later: Sir wants box select as the blueprint for troop groups that can be moved to a chosen spot.
- Passions: Interested = one flame, Burning = two. "Fill all workplaces" leaves two settlers free unless a builder's workshop is staffed.
- Scrolls move as a whole with the mouse wheel and pause the game. No resource numbers in the main HUD.
- Turned down: Lord's demands (timed deliveries for a reward).

## Other files here

- `roadmap-1.md`, `roadmap-2.md`: copies of the roadmaps from 27 December. **Edit these from now on.**
- `design-and-archive.md`: design details and old plans. Its prompts and progress tables are out of date.
- `balance-suggestions.md`: untried and tried balance changes.
- Idea reports, only on claude.ai (Sir's account): [21 Dec](https://claude.ai/artifact/899Q95ZDuAbnfLrpZb8BMu), [Widelands](https://claude.ai/artifact/YCjsethZ4H2wyEnrVjgAoj), [Selo Empire](https://claude.ai/artifact/7StHtS8WLhqDvuxZ72DiWB). None of the last two is picked. Copy ideas only from Widelands, never its GPL code or art. Download any you want to keep.

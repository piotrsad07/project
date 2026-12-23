---
name: add-skill-trait-passion
description: Add or tune a worker skill, passion, trait, bonus curve or milestone perk the data-driven way (no code unless a new stat is needed). Use for "new skill", "new trait", "change the passion caps", "make woodcutting faster at level 50".
---

# Add or tune a skill, passion, trait or perk

All numbers live in `/data`; read the vault notes Worker skills (also covers general skills and fading), Passions, Skill bonuses and perks, and Settler profiles (also covers trait effects) first.

## Files
| What | Script | Files | Also update |
|---|---|---|---|
| Skill | `data/skill_def.gd` | `data/skills/*.tres` | add to `data/skill_catalog.tres` |
| Bonus curve | `data/skill_bonus.gd` (`SkillBonus`) | sub-resource of the skill | X axis = level 0 to 150, Y = bonus added to the stat |
| Perk | `data/skill_perk.gd` | sub-resource of the skill | level, stat, amount, description |
| Passion | `data/passion_def.gd` | `data/passions/*.tres` | add to `data/passion_catalog.tres` |
| Trait | `data/trait_def.gd` + `data/stat_change.gd` | `data/traits/*.tres` | add to `data/trait_catalog.tres` |
| Limit per settler | `data/game_rules_def.gd` | `data/game_rules.tres` (`passion_limit`) | |

## Steps
1. Tuning only: open the `.tres` in the Godot Inspector (curves are drawn there) or edit the numbers. No code.
2. New skill: job skills name a `profession` (training `PROFESSION_WORK`); general skills use training `WALKING`, `CARRYING` or `ANY_WORK`. Give it `bonuses` (stat + curve). Stat names are the constants in `logic/stats.gd`.
3. Creating curves from a script: use `Curve.new()`, set `min_domain = 0`, `max_domain = 150`, `min_value`/`max_value`, then `add_point(Vector2(level, bonus), 0.0, 0.0, Curve.TANGENT_LINEAR, Curve.TANGENT_LINEAR)` so the line is straight, and save with `ResourceSaver.save`. A jump at level 100 is two points at 99 and 100. Run `--import` first after adding any `class_name`.
4. A brand new stat needs a constant in `Stats` and one place that reads `worker.stat(Stats.X)` (see `Worker.work_speed_multiplier`, `carry_capacity`, `refresh_move_speed`, `HungerSystem.tick`, `TreeService.chop`).
5. Do not give a shipped trait `blocked_professions` unless you accept that random starters may not be able to take that job (tests use a test-made trait for it).
6. Tests: extend `tests/test_skill_stats.gd` (or `test_skills.gd`, `test_definitions.gd`). Tests that count on exact speed or carry numbers must set `WorkerProfiles.neutral_stats = true` first, or random traits and passions make them flaky.
7. Update the vault notes (skill `update-vault-notes`).

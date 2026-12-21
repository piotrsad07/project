---
name: add-game-definition
description: Add or change a game definition (building, resource, unit, terrain or road) the data-driven way, as a .tres file in /data. Use when asked for a new building, resource, unit, terrain or road type, or a new field on one of the Def classes.
---

# Add a game definition

Definitions are Godot Resources in `/data`. The game reads them; rules in `/logic` never hard-code a building, resource or unit.

## Where things live
| Kind | Script | Files | Also update |
|---|---|---|---|
| Resource | `data/resource_def.gd` | `data/resources/*.tres` | add it to `data/resource_catalog.tres` |
| Building | `data/building_def.gd` | `data/buildings/*.tres` | it appears in the build panel |
| Unit | `data/unit_def.gd` | `data/units/*.tres` | `BuildingDef.spawns_unit` if a building spawns it |
| Terrain | `data/terrain_def.gd` | `data/terrain/*.tres` | `data/terrain_catalog.tres`; a new tile kind also needs `MapData.Tile` |
| Road | `data/road_def.gd` | `data/roads/*.tres` | it appears in the build panel |
| Skill, passion, trait, perk | see the `add-skill-trait-passion` skill | `data/skills`, `data/passions`, `data/traits` | their catalogs |

## Steps
1. Read the Def script and one existing `.tres` of that kind first, and copy its layout (`[gd_resource ... script_class=...]`, `ext_resource` to the script, `id = &"snake_case"`).
2. A new instance (e.g. a stone road) needs only a new `.tres` file and a catalog entry. Do not write code for it.
3. A new field on a Def class: typed `@export`, a `##` doc comment in plain English saying units and meaning (for example "tiles per second"), a sensible default so old `.tres` files still load, and `@export_range` where a range makes sense.
4. Speeds: keep the rule that pathfinding weight = `1.0 / speed_multiplier`, so travel time and route choice agree.
5. Costs, storage and production are `Dictionary[ResourceDef, int]`.
6. Add or extend a check in `tests/test_definitions.gd` (the file loads, the id is unique, values are in range). Use the `write-logic-tests` skill.
7. Update the `/data` part of "What exists so far" in `CLAUDE.md`.
8. Update the vault note of the feature (skill `update-vault-notes`). Tell me which files to look at in the Godot Inspector.

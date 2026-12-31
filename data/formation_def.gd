class_name FormationDef
extends Resource
## How posted settlers stand (in data/combat.tres).

## Short unique name used in saves.
@export var id: StringName = &""
@export var display_name: String = ""
## Tiles from one settler to the next.
@export_range(1, 4) var spacing: int = 1
## Extra chance to block, for those with a shield standing at their post.
@export_range(0.0, 1.0) var block_bonus: float = 0.0
## Taken off the chance that an arrow hits someone standing at their post.
@export_range(0.0, 1.0) var arrow_cover: float = 0.0

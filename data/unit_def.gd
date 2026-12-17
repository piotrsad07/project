class_name UnitDef
extends Resource
## Describes one kind of unit (worker, soldier...). Data only for now: no rule uses it yet.

## Short unique name used in code and saves, e.g. "worker".
@export var id: StringName = &""
## Name shown to the player.
@export var display_name: String = ""
## How many tiles the unit occupies.
@export var footprint: Vector2i = Vector2i(1, 1)
## Colour of the placeholder shape.
@export var color: Color = Color(0.9, 0.8, 0.2)

@export_group("Cost")
## What it costs to train, e.g. food -> 20.
@export var cost: Dictionary[ResourceDef, int] = {}
## Seconds to train.
@export var train_time_seconds: float = 0.0

@export_group("Movement")
## Tiles per second.
@export var move_speed: float = 2.0
## Radius of the unit's soft body, in tiles. Two units closer than twice this are gently
## pushed apart on screen (only the model moves; tiles and routes stay the same).
@export_range(0.0, 0.5) var body_radius: float = 0.3

@export_group("Work")
## How much of one resource this unit can carry at a time.
@export var carry_capacity: int = 10
## The profession of a unit with no workplace (hauler/builder: carries goods and builds).
@export var default_profession: ProfessionDef
## Names given to new units of this kind, at random (empty = "Worker 1", "Worker 2"...).
@export var name_list: NameListDef

@export_group("Turning")
## How quickly the model turns toward where it walks, in 1/seconds. 8 closes most of a
## quarter turn in about a third of a second. Higher = snappier.
@export var turn_speed: float = 8.0
## How far before a corner (in tiles) the unit starts curving round it. 0 = no rounding.
@export_range(0.0, 1.0) var corner_radius: float = 0.35

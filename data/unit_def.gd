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

@export_group("Work")
## How much of one resource this unit can carry at a time.
@export var carry_capacity: int = 10

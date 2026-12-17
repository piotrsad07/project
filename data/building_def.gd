class_name BuildingDef
extends Resource
## Describes one kind of building. Make a new .tres file to add a building.
## Costs, produced and stored amounts are lists of "resource -> amount".

## Short unique name used in code and saves, e.g. "house".
@export var id: StringName = &""
## Name shown to the player.
@export var display_name: String = ""
## How many tiles the building covers (x = across, y = down the map).
@export var footprint: Vector2i = Vector2i(1, 1)
## Height of the placeholder box in metres.
@export var height: float = 1.5
## Colour of the placeholder box.
@export var color: Color = Color(0.8, 0.7, 0.5)

@export_group("Cost")
## What it costs to build, e.g. wood -> 30.
@export var cost: Dictionary[ResourceDef, int] = {}
## Seconds to construct. Not used by the rules yet (buildings appear instantly).
@export var build_time_seconds: float = 0.0

@export_group("Production")
## Resource this building makes (leave empty if it makes nothing). Not used by the rules yet.
@export var produces: ResourceDef
## How much it makes each cycle.
@export var produce_amount: int = 0
## Seconds per cycle.
@export var produce_interval_seconds: float = 0.0

@export_group("Storage")
## How much of each resource this building can store. Not used by the rules yet.
@export var storage: Dictionary[ResourceDef, int] = {}

@export_group("Housing")
## The unit that moves in when this building is placed (leave empty for none).
@export var spawns_unit: UnitDef
## How many of that unit this building supplies.
@export var spawn_limit: int = 1

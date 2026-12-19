class_name GameRulesDef
extends Resource
## Rules that can differ between games, such as by difficulty. Make a new .tres file to add a
## set; the game uses the one given to GameState.rules (see Main).

## Share of a building's cost paid back when it is demolished (0.5 = half, rounded down).
@export_range(0.0, 1.0) var refund_ratio: float = 0.5

## What is left on the ground when a warehouse is demolished: a small pile holding its goods.
## Workers carry the goods back to warehouses.
@export var pile_type: BuildingDef

## How a finished building is named: type name, then its number (Woodcutter 1, Woodcutter 2).
@export var building_name_format: String = "%s %d"

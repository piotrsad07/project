class_name BushDef
extends Resource
## A kind of bush foragers pick from. A TerrainDef points to it twice: `bush` on the full
## tile (pickers walk there) and `regrows_of` on the empty tile (it turns full again).
## Picking turns `full_tile` into `empty_tile`; after `regrow_game_hours` of game time the
## empty bush is full again.

## Name shown to the player.
@export var display_name: String = "Berry bush"
## Only for mushrooms (GameRulesDef.mushrooms): the seasons they come up under trees on a rainy
## day and the day after.
@export var seasons_after_rain: Array[StringName] = []
## What picking gives (berries).
@export var yields: ResourceDef
## How much one full bush gives.
@export_range(1, 100) var berries_per_harvest: int = 4
## Seconds a forager needs to pick one bush.
@export_range(0.1, 600.0) var pick_time_seconds: float = 3.0
## Game hours (see GameClockDef) an empty bush needs to become full again.
@export_range(0.0, 240.0) var regrow_game_hours: float = 12.0
## The tile of a bush with berries (solid).
@export var full_tile: MapData.Tile = MapData.Tile.BERRY_BUSH
## The tile of a picked bush (solid).
@export var empty_tile: MapData.Tile = MapData.Tile.BERRY_BUSH_EMPTY

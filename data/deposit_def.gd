class_name DepositDef
extends Resource
## A spot in the ground that holds a material (surface stone now; clay, sand, ores, coal later).
## A TerrainDef points to it (see TerrainDef.deposit). Mining takes up to `amount` from the
## tile in one haul and the tile becomes `depleted_tile`, so deposits run out.

## Name shown to the player.
@export var display_name: String = "Stone"
## What mining gives.
@export var yields: ResourceDef
## Word for the work, shown on the worker ("Mining", "Digging").
@export var work_label: String = "Mining"
## How much one deposit tile holds (a worker carries home at most its carry capacity).
@export_range(1, 100) var amount: int = 8
## Seconds a worker needs to mine one tile.
@export_range(0.1, 600.0) var mine_time_seconds: float = 8.0
## The tile left behind when the deposit is used up (walkable ground).
@export var depleted_tile: MapData.Tile = MapData.Tile.GRASS
## True = deeper deposit that stays hidden (not on the map, no shaft allowed) until a
## prospecting research reveals it. Surface stone is false. Research itself comes later.
@export var hidden_until_researched: bool = false

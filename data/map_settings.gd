class_name MapSettings
extends Resource
## All the numbers that decide what a generated map looks like.
## The same settings (including the seed) always produce the same map.

## Change this number to get a different map. Same number = same map.
@export var map_seed: int = 12345
## Map size in tiles, left to right.
@export_range(4, 512) var width: int = 64
## Map size in tiles, top to bottom.
@export_range(4, 512) var height: int = 64
## Size of one tile in metres.
@export var tile_size: float = 1.5
## Which cell of the world map this map is (0, 0 = the starting cell). The generator samples its
## noise at the cell's place in the world, so neighbouring cells continue each other.
@export var world_cell: Vector2i = Vector2i.ZERO

@export_group("Trees")
## How big the forest clumps are. Smaller = larger, smoother forests.
@export var forest_frequency: float = 0.08
## Noise must be above this for a forest. Higher = fewer forests (range about -1 to 1).
@export_range(-1.0, 1.0) var forest_threshold: float = 0.2
## Chance (0 to 1) that a forest tile actually gets a tree, so forests aren't solid.
@export_range(0.0, 1.0) var tree_density: float = 0.6

@export_group("Stone")
## How big the stone patches are. Smaller = larger patches.
@export var stone_frequency: float = 0.12
## Noise must be above this for stone. Higher = fewer, smaller patches.
@export_range(-1.0, 1.0) var stone_threshold: float = 0.45

@export_group("Clay and sand")
## How big the clay patches are. Smaller = larger patches.
@export var clay_frequency: float = 0.1
## Noise must be above this for clay (on grass). Higher = fewer, smaller patches.
@export_range(-1.0, 1.0) var clay_threshold: float = 0.55
## How big the sand patches are. Smaller = larger patches.
@export var sand_frequency: float = 0.1
## Noise must be above this for sand (on grass). Higher = fewer, smaller patches.
@export_range(-1.0, 1.0) var sand_threshold: float = 0.55

@export_group("Deep deposits")
## What the deep deposits are (coal). Empty = none are made.
@export var deep_deposit: DepositDef = preload("res://data/deposits/coal.tres")
## How big the deposit patches are. Smaller = larger patches.
@export var deposit_frequency: float = 0.15
## Noise must be above this for a deposit. Higher = fewer, smaller patches.
@export_range(-1.0, 1.0) var deposit_threshold: float = 0.55

@export_group("Bushes")
## Chance (0 to 1) that a grass tile near a forest starts a bush cluster.
@export_range(0.0, 1.0) var bush_density: float = 0.01
## How far from a tree (in tiles) a bush cluster may start: the forest edge.
@export_range(1, 6) var bush_edge_distance: int = 2
## A cluster covers tiles up to this many tiles from where it started.
@export_range(0, 4) var bush_cluster_radius: int = 1
## Chance (0 to 1) that each grass tile inside a cluster gets a bush.
@export_range(0.0, 1.0) var bush_fill_chance: float = 0.6

@export_group("Rivers and mountains")
## 1 = a river runs north to south east of the start, 0 = none. Crossed at fords and bridges.
@export_range(0, 1) var river_count: int = 0
## How far east of the middle of the start cell the river runs, in tiles.
@export_range(0, 200) var river_offset: int = 15
## How far (in tiles) a river swings to each side.
@export_range(0.0, 20.0) var river_meander: float = 5.0
## How far (in tiles) a river wanders off its line away from the start.
@export_range(0.0, 200.0) var river_wander: float = 70.0
## Tiles between the home river and the rivers far to its west and east.
@export_range(40, 400) var river_spacing: int = 150
## Side streams that run into the home river.
@export_range(0, 12) var tributary_count: int = 4
## A shallow crossing starts every this many tiles along a river.
@export_range(4, 256) var ford_every: int = 24
## How long each crossing is, in tiles.
@export_range(1, 16) var ford_width: int = 2
## 1 = a mountain ridge with a few passes runs west to east north of the start, 0 = none.
@export_range(0, 1) var ridge_count: int = 0
## How far north of the middle of the start cell the ridge runs, in tiles.
@export_range(0, 200) var ridge_offset: int = 22
## A pass through the ridge starts every this many tiles.
@export_range(8, 128) var ridge_gap_every: int = 24
## How wide each pass is, in tiles.
@export_range(1, 16) var ridge_gap_width: int = 4
## How big the other mountain clumps are. Smaller = larger clumps.
@export var massif_frequency: float = 0.07
## Noise must be above this for a mountain clump. Higher = fewer, smaller clumps; 1 = none.
@export_range(-1.0, 1.0) var massif_threshold: float = 1.0
## No mountain clump this close (in tiles) to the middle of the start cell.
@export_range(0, 64) var massif_keep_clear: int = 18
## Chance (0 to 1) that a grass tile holds a ruin.
@export_range(0.0, 0.1) var ruin_density: float = 0.0

@export_group("Hills")
## Height of the hills and depth of the dips, in metres (about). 0 = flat ground.
@export_range(0.0, 4.0) var hill_height: float = 0.0
## How wide hills are. Smaller = wider, gentler hills.
@export var hill_frequency: float = 0.03
## Flat ground this many tiles around the middle of the start cell.
@export_range(0, 64) var hill_flat_radius: int = 14
## Over how many tiles the flat start rises into hills.
@export_range(1, 64) var hill_ramp: int = 8
## How much slopes slow walking: speed is divided by 1 + this x the tile's rise in metres.
@export_range(0.0, 5.0) var hill_slowdown: float = 0.6

@export_group("Lakes")
## How many lakes the map tries to have (0 = none). A lake that finds no room is skipped.
@export_range(0, 20) var lake_count: int = 0
## Smallest lake radius, in tiles.
@export_range(1, 20) var lake_radius_min: int = 3
## Largest lake radius, in tiles.
@export_range(1, 20) var lake_radius_max: int = 5
## How ragged the shore is: 0 = round lakes, 0.5 = very uneven.
@export_range(0.0, 0.8) var lake_shore_roughness: float = 0.35
## No water this close (in tiles) to the middle of the map, so the starting pile and
## the first workers always have dry land.
@export_range(0, 64) var lake_keep_clear: int = 10

@export_group("Start")
## Settlers at the middle of the start cell must be able to walk to at least this many tiles.
## If they can't, trees, bushes, stone and ruins there are cleared (0 = never).
@export_range(0, 1000) var start_min_open_tiles: int = 0

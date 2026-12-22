class_name CropDef
extends Resource
## A crop farmers grow on fields (wheat), or a fruit tree (apples: `fruit_season` set). One file per crop in data/crops/, listed in
## data/crop_catalog.tres. A field tile goes UNPLOWED -> PLOWED -> GROWING -> RIPE (FieldService).
## OWNER: teammate "crops".

## Short name used in code and saves, e.g. &"wheat".
@export var id: StringName = &""
@export var display_name: String = ""
## The resource a harvest gives.
@export var yields: ResourceDef
## Seasons in which it may be planted (compared by id). Empty = any season.
@export var plant_seasons: Array[SeasonDef] = []
## Seasons in which planted or ripe crops die (back to UNPLOWED). Compared by id.
@export var dies_in: Array[SeasonDef] = []
## Game hours from planting to ripe, at growth multiplier 1.0.
@export_range(0.1, 1000.0) var grow_game_hours: float = 48.0
## Units of `yields` one ripe tile gives.
@export_range(1, 50) var yield_per_tile: int = 2
## Seconds a farmer needs to plant one tile.
@export_range(0.1, 60.0) var plant_time_seconds: float = 3.0
## Seconds a farmer needs to harvest one tile.
@export_range(0.1, 60.0) var harvest_time_seconds: float = 3.0
@export_group("Fruit tree")
## Set for a fruit tree: it is planted once and fruits when this season starts (compared by id).
## Empty = an ordinary crop. A tree ignores `grow_game_hours` and `dies_in`.
@export var fruit_season: SeasonDef
## How many of those seasons pass without fruit after planting.
@export_range(0, 20) var barren_seasons: int = 2
## How many seasons it then gives fruit before it dies.
@export_range(1, 100) var bearing_seasons: int = 10
@export_group("Look")
## Colour of young plants (the field view).
@export var growing_color: Color = Color(0.45, 0.75, 0.3)
## Colour of the ripe crop (the field view).
@export var ripe_color: Color = Color(0.9, 0.78, 0.3)


## True if it may be planted in this season (null = no seasons = yes).
func can_plant_in(season: SeasonDef) -> bool:
	if season == null or plant_seasons.is_empty():
		return true
	return _has_season(plant_seasons, season)


## True for a fruit tree.
func is_tree() -> bool:
	return fruit_season != null


## True if a planted tree has seen enough fruit seasons to give fruit.
func bears_at(age: int) -> bool:
	return age > barren_seasons


## True if a tree of this age has had its last fruit season.
func is_worn_out(age: int) -> bool:
	return age >= barren_seasons + bearing_seasons


## True if planted crops die in this season (null = no seasons = no).
func dies_in_season(season: SeasonDef) -> bool:
	if season == null:
		return false
	return _has_season(dies_in, season)


## True if the list holds a season with the same id (compared by id, not by object).
func _has_season(list: Array[SeasonDef], season: SeasonDef) -> bool:
	for entry in list:
		if entry != null and entry.id == season.id:
			return true
	return false

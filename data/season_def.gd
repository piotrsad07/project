class_name SeasonDef
extends Resource
## One season of the year (spring, summer, autumn, winter). Listed in order in
## data/season_catalog.tres, which GameClockDef.season_catalog points to.
## OWNER: teammate "seasons".

## Short name used in code and saves, e.g. &"spring".
@export var id: StringName = &""
## Name shown to the player, e.g. "Spring".
@export var display_name: String = ""
## How many game days this season lasts.
@export_range(1, 100) var length_days: int = 3
## How fast things grow in this season (1.0 = normal, 0.0 = nothing grows).
@export_range(0.0, 5.0) var growth_multiplier: float = 1.0
## True in seasons when lived-in houses must burn fuel each day (see WarmthSystem).
@export var needs_heating: bool = false
## True when lakes freeze over: the fisher fishes through the ice.
@export var freezes_water: bool = false
## How likely fires are in this season (1.0 = normal).
@export_range(0.0, 5.0) var fire_multiplier: float = 1.0
## The grass colour in this season (the map view eases towards it).
@export var ground_tint: Color = Color(0.36, 0.6, 0.27)

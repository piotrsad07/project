class_name WeatherDef
extends Resource
## One kind of weather (data/weather/*.tres). WeatherService picks one per day.

@export var id: StringName = &""
@export var display_name: String = ""
## Season ids this weather can happen in (empty = all).
@export var seasons: Array[StringName] = []
## How likely it is compared with the others.
@export_range(0, 100) var weight: int = 1
## Work speed outdoors on such a day.
@export_range(0.0, 1.0) var outdoor_work_multiplier: float = 1.0
## How likely fires are on such a day (1.0 = normal).
@export_range(0.0, 5.0) var fire_multiplier: float = 1.0
## How hard the wind blows: windmills work this many times as fast.
@export_range(0.0, 5.0) var wind: float = 1.0
## Taken off every shot's chance to hit on such a day.
@export_range(0.0, 0.5) var arrow_penalty: float = 0.0
## True = rain that waters every field in a dry summer.
@export var waters_fields: bool = false
## True = watchtowers warn about it a day ahead.
@export var is_severe: bool = false
## True = in spring it makes the river flood that day and the next.
@export var causes_flood: bool = false
## Sunlight colour and strength (view only).
@export var light_color: Color = Color.WHITE
@export var light_energy: float = 1.0
## Falling particles (view only): transparent = none.
@export var particle_color: Color = Color(0, 0, 0, 0)

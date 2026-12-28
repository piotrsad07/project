class_name WildsDef
extends Resource
## The numbers of the wilds (data/wilds.tres): hard winters, wolves, the autumn hunt and where
## the game roams. LifeDef.wilds points at it; without one none of this happens.

@export_group("Hard winter")
## Chance (percent) that a year's winter is hard, and the first year it can be.
@export_range(0, 100) var hard_winter_percent: int = 35
@export_range(1, 20) var first_hard_year: int = 2
## The season whose days bring the warnings, and the winter they warn of.
@export var sign_season: StringName = &"autumn"
@export var winter_season: StringName = &"winter"
## One warning a day, in this order.
@export var signs: Array[String] = []
@export var hard_winter_news: String = ""
## Houses burn this many times more fuel in a hard winter.
@export_range(1.0, 4.0) var hard_heat_multiplier: float = 1.5

@export_group("Wolves")
## Chance per winter day that wolves come to a pen.
@export_range(0.0, 1.0) var wolf_chance: float = 0.2
@export_range(1.0, 5.0) var hard_wolf_multiplier: float = 2.0
## Chance is multiplied by this when a dog lives in the village.
@export_range(0.0, 1.0) var dog_wolf_multiplier: float = 0.5
## A watchtower this close (tiles) to a pen drives the wolves off.
@export_range(0, 40) var guard_radius: int = 8
## Wolves never take a herd below this, so it can breed again.
@export_range(0, 10) var wolves_leave: int = 2

@export_group("Thin ice")
## Chance per winter day and staffed fisher's hut that the ice cracks and the fish in it are lost.
@export_range(0.0, 1.0) var thin_ice_chance: float = 0.15

@export_group("Autumn hunt")
@export var hunt_season: StringName = &"autumn"
## Wild animals taken at most, and how many are always left to breed.
@export_range(1, 40) var hunt_max_animals: int = 6
@export_range(0, 40) var hunt_leave: int = 3
@export_range(1, 20) var meat_per_animal: int = 3

@export_group("Roaming game")
## Seasons in which the game drifts towards water, and towards the woods.
@export var water_seasons: Array[StringName] = [&"summer"]
@export var forest_seasons: Array[StringName] = [&"autumn", &"winter"]
## Chance per game hour that an animal steps towards them, and how far it can sense them.
@export_range(0.0, 1.0) var drift_chance: float = 0.6
@export_range(1, 30) var drift_reach: int = 10
## Season id -> a line told when that season begins.
@export var roaming_news: Dictionary[StringName, String] = {}
## No young are born in these seasons.
@export var barren_seasons: Array[StringName] = [&"winter"]
## In this season newcomers wander in, up to the number a new map starts with.
@export var arrival_season: StringName = &"spring"
@export_range(0, 10) var arrivals_per_day: int = 1

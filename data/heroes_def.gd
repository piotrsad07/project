class_name HeroesDef
extends Resource
## The heroes that can come to the village (data/heroes.tres).

const PATH := "res://data/heroes.tres"

@export var heroes: Array[HeroDef] = []
## Chance per day that a hero turns up at a door, when one can. A year is 12 days.
@export_range(0.0, 1.0) var arrival_chance_per_day: float = 0.08
## Game days they wait for an answer.
@export_range(1, 30) var wait_days: int = 3
## After a hero is gone, this many days before another of the same kind.
@export_range(1, 365) var return_days: int = 12
## Advisors and leaders need the village to reach this rank.
@export var leader_rank: StringName = &"village"


## Null for an ordinary settler.
static func find(id: StringName) -> HeroDef:
	if id == &"":
		return null
	for hero: HeroDef in (load(PATH) as HeroesDef).heroes:
		if hero.id == id:
			return hero
	return null

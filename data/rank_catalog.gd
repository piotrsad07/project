class_name RankCatalog
extends Resource
## The village ranks from the lowest (where a new game starts) to the highest.
## To add one: create a RankDef file in data/ranks/, then add it to this list in its place.

@export var ranks: Array[RankDef] = []
## Used to count the meals a rank asks for.
@export var resources: ResourceCatalog
## The goal shown after the highest rank, until the game is won.
@export var final_goal_text: String = "Goal: build the Great Banner Hall"


## Where this rank stands in the list, or -1.
func index_of(rank_id: StringName) -> int:
	for i in ranks.size():
		if ranks[i].id == rank_id:
			return i
	return -1

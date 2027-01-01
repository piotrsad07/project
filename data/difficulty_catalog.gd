class_name DifficultyCatalog
extends Resource
## The difficulties New game offers (data/difficulty_catalog.tres).

@export var difficulties: Array[DifficultyDef] = []
## The one picked at first, and the one of a save that names none.
@export var usual: DifficultyDef


## The difficulty with this id, or the usual one.
func find(difficulty_id: StringName) -> DifficultyDef:
	for difficulty in difficulties:
		if difficulty.id == difficulty_id:
			return difficulty
	return usual

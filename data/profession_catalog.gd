class_name ProfessionCatalog
extends Resource
## The list of every profession in the game (hauler, woodcutter...).
## To add one: create a ProfessionDef file in data/professions/, then add it to this list.
## The Jobs tab counts workers per profession from this list, so no code changes are needed.

@export var professions: Array[ProfessionDef] = []


## Finds a profession by its id, or null if there is none.
func find(profession_id: StringName) -> ProfessionDef:
	for profession in professions:
		if profession.id == profession_id:
			return profession
	return null

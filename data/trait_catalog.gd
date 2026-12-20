class_name TraitCatalog
extends Resource
## The list of every settler trait. A UnitDef points to it (`traits`).
## To add one: create a TraitDef file in data/traits/, then add it to this list. No code changes.

@export var traits: Array[TraitDef] = []


## Finds a trait by its id, or null if there is none.
func find(trait_id: StringName) -> TraitDef:
	for item in traits:
		if item.id == trait_id:
			return item
	return null

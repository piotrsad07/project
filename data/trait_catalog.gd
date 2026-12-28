class_name TraitCatalog
extends Resource
## The list of every settler trait. A UnitDef points to it (`traits`).
## To add one: create a TraitDef file in data/traits/, then add it to this list. No code changes.

@export var traits: Array[TraitDef] = []
## Customs from home: only some newcomers bring one, on top of their traits.
@export var customs: Array[TraitDef] = []
@export_range(0.0, 1.0) var custom_chance: float = 0.4


## Finds a trait by its id, or null if there is none.
func find(trait_id: StringName) -> TraitDef:
	for item in traits + customs:
		if item.id == trait_id:
			return item
	return null

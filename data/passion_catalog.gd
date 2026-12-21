class_name PassionCatalog
extends Resource
## The passions a unit can have. `none` is what every skill has without a passion; `passions`
## are the ones that can be rolled. A UnitDef points to it (`passions`).
## To add one: create a PassionDef file in data/passions/, then add it to this list.

@export var none: PassionDef
@export var passions: Array[PassionDef] = []


## Finds a passion by its id (also "none"), or null if there is none.
func find(passion_id: StringName) -> PassionDef:
	if none != null and none.id == passion_id:
		return none
	for item in passions:
		if item.id == passion_id:
			return item
	return null

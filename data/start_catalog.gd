class_name StartCatalog
extends Resource
## The starts offered in the New game menu (data/start_catalog.tres). The first is the default.

@export var starts: Array[StartSettings] = []


## The start with this id, or null.
func find(start_id: StringName) -> StartSettings:
	for start in starts:
		if start.id == start_id:
			return start
	return null

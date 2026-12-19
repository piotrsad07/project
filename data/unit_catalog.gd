class_name UnitCatalog
extends Resource
## Lists every UnitDef (STUB: owner = agent 8; also make data/unit_catalog.tres).

@export var units: Array[UnitDef] = []


func find(unit_id: StringName) -> UnitDef:
	for unit in units:
		if unit.id == unit_id:
			return unit
	return null

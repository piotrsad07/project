class_name BuildingCatalog
extends Resource
## The list of every building type in the game (the pile of goods included).
## To add one: create a BuildingDef file in data/buildings/, then add it to this list.
## Workplaces are the buildings with worker slots (see workplaces()).

@export var buildings: Array[BuildingDef] = []


## Finds a building type by its id, or null if there is none.
func find(building_id: StringName) -> BuildingDef:
	for building in buildings:
		if building.id == building_id:
			return building
	return null


## The building types workers can be assigned to (worker_slots above 0).
func workplaces() -> Array[BuildingDef]:
	return buildings.filter(func(building: BuildingDef) -> bool: return building.worker_slots > 0)


## The workplaces whose workers take on this profession.
func workplaces_for(profession: ProfessionDef) -> Array[BuildingDef]:
	return workplaces().filter(func(building: BuildingDef) -> bool: return building.required_profession == profession)

class_name RoadCatalog
extends Resource
## Lists every RoadDef (STUB: owner = agent 8; also make data/road_catalog.tres).

@export var roads: Array[RoadDef] = []


func find(road_id: StringName) -> RoadDef:
	for road in roads:
		if road.id == road_id:
			return road
	return null

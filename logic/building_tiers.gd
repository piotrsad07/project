class_name BuildingTiers
extends RefCounted
## The upgrade chain seen from the top: what a building was one tier lower, and what that
## tier costs to build from nothing.

## Loaded when first asked for: a preload here ran in a circle and broke some scripts.
const CATALOG_PATH := "res://data/building_catalog.tres"


static func catalog() -> BuildingCatalog:
	return load(CATALOG_PATH) as BuildingCatalog


## The building that upgrades into this one, or null for a basic building.
static func _below(type: BuildingDef) -> BuildingDef:
	for candidate in catalog().buildings:
		if candidate.upgrade_to != null and candidate.upgrade_to.id == type.id:
			return candidate
	return null


## One tier down; a basic building stays as it is.
static func lower(type: BuildingDef) -> BuildingDef:
	var below := _below(type)
	return below if below != null else type


## The first tier of this building.
static func base(type: BuildingDef) -> BuildingDef:
	var result := type
	while _below(result) != null:
		result = _below(result)
	return result


## The base tier's cost plus every upgrade on the way to this tier.
static func full_cost(type: BuildingDef) -> Dictionary[ResourceDef, int]:
	var result: Dictionary[ResourceDef, int] = {}
	var step := type
	while step != null:
		for resource in step.cost:
			result[resource] = result.get(resource, 0) + step.cost[resource]
		step = _below(step)
	return result

class_name StateFactory
extends RefCounted
## Test helper (not a test). Builds a GameState whose player already has some goods.
##
## Costs are paid from warehouses, so the goods must be inside one. This adds a "virtual"
## warehouse straight to the stockpile: it can hold a huge amount of every resource, but it
## is not in `state.buildings` and covers no tile, so maps and routes in a test stay exactly
## as the test draws them.

const BIG := 1000000


## A game state on `map` with `goods` in a virtual warehouse. `extra_resources` are
## resources (besides the ones in the catalog and in `goods`) that it must also be able to hold.
static func with_goods(map: MapData, goods: Dictionary[ResourceDef, int] = {}, extra_resources: Array[ResourceDef] = []) -> GameState:
	var state := GameState.new(map)
	add_virtual_warehouse(state, goods, extra_resources)
	return state


## Gives an existing state the virtual warehouse and puts `goods` in it.
static func add_virtual_warehouse(state: GameState, goods: Dictionary[ResourceDef, int] = {}, extra_resources: Array[ResourceDef] = []) -> PlacedBuilding:
	var capacity: Dictionary[ResourceDef, int] = {}
	var catalog: ResourceCatalog = load("res://data/resource_catalog.tres")
	for resource in catalog.resources:
		capacity[resource] = BIG
	for resource in goods:
		capacity[resource] = BIG
	for resource in extra_resources:
		capacity[resource] = BIG
	var type := BuildingDef.new()
	type.id = &"virtual_warehouse"
	type.display_name = "Virtual warehouse"
	type.is_warehouse = true
	type.storage = capacity
	var warehouse := PlacedBuilding.new(type, Vector2i.ZERO)
	state.stockpile.on_building_placed(warehouse)
	state.stockpile.add(goods)
	return warehouse

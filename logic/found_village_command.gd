class_name FoundVillageCommand
extends Command
## "Found a new village next to the fallen one." The old buildings fall to ruin, a new cell of
## land opens and new settlers arrive there with a fresh pile of goods. Time runs on.

const START := "res://data/start_settings.tres"

var _system: WorkerSystem
var _pathfinding: PathfindingService


func _init(system: WorkerSystem, pathfinding: PathfindingService) -> void:
	_system = system
	_pathfinding = pathfinding


func is_valid(state: GameState) -> bool:
	return state.region.fallen != 0 and state.map_settings != null and new_cell(state) != null


## Free land next to yours, where no village lies, or null.
static func new_cell(state: GameState) -> Variant:
	for owned: Vector2i in state.world.owned_cells():
		for side: Vector2i in [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]:
			var cell := owned + side
			if state.world.can_merge(cell) and state.region.place_in_cell(cell) == null:
				return cell
	return null


## The middle tile of a cell.
static func middle_of(state: GameState, cell: Vector2i) -> Vector2i:
	var size := Vector2i(state.map_settings.width, state.map_settings.height)
	return cell * size + Vector2i(Vector2(size) / 2.0)


func apply(state: GameState) -> void:
	var cell: Vector2i = new_cell(state)
	_leave_ruins(state)
	state.merge_cell(cell)
	_forget(state)
	state.region.home = cell
	var start: StartSettings = load(START)
	var spot: Variant = state.find_building_spot(start.starting_pile, middle_of(state, cell), 40)
	if spot == null:
		return
	var pile := state.add_pile(start.starting_pile, spot as Vector2i, 0, start.starting_amounts)
	StartSetup.spawn_workers(_system, _pathfinding, start, pile.entrance_cell())
	state.chronicle.add(&"founding", "A new village was founded next to the old one")


## Every building falls; an expedition can save some of what it was built from.
func _leave_ruins(state: GameState) -> void:
	var nature: NatureDef = load("res://data/nature.tres")
	for building: PlacedBuilding in state.buildings.duplicate():
		var cell := building.grid_position
		var loot := {}
		for resource in building.type.cost:
			var amount := int(building.type.cost[resource] * nature.own_ruin_share)
			if amount > 0:
				loot[String(resource.id)] = amount
		state.remove_building(building)
		if not loot.is_empty() and state.is_tile_buildable(cell):
			state.nature.own_ruins[cell] = loot
			state.set_tile(cell, MapData.Tile.RUIN)
	state.burnt.clear()


## What belonged to the old village and not to the world.
func _forget(state: GameState) -> void:
	state.region.fallen = 0
	state.treasury.pay(state.treasury.silver)
	state.market.trade_days = 0
	if state.ranks.catalog != null and not state.ranks.catalog.ranks.is_empty():
		state.ranks.read(String(state.ranks.catalog.ranks[0].id))

extends SceneTree
## Checks building entrances in the rules: the data, how the entrance turns with the
## building, routes ending on it, placement never covering it, and blocked entrances.
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_entrances.gd

const ROTATIONS: Array[int] = [0, 90, 180, 270]

var _failures: int = 0
var _wood: ResourceDef = load("res://data/resources/wood.tres")
var _house: BuildingDef = load("res://data/buildings/house.tres")
var _cutter: BuildingDef = load("res://data/buildings/woodcutter.tres")
var _store: BuildingDef = load("res://data/buildings/storehouse.tres")
var _workshop: BuildingDef = load("res://data/buildings/workshop.tres")
var _road: RoadDef = load("res://data/roads/dirt_road.tres")
var _terrain: TerrainCatalog = load("res://data/terrain_catalog.tres")
var _worker_type: UnitDef = load("res://data/units/worker.tres")


func _initialize() -> void:
	WorkerProfiles.neutral_stats = true   # random traits would change the numbers
	_test_entrance_data()
	_test_entrance_turns_with_the_building()
	_test_entrance_is_always_beside_the_footprint()
	_test_four_quarter_turns_make_a_full_turn()
	_test_path_ends_on_the_entrance()
	_test_placement_is_refused_on_an_entrance()
	_test_rotated_entrance_is_protected_too()
	_test_roads_may_cross_entrances()
	_test_blocked_entrance_makes_the_building_unreachable()
	_test_entrance_blocked_by_terrain()
	_test_workers_spawn_on_the_entrance()
	_test_jobs_skip_and_cancel_unreachable_entrances()
	_test_a_boxed_in_pickup_just_waits()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _all_types() -> Array[BuildingDef]:
	return [_house, _cutter, _store, _workshop]


func _test_entrance_data() -> void:
	for type in _all_types():
		_check(type.is_entrance_valid(), "%s: the entrance offset %s is a tile just outside its footprint" % [type.id, type.entrance_offset])
	_check(_house.entrance_offset == Vector2i(0, 1) and _cutter.entrance_offset == Vector2i(0, 2) and _store.entrance_offset == Vector2i(0, 2) and _workshop.entrance_offset == Vector2i(0, 3), "every building's door is on its south side, left column")
	var bad := BuildingDef.new()
	bad.footprint = Vector2i(2, 2)
	bad.entrance_offset = Vector2i(0, 0)
	_check(not bad.is_entrance_valid(), "an entrance inside the footprint is invalid")
	bad.entrance_offset = Vector2i(5, 5)
	_check(not bad.is_entrance_valid(), "an entrance far away is invalid")
	bad.entrance_offset = Vector2i(2, 2)
	_check(not bad.is_entrance_valid(), "an entrance on a diagonal corner is invalid")
	bad.entrance_offset = Vector2i(-1, 1)
	_check(bad.is_entrance_valid() and bad.door_direction() == Vector2i(-1, 0) and bad.door_cell() == Vector2i(0, 1), "a west entrance is valid and the door faces west")


## The 2x3 workshop (door at its south-west corner) at (10,10), turned each way.
func _test_entrance_turns_with_the_building() -> void:
	var expected := {
		0: [Vector2i(10, 13), Vector2i(0, 1)],
		90: [Vector2i(9, 10), Vector2i(-1, 0)],
		180: [Vector2i(11, 9), Vector2i(0, -1)],
		270: [Vector2i(13, 11), Vector2i(1, 0)],
	}
	for rotation in ROTATIONS:
		var building := PlacedBuilding.new(_workshop, Vector2i(10, 10), rotation)
		_check(building.entrance_cell() == expected[rotation][0], "workshop turned %d: entrance %s (got %s)" % [rotation, expected[rotation][0], building.entrance_cell()])
		_check(building.door_direction() == expected[rotation][1], "workshop turned %d: the door faces %s" % [rotation, expected[rotation][1]])
	# A 1x1 house: the entrance goes round it.
	var turned: Array[Vector2i] = []
	for rotation in ROTATIONS:
		turned.append(PlacedBuilding.new(_house, Vector2i(5, 5), rotation).entrance_cell())
	_check(turned == [Vector2i(5, 6), Vector2i(4, 5), Vector2i(5, 4), Vector2i(6, 5)], "a house's entrance goes south, west, north, east as it turns clockwise (%s)" % [turned])


func _test_entrance_is_always_beside_the_footprint() -> void:
	for type in _all_types():
		for rotation in ROTATIONS:
			var building := PlacedBuilding.new(type, Vector2i(10, 10), rotation)
			var entrance := building.entrance_cell()
			var door_tile := entrance - building.door_direction()
			_check(not building.cells().has(entrance) and building.cells().has(door_tile), "%s turned %d: the entrance is outside, the door tile inside, side by side" % [type.id, rotation])


func _test_four_quarter_turns_make_a_full_turn() -> void:
	var size := Vector2i(2, 3)
	var offset := Vector2i(0, 3)
	var current := offset
	var current_size := size
	for i in 4:
		current = Footprint.rotate_offset(current, current_size, 90)
		current_size = Vector2i(current_size.y, current_size.x)
	_check(current == offset and current_size == size, "turning a quarter turn four times gives the start again")
	_check(Footprint.rotate_direction(Vector2i(0, 1), 90) == Vector2i(-1, 0) and Footprint.rotate_direction(Vector2i(0, 1), 270) == Vector2i(1, 0), "a south door turns west at 90 and east at 270")


func _test_path_ends_on_the_entrance() -> void:
	for rotation in ROTATIONS:
		var each_state := GameState.new(MapData.new(24, 24))
		var each_building := each_state.add_building(_store, Vector2i(10, 10), rotation)
		var each_service := PathfindingService.new(each_state, _terrain)
		var entrance := each_building.entrance_cell()
		var starts: Array[Vector2i] = [Vector2i(1, 1), Vector2i(22, 3), Vector2i(2, 20), Vector2i(21, 21), Vector2i(10, 8), Vector2i(12, 11)]
		var all_end_on_the_door := true
		for start in starts:
			var path := each_service.find_path_to_building(start, each_building)
			if path.is_empty() or path[-1] != entrance:
				all_end_on_the_door = false
		_check(all_end_on_the_door, "turned %d: routes from every side end on the entrance %s" % [rotation, entrance])
		_check(each_service.find_path_to_building(entrance, each_building) == [entrance], "turned %d: standing on the entrance, the route is just that tile" % rotation)
	# Even right next to a wall of the building, the worker walks round to the door.
	var state := GameState.new(MapData.new(24, 24))
	var building := state.add_building(_store, Vector2i(10, 10))
	var service := PathfindingService.new(state, _terrain)
	var beside_wall := service.find_path_to_building(Vector2i(9, 10), building)
	_check(beside_wall.size() > 2 and beside_wall[-1] == building.entrance_cell(), "from a tile touching the wall, the route still ends on the door (%d tiles)" % beside_wall.size())


func _test_placement_is_refused_on_an_entrance() -> void:
	var state := StateFactory.with_goods(MapData.new(24, 24), {_wood: 1000})
	var building := state.add_building(_store, Vector2i(10, 10))   # entrance (10, 12)
	var entrance := building.entrance_cell()
	_check(entrance == Vector2i(10, 12), "(setup) the storehouse's entrance is (10,12)")
	_check(state.is_entrance_tile(entrance) and not state.is_entrance_tile(Vector2i(11, 12)), "the state knows which tiles are entrances")
	_check(not state.can_place(_house, entrance), "can't place a building on another building's entrance tile")
	var wood_before := state.stockpile.total(_wood)
	_check(not state.execute(PlaceBuildingCommand.new(_house, entrance)), "PlaceBuildingCommand is refused there")
	_check(state.stockpile.total(_wood) == wood_before and state.building_at(entrance) == null, "and nothing was paid or built")
	_check(not state.can_place(_cutter, Vector2i(9, 11)), "a 2x2 building with only one corner on the entrance is refused too")
	_check(state.can_place(_house, Vector2i(11, 12)), "the tile next to the entrance is fine")
	_check(state.execute(PlaceBuildingCommand.new(_house, Vector2i(11, 12))), "and a building can be placed there")
	_check(state.can_place(_house, Vector2i(9, 12)), "so is the tile on the other side")
	# Once the building is gone, its entrance is free for building again.
	state.execute(DemolishBuildingCommand.new(Vector2i(10, 10)))
	_check(state.can_place(_house, entrance), "after demolishing, the old entrance tile can be built on")


func _test_rotated_entrance_is_protected_too() -> void:
	var state := GameState.new(MapData.new(24, 24))
	var building := state.add_building(_store, Vector2i(10, 10), 90)   # door turns to the west
	var entrance := building.entrance_cell()
	_check(entrance == Vector2i(9, 10), "(setup) turned 90, the entrance is on the west side (%s)" % entrance)
	_check(not state.can_place(_house, entrance), "the turned entrance is protected")
	_check(state.can_place(_house, Vector2i(10, 12)), "and the old south side is free now")


func _test_roads_may_cross_entrances() -> void:
	var state := StateFactory.with_goods(MapData.new(24, 24), {_wood: 10})
	var building := state.add_building(_store, Vector2i(10, 10))
	var entrance := building.entrance_cell()
	_check(state.can_place_road(entrance), "a road can be laid on an entrance tile")
	_check(state.execute(PlaceRoadCommand.new(_road, entrance)), "and the command works")
	_check(state.road_at(entrance) == _road, "the road is there")
	var service := PathfindingService.new(state, _terrain)
	var path := service.find_path_to_building(Vector2i(2, 12), building)
	_check(not path.is_empty() and path[-1] == entrance, "workers still reach the entrance, now on a road")
	_check(not state.can_place(_house, entrance), "(and a building still can't go there)")


func _test_blocked_entrance_makes_the_building_unreachable() -> void:
	var state := GameState.new(MapData.new(24, 24))
	var service := PathfindingService.new(state, _terrain)
	var building := state.add_building(_store, Vector2i(10, 10))
	var other := state.add_building(_cutter, Vector2i(2, 2))
	_check(service.is_entrance_open(building) and not service.find_path_to_building(Vector2i(2, 12), building).is_empty(), "(setup) reachable while the entrance is open")
	_check(service.building_route_cost(other, building) > 0.0, "(setup) the walking cost between the two is positive")
	# Something stands on the entrance. Every other side stays open.
	var plug := _plug()
	state.add_building(plug, building.entrance_cell())
	_check(service.border_cells(building).size() >= 6, "(setup) plenty of other tiles beside the building are still free")
	_check(not service.is_entrance_open(building), "the entrance counts as blocked")
	_check(service.find_path_to_building(Vector2i(2, 12), building).is_empty(), "no route to a building whose entrance is blocked, even from the next tile")
	_check(service.find_path_to_building(Vector2i(10, 8), building).is_empty(), "...from any side")
	_check(service.building_route_cost(other, building) == -1.0 and service.building_route_cost(building, other) == -1.0, "the walking cost to and from it is -1")
	state.remove_building(state.building_at(building.entrance_cell()))
	_check(service.is_entrance_open(building) and not service.find_path_to_building(Vector2i(2, 12), building).is_empty(), "when the blocker is removed it is reachable again")


func _test_entrance_blocked_by_terrain() -> void:
	var map := MapData.new(24, 24)
	map.set_tile(10, 12, MapData.Tile.STONE)    # the storehouse's entrance
	var state := GameState.new(map)
	var service := PathfindingService.new(state, _terrain)
	var building := state.add_building(_store, Vector2i(10, 10))
	_check(not service.is_entrance_open(building) and service.find_path_to_building(Vector2i(2, 2), building).is_empty(), "an entrance on stone is unreachable")
	_check(state.can_place(_store, Vector2i(10, 10)) == false, "(the building itself stands there)")
	var map2 := MapData.new(24, 24)
	map2.set_tile(10, 12, MapData.Tile.TREE)    # trees are solid (woodcutters chop them)
	var state2 := GameState.new(map2)
	var service2 := PathfindingService.new(state2, _terrain)
	var building2 := state2.add_building(_store, Vector2i(10, 10))
	_check(not service2.is_entrance_open(building2) and service2.find_path_to_building(Vector2i(2, 2), building2).is_empty(), "an entrance in trees is unreachable (trees are solid)")


func _test_workers_spawn_on_the_entrance() -> void:
	var state := GameState.new(MapData.new(24, 24))
	var service := PathfindingService.new(state, _terrain)
	var system := WorkerSystem.new(state, service)
	var house := state.add_building(_house, Vector2i(8, 8), 90)
	system.spawn_worker(load("res://data/units/worker.tres"), house)
	_check(system.workers.size() == 1 and system.workers[0].tile == house.entrance_cell(), "a new worker stands on its house's entrance tile (%s)" % house.entrance_cell())
	var blocked := state.add_building(_house, Vector2i(14, 8))
	state.add_building(_plug(), blocked.entrance_cell())
	_check(system.spawn_worker(_worker_type, blocked) == null, "a house with a blocked entrance can't spawn a worker")


func _test_jobs_skip_and_cancel_unreachable_entrances() -> void:
	var state := GameState.new(MapData.new(30, 14))
	var service := PathfindingService.new(state, _terrain)
	var system := WorkerSystem.new(state, service)
	var cutter := state.add_building(_cutter, Vector2i(2, 2))
	var near_store := state.add_building(_store, Vector2i(12, 2))
	var far_store := state.add_building(_store, Vector2i(24, 8))
	cutter.storage.add_produced(_wood, 20)
	state.add_building(_plug(), near_store.entrance_cell())   # the nearer store's door is blocked
	system.plan_jobs()
	var targets: Array[PlacedBuilding] = []
	for job in system.board.open_jobs():
		targets.append(job.target)
	_check(not targets.is_empty() and not targets.has(near_store) and targets.has(far_store), "jobs go to the store with an open entrance, not the nearer blocked one")
	# Block the far store's entrance while jobs are on the board: they are cancelled.
	state.add_building(_plug(), far_store.entrance_cell())
	_check(system.board.open_jobs().is_empty() and system.board.claimed_jobs().is_empty(), "blocking the target's entrance cancels its jobs")
	_check(cutter.storage.available_to_take(_wood) == 20 and far_store.storage.free_space(_wood) == 200, "and gives back the promised goods and room")


## A pickup whose entrance is boxed in (but not blocked) is not the target's fault: the job waits.
func _test_a_boxed_in_pickup_just_waits() -> void:
	var state := GameState.new(MapData.new(30, 14))
	var service := PathfindingService.new(state, _terrain)
	var system := WorkerSystem.new(state, service)
	var cutter := state.add_building(_cutter, Vector2i(2, 2))
	var store := state.add_building(_store, Vector2i(20, 8))
	state.add_building(_house, Vector2i(8, 8))
	cutter.storage.add_produced(_wood, 20)
	system.plan_jobs()
	var jobs_before := system.board.open_jobs().size()
	var door := cutter.entrance_cell()
	for offset in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1)]:
		state.add_building(_plug(), door + offset)
	_check(service.is_boxed_in(door), "(setup) the pickup's entrance is boxed in")
	_check(system.board.open_jobs().size() == jobs_before and jobs_before > 0, "its jobs stay on the board and wait")
	_check(store != null, "(setup done)")


func _plug() -> BuildingDef:
	var plug := BuildingDef.new()
	plug.id = &"plug"
	plug.display_name = "Plug"
	plug.entrance_offset = Vector2i(0, 1)
	return plug


func _check(condition: bool, label: String) -> void:
	print(("PASS: " if condition else "FAIL: ") + label)
	if not condition:
		_failures += 1

extends SceneTree
## The placement preview: walling in another door is refused, the walk to the nearest
## storehouse, and picking up a building type with build_pick (Q).
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_placement_preview.gd

var _failures: int = 0
var _house: BuildingDef = load("res://data/buildings/house.tres")
var _storehouse: BuildingDef = load("res://data/buildings/storehouse.tres")
var _unit: UnitDef = load("res://data/units/worker.tres")
var _terrain: TerrainCatalog = load("res://data/terrain_catalog.tres")


func _initialize() -> void:
	_test_rules()
	await _test_preview()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _test_rules() -> void:
	var state := GameState.new(MapData.new(30, 20))
	var service := PathfindingService.new(state, _terrain)
	var system := WorkerSystem.new(state, service)
	system.spawn_worker_at(_unit, Vector2i(2, 2))
	var spot := Vector2i(15, 5)
	_check(state.nearest_storehouse_walk(_house, spot).is_empty(), "no walk without a storehouse")
	var first := state.add_building(_house, Vector2i(10, 5))
	var door := first.entrance_cell()
	# Stone round the first door, leaving one gap below it.
	for offset: Vector2i in [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(-1, 1), Vector2i(1, 1)]:
		state.set_tile(door + offset, MapData.Tile.STONE)
	var plug := Vector2i(door.x - _house.entrance_offset.x, door.y + 1)  # the house that covers the gap
	_check(state.doors_cut_off(_house, plug).has(first), "building over the gap walls the door in")
	_check(not state.can_place(_house, plug), "and is refused")
	_check(state.doors_cut_off(_house, spot).is_empty() and state.can_place(_house, spot), "open ground is still fine")

	var store := state.add_building(_storehouse, Vector2i(22, 5))
	var walk := state.nearest_storehouse_walk(_house, spot)
	var from := PlacedBuilding.new(_house, spot, 0).entrance_cell()
	var straight := Vector2(store.entrance_cell() - from).length()
	_check(walk.get("building") == store and walk["tiles"] >= straight - 0.01, "the walk to the storehouse is measured")
	for y in 20:
		state.set_tile(Vector2i(20, y), MapData.Tile.STONE)
	_check(state.nearest_storehouse_walk(_house, spot).is_empty(), "no walk through a wall")


func _test_preview() -> void:
	var key := InputEventKey.new()
	key.physical_keycode = KEY_Q
	key.pressed = true
	_check(InputMap.has_action("build_pick") and key.is_action_pressed("build_pick"), "Q is the build_pick action")

	var main: Node = (load("res://scenes/Main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await process_frame
	main.set_process(false)
	var state: GameState = main.game_state
	var placer: BuildingPlacer = main.get_node("BuildingPlacer")
	placer.set_process(false)
	var centre := Vector2i(int(state.map.width / 2.0), int(state.map.height / 2.0))
	var spot: Vector2i = state.find_building_spot(_house, centre)
	var house := state.add_building(_house, spot)
	_check(not placer.pick_at(Vector2i(-50, -50)), "empty ground picks nothing")
	_check(placer.pick_at(house.cells()[0]) and placer.is_placing(), "pointing at a house starts placing a house")

	placer.preview_at(state.find_building_spot(_house, centre))
	_check(placer.marker().text() == "No storehouse yet", "the preview says there is no storehouse")
	var free: Vector2i = state.find_building_spot(_storehouse, centre)
	state.add_building(_storehouse, free)
	placer.start_placing(_house)
	placer.preview_at(state.find_building_spot(_house, centre))
	_check(placer.marker().text().contains(" to Storehouse"), "and then the walk to it")
	placer.cancel()
	_check(placer.marker().text() == "", "cancelling hides the door mark")
	main.queue_free()


func _check(condition: bool, label: String) -> void:
	print(("PASS: " if condition else "FAIL: ") + label)
	if not condition:
		_failures += 1

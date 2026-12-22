extends SceneTree
## A building can't be placed where nobody can walk to its door: door on stone or a sapling,
## walled off, or cut off by the building itself.
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_door_reach.gd

var _failures: int = 0
var _house: BuildingDef = load("res://data/buildings/house.tres")
var _unit: UnitDef = load("res://data/units/worker.tres")
var _terrain: TerrainCatalog = load("res://data/terrain_catalog.tres")


func _initialize() -> void:
	var state := GameState.new(MapData.new(30, 20))
	var service := PathfindingService.new(state, _terrain)
	var system := WorkerSystem.new(state, service)
	var spot := Vector2i(10, 5)
	var door := PlacedBuilding.new(_house, spot, 0).entrance_cell()
	_check(state.can_place(_house, spot), "with no settlers yet, open ground is fine")
	system.spawn_worker_at(_unit, Vector2i(2, 2))
	_check(state.can_place(_house, spot), "a door a settler can walk to is fine")
	state.set_tile(door, MapData.Tile.STONE)
	_check(not state.can_place(_house, spot) and state.lacks_door_route(_house, spot), "a door on stone is refused")
	state.set_tile(door, MapData.Tile.SAPLING)
	_check(not state.can_place(_house, spot), "a door on a sapling is refused")
	state.set_tile(door, MapData.Tile.GRASS)
	for y in 20:
		if y != 6:
			state.set_tile(Vector2i(8, y), MapData.Tile.STONE)
	_check(state.can_place(_house, spot), "a door reached through a gap is fine")
	state.set_tile(Vector2i(8, 6), MapData.Tile.STONE)
	_check(not state.can_place(_house, spot), "a walled-off door is refused")
	_check(service.is_walkable(spot), "checking leaves the ground walkable")
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _check(condition: bool, label: String) -> void:
	print(("PASS: " if condition else "FAIL: ") + label)
	if not condition:
		_failures += 1

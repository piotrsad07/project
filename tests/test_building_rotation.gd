extends SceneTree
## Checks rotated footprints and rotated building placement.
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_building_rotation.gd

var _failures: int = 0
var _wood: ResourceDef = load("res://data/resources/wood.tres")
var _stone: ResourceDef = load("res://data/resources/stone.tres")
var _food: ResourceDef = load("res://data/resources/food.tres")
var _workshop: BuildingDef = load("res://data/buildings/workshop.tres")


func _initialize() -> void:
	_test_workshop_is_not_square()
	_test_rotated_sizes()
	_test_rotated_cells()
	_test_turn_wraps_around()
	_test_fits_upright_but_not_rotated()
	_test_fits_rotated_but_not_upright()
	_test_rotated_buildings_block_each_other()
	_test_rotation_is_recorded()
	_test_invalid_rotation_rejected()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _test_workshop_is_not_square() -> void:
	_check(_workshop.footprint == Vector2i(2, 3), "workshop footprint is 2x3")


func _test_rotated_sizes() -> void:
	var size := Vector2i(2, 3)
	_check(Footprint.rotated_size(size, 0) == Vector2i(2, 3), "0 deg keeps 2x3")
	_check(Footprint.rotated_size(size, 90) == Vector2i(3, 2), "90 deg makes 3x2")
	_check(Footprint.rotated_size(size, 180) == Vector2i(2, 3), "180 deg keeps 2x3")
	_check(Footprint.rotated_size(size, 270) == Vector2i(3, 2), "270 deg makes 3x2")


func _test_rotated_cells() -> void:
	var upright := Footprint.cells(Vector2i(2, 3), Vector2i(4, 4), 0)
	var turned := Footprint.cells(Vector2i(2, 3), Vector2i(4, 4), 90)
	_check(upright.size() == 6 and turned.size() == 6, "2x3 covers 6 tiles either way")
	_check(Vector2i(5, 6) in upright and not Vector2i(6, 4) in upright, "upright covers (4,4)-(5,6)")
	_check(Vector2i(6, 5) in turned and not Vector2i(4, 6) in turned, "turned covers (4,4)-(6,5)")


func _test_turn_wraps_around() -> void:
	_check(Footprint.turn(270, 1) == 0, "clockwise from 270 goes to 0")
	_check(Footprint.turn(0, -1) == 270, "counter-clockwise from 0 goes to 270")
	_check(Footprint.turn(90, 1) == 180, "clockwise from 90 goes to 180")


## Empty 10x10 grass map.
func _make_state() -> GameState:
	# Plenty of resources, so these tests only check space and rotation.
	return StateFactory.with_goods(MapData.new(10, 10), {_wood: 9999, _stone: 9999, _food: 9999})


func _test_fits_upright_but_not_rotated() -> void:
	var state := _make_state()
	# Tree just to the right of an upright 2x3 at (0,0), but inside a turned 3x2.
	state.map.set_tile(2, 0, MapData.Tile.TREE)
	_check(state.can_place(_workshop, Vector2i(0, 0), 0), "fits upright next to a tree")
	_check(not state.can_place(_workshop, Vector2i(0, 0), 90), "blocked by tree when turned 90")
	_check(not state.can_place(_workshop, Vector2i(0, 0), 270), "blocked by tree when turned 270")


func _test_fits_rotated_but_not_upright() -> void:
	var state := _make_state()
	# Stone just below a turned 3x2 at (0,0), but inside an upright 2x3.
	state.map.set_tile(0, 2, MapData.Tile.STONE)
	_check(not state.can_place(_workshop, Vector2i(0, 0), 0), "blocked by stone upright")
	_check(state.can_place(_workshop, Vector2i(0, 0), 90), "fits when turned 90")


func _test_rotated_buildings_block_each_other() -> void:
	var state := _make_state()
	state.execute(PlaceBuildingCommand.new(_workshop, Vector2i(0, 0), 90))  # covers (0,0)-(2,1)
	_check(not state.execute(PlaceBuildingCommand.new(_workshop, Vector2i(2, 1), 0)),
		"upright workshop overlapping a turned one is blocked")
	_check(state.execute(PlaceBuildingCommand.new(_workshop, Vector2i(3, 0), 0)),
		"upright workshop right next to a turned one fits")
	# Map edge: turned 3x2 at x=8 would need x=8..10 on a 10-wide map.
	_check(not state.can_place(_workshop, Vector2i(8, 5), 90), "turned workshop past the edge is blocked")
	_check(state.can_place(_workshop, Vector2i(8, 5), 0), "upright workshop at the edge fits")


func _test_rotation_is_recorded() -> void:
	var state := _make_state()
	var command := PlaceBuildingCommand.new(_workshop, Vector2i(1, 1), 270)
	_check(command.rotation_degrees == 270, "command holds the rotation")
	state.execute(command)
	var building := state.buildings[0]
	_check(building.rotation_degrees == 270, "placed building records the rotation")
	_check(building.size() == Vector2i(3, 2), "placed building reports its rotated size")


func _test_invalid_rotation_rejected() -> void:
	var state := _make_state()
	_check(not state.execute(PlaceBuildingCommand.new(_workshop, Vector2i(0, 0), 45)), "45 deg is rejected")
	_check(not state.execute(PlaceBuildingCommand.new(_workshop, Vector2i(0, 0), 360)), "360 deg is rejected")
	_check(state.buildings.is_empty(), "nothing placed by invalid rotations")


func _check(condition: bool, label: String) -> void:
	print(("PASS: " if condition else "FAIL: ") + label)
	if not condition:
		_failures += 1

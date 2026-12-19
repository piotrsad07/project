extends SceneTree
## Checks building names in the rules: finished buildings are "<type> <n>" with the lowest free
## number per type, demolished numbers are reused, sites and piles keep the type name, and a
## site is numbered when it finishes.
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_building_names.gd

var _failures: int = 0
var _cutter: BuildingDef = load("res://data/buildings/woodcutter.tres")
var _house: BuildingDef = load("res://data/buildings/house.tres")
var _pile: BuildingDef = load("res://data/buildings/pile.tres")


func _initialize() -> void:
	_test_numbering_per_type()
	_test_number_reused_after_demolish()
	_test_site_and_pile_keep_type_name()
	_test_site_is_numbered_when_finished()
	_test_next_name_with_except()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _check(ok: bool, message: String) -> void:
	if not ok:
		_failures += 1
		print("FAIL: ", message)


func _make_state() -> GameState:
	var state := GameState.new(MapData.new(40, 20))
	state.rules = load("res://data/game_rules.tres")
	return state


func _test_numbering_per_type() -> void:
	var state := _make_state()
	var a := state.add_building(_cutter, Vector2i(2, 2))
	var b := state.add_building(_cutter, Vector2i(8, 2))
	var c := state.add_building(_cutter, Vector2i(14, 2))
	var h := state.add_building(_house, Vector2i(2, 10))
	_check(a.display_name == _cutter.display_name + " 1", "first is 1, got %s" % a.display_name)
	_check(b.display_name == _cutter.display_name + " 2", "second is 2, got %s" % b.display_name)
	_check(c.display_name == _cutter.display_name + " 3", "third is 3, got %s" % c.display_name)
	_check(h.display_name == _house.display_name + " 1", "house has its own counter, got %s" % h.display_name)


func _test_number_reused_after_demolish() -> void:
	var state := _make_state()
	var a := state.add_building(_cutter, Vector2i(2, 2))
	state.add_building(_cutter, Vector2i(8, 2))
	state.add_building(_cutter, Vector2i(14, 2))
	state.remove_building(a)
	var again := state.add_building(_cutter, Vector2i(2, 2))
	_check(again.display_name == _cutter.display_name + " 1", "number 1 is reused, got %s" % again.display_name)
	var fourth := state.add_building(_cutter, Vector2i(20, 2))
	_check(fourth.display_name == _cutter.display_name + " 4", "next is 4, got %s" % fourth.display_name)


func _test_site_and_pile_keep_type_name() -> void:
	var state := _make_state()
	var site := state.add_construction_site(_cutter, Vector2i(2, 2))
	_check(site.display_name == _cutter.display_name, "site keeps type name, got %s" % site.display_name)
	var pile := state.add_pile(_pile, Vector2i(10, 10), 0, {})
	_check(pile.display_name == _pile.display_name, "pile keeps type name, got %s" % pile.display_name)
	var real := state.add_building(_cutter, Vector2i(8, 2))
	_check(real.display_name == _cutter.display_name + " 1", "a site does not use a number, got %s" % real.display_name)


func _test_site_is_numbered_when_finished() -> void:
	var state := _make_state()
	state.add_building(_cutter, Vector2i(2, 2))
	var site := state.add_construction_site(_cutter, Vector2i(8, 2))
	var seen: Array[String] = []
	state.construction_finished.connect(func(building: PlacedBuilding, _s: ConstructionSite) -> void:
		seen.append(building.display_name))
	state.finish_construction(site)
	_check(site.display_name == _cutter.display_name + " 2", "finished site is 2, got %s" % site.display_name)
	_check(seen.size() == 1 and seen[0] == site.display_name, "name set before the signal")


func _test_next_name_with_except() -> void:
	var state := _make_state()
	var a := state.add_building(_cutter, Vector2i(2, 2))
	_check(state.next_name_for(_cutter) == _cutter.display_name + " 2", "next without except is 2")
	_check(state.next_name_for(_cutter, a) == _cutter.display_name + " 1", "except ignores itself")

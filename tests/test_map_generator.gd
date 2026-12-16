extends SceneTree
## Checks that map generation is repeatable.
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_map_generator.gd

var _failures: int = 0


func _initialize() -> void:
	_test_same_seed_gives_same_map()
	_test_different_seed_gives_different_map()
	_test_map_has_trees_and_stone()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _test_same_seed_gives_same_map() -> void:
	var settings := _settings(42)
	_check(MapGenerator.generate(settings).equals(MapGenerator.generate(settings)),
		"same seed gives same map")


func _test_different_seed_gives_different_map() -> void:
	var a := MapGenerator.generate(_settings(42))
	var b := MapGenerator.generate(_settings(43))
	_check(not a.equals(b), "different seed gives different map")


func _test_map_has_trees_and_stone() -> void:
	var map := MapGenerator.generate(load("res://data/default_map_settings.tres") as MapSettings)
	var trees := map.count(MapData.Tile.TREE)
	var stones := map.count(MapData.Tile.STONE)
	print("  default map: %dx%d, %d trees, %d stone, %d grass" % [
		map.width, map.height, trees, stones, map.count(MapData.Tile.GRASS)])
	_check(trees > 0 and stones > 0, "default map has trees and stone")


func _settings(map_seed: int) -> MapSettings:
	var settings := MapSettings.new()
	settings.map_seed = map_seed
	return settings


func _check(condition: bool, label: String) -> void:
	print(("PASS: " if condition else "FAIL: ") + label)
	if not condition:
		_failures += 1

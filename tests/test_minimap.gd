extends SceneTree
## Checks the minimap: its picture of the land, clicking it, folding it and the room it takes.
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_minimap.gd

const SETTINGS := "user://test_minimap.cfg"

var _failures: int = 0


func _initialize() -> void:
	var main: Node = (load("res://scenes/Main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await process_frame
	main.set_process(false)
	var state: GameState = main.game_state
	var map: Minimap = main.minimap
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SETTINGS))
	map._settings = ViewSettings.new(SETTINGS)
	map.set_shown(true)

	var house: BuildingDef = load("res://data/buildings/house.tres")
	var spot := TestHelpers.find_grass_area(state.map, 6, 3)
	state.add_building(house, spot)
	var image := map.land_image()
	_check(image.get_size() == Vector2i(state.map.width, state.map.height), "one pixel a tile")
	_check(image.get_pixelv(spot - state.map.origin).is_equal_approx(_as_pixel(house.color)), "a house shows")

	var middle := map.tile_at(map.map_rect().get_center())
	var wanted := Vector2(state.map.origin) + Vector2(state.map.width, state.map.height) / 2.0
	_check(middle.distance_to(wanted) < 0.1, "the middle of the map: %s" % middle)
	_check(map.tile_at(Vector2(-50, -50)) == Vector2(state.map.origin), "outside clamps to the edge")

	var panel: BuildingPanel = main.get_node("UI/BuildingPanel")
	var pins: Control = main.get_node("UI/PinnedResources")
	_check(panel.reserved_bottom > map.side, "the side panel ends above the map")
	_check(pins.offset_right < -map.side, "the pinned goods sit left of the map")
	main.building_selector.select_cell(spot)
	await process_frame
	await process_frame
	_check(panel.get_global_rect().end.y <= map.get_global_rect().position.y + 0.5,
			"panel %s above map %s" % [panel.get_global_rect(), map.get_global_rect()])

	(map.get_node("Fold") as Button).pressed.emit()
	_check(not map.shown and panel.reserved_bottom < map.side, "folding gives the room back")
	var saved := ViewSettings.new(SETTINGS)
	saved.load_or_default()
	_check(not saved.minimap, "and is remembered")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SETTINGS))

	print("PASS" if _failures == 0 else "FAILED %d" % _failures)
	quit(1 if _failures > 0 else 0)


func _as_pixel(color: Color) -> Color:
	return Color8(color.r8, color.g8, color.b8)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		print("FAIL: " + what)

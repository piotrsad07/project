extends SceneTree
## "What is left in the work area" (WorkAreaCount): the line per workplace, coal staying secret
## until revealed, the building panel, the placement preview and the dragged work area.
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_work_area_count.gd

var _failures: int = 0
var _terrain: TerrainCatalog = load("res://data/terrain_catalog.tres")


func _initialize() -> void:
	_test_lines()
	_test_coal()
	await _test_panel()
	await _test_on_map()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _building(id: String) -> BuildingDef:
	return load("res://data/buildings/%s.tres" % id)


func _line(state: GameState, system: WorkerSystem, id: String, at: Vector2i) -> String:
	return WorkAreaCount.for_building(state.add_building(_building(id), at), system.workplaces)


func _test_lines() -> void:
	var state := GameState.new(MapData.new(40, 40))
	var system := WorkerSystem.new(state, PathfindingService.new(state, _terrain))
	state.map.set_tile(12, 10, MapData.Tile.TREE)
	state.map.set_tile(13, 10, MapData.Tile.BERRY_BUSH)
	state.map.set_tile(13, 11, MapData.Tile.BERRY_BUSH_EMPTY)
	state.map.set_tile(13, 12, MapData.Tile.BERRY_BUSH_EMPTY)
	state.map.set_tile(12, 12, MapData.Tile.STONE)
	state.map.set_tile(12, 13, MapData.Tile.CLAY)
	state.map.set_tile(12, 14, MapData.Tile.SAND)
	state.map.set_tile(13, 14, MapData.Tile.SAND)
	state.map.set_tile(39, 39, MapData.Tile.TREE)   # out of every work area
	_expect(_line(state, system, "woodcutter", Vector2i(8, 10)), "In the work area: 1 tree")
	_expect(_line(state, system, "healers_hut", Vector2i(8, 13)), "In the work area: 1 tree")
	_expect(_line(state, system, "forager_hut", Vector2i(8, 7)), "In the work area: 1 ripe bush, 2 empty")
	_expect(_line(state, system, "quarry", Vector2i(16, 10)), "In the work area: 1 stone tile")
	_expect(_line(state, system, "pit", Vector2i(16, 13)), "In the work area: 1 clay tile, 2 sand tiles")
	_check(_line(state, system, "forester", Vector2i(20, 20)).ends_with(" free spots to plant"), "the forester counts free spots")
	_expect(_line(state, system, "hunter_lodge", Vector2i(25, 25)), "")
	_expect(_line(state, system, "house", Vector2i(30, 30)), "")


func _test_coal() -> void:
	var state := GameState.new(MapData.new(30, 20))
	var system := WorkerSystem.new(state, PathfindingService.new(state, _terrain))
	var shaft_def := _building("mine_shaft")
	state.underground.amounts[Vector2i(10, 10)] = 100
	state.underground.kinds[Vector2i(10, 10)] = shaft_def.requires_deposit
	var shaft := state.add_building(shaft_def, Vector2i(10, 9))
	_expect(WorkAreaCount.for_building(shaft, system.workplaces), "")
	state.execute(RevealDepositsCommand.new(&"coal"))
	_expect(WorkAreaCount.for_building(shaft, system.workplaces), "Left underground: 100 coal")
	state.underground.amounts[Vector2i(10, 10)] = 0
	_expect(WorkAreaCount.for_building(shaft, system.workplaces), "Left underground: 0 coal")


func _test_panel() -> void:
	var state := GameState.new(MapData.new(40, 40))
	var system := WorkerSystem.new(state, PathfindingService.new(state, _terrain))
	system.set_hunger_def(load("res://data/hunger.tres"))
	var panel := BuildingPanel.new()
	root.add_child(panel)
	await process_frame
	panel.setup(state, system)
	state.map.set_tile(12, 10, MapData.Tile.TREE)
	panel.show_building(state.add_building(_building("woodcutter"), Vector2i(8, 10)))
	_expect(panel.left_text(), "In the work area: 1 tree")
	state.map.set_tile(12, 11, MapData.Tile.TREE)
	panel.refresh()
	_expect(panel.left_text(), "In the work area: 2 trees")
	panel.free()


func _test_on_map() -> void:
	var main: Node = (load("res://scenes/Main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await process_frame
	main.set_process(false)
	var state: GameState = main.game_state
	var placer: BuildingPlacer = main.get_node("BuildingPlacer")
	var tool: WorkAreaTool = main.get("work_area_tool")
	var spot := _grass(state.map, 8, 4)
	placer.start_placing(_building("woodcutter"))
	placer.set_process(false)
	placer.preview_at(spot)
	_check(placer.marker().text().contains("\nIn the work area: "), "the placement preview counts (%s)" % placer.marker().text())
	placer.cancel()
	var cutter := state.add_building(_building("woodcutter"), spot)
	_check(tool.start(cutter), "the work area tool starts")
	tool.begin_drag(spot + Vector2i(4, 0))
	tool.update_drag(spot + Vector2i(6, 2))
	_expect(tool.count_text(), "In the work area: 0 trees")
	tool.cancel()
	_expect(tool.count_text(), "")


func _grass(map: MapData, width: int, height: int) -> Vector2i:
	for y in range(2, map.height - height - 2):
		for x in range(2, map.width - width - 2):
			var free := true
			for dy in height:
				for dx in width:
					free = free and map.get_tile(x + dx, y + dy) == MapData.Tile.GRASS
			if free:
				return Vector2i(x, y)
	return Vector2i.ZERO


func _expect(got: String, wanted: String) -> void:
	_check(got == wanted, "'%s' (wanted '%s')" % [got, wanted])


func _check(condition: bool, label: String) -> void:
	if not condition:
		_failures += 1
	print("  %s %s" % ["ok  " if condition else "FAIL", label])

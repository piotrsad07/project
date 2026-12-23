extends SceneTree
## Checks the helpers shown while placing: grid lines, the sacred grove's quiet ring and a
## well's reach.
## Run from the project folder:
##   bash .claude/scripts/godot_locked.sh --headless -s res://tests/test_planning_aids.gd

var _failures: int = 0


func _initialize() -> void:
	WorkerProfiles.neutral_stats = true
	var main: Node = (load("res://scenes/Main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await process_frame
	main.set_process(false)
	var state: GameState = main.game_state
	var placer: BuildingPlacer = main.get_node("BuildingPlacer")
	var road_placer: RoadPlacer = main.get_node("RoadPlacer")
	placer.set_process(false)
	var well: BuildingDef = load("res://data/buildings/well.tres")
	var house: BuildingDef = load("res://data/buildings/house.tres")
	var spot := TestHelpers.find_grass_area(state.map, 14, 6)

	# Grid lines follow the preview and go with it.
	placer.start_placing(house)
	placer.preview_at(spot)
	_check(placer.aids().grid_area().has_point(spot), "the grid is around the preview")
	_check(placer.aids().reach_tile_count() == 0, "a house has no reach")
	placer.cancel()
	_check(placer.aids().grid_area() == Rect2i(), "no grid after cancelling")

	# A well shows its reach and counts what it would water.
	var burnable := state.add_building(house, spot + Vector2i(4, 0))
	_check(main.worker_system.fire.can_catch_fire(burnable), "a house can burn")
	placer.start_placing(well)
	placer.preview_at(spot)
	var radius := float(state.rules.fire.water_warning_distance)
	var centre := PlacedBuilding.new(well, spot, 0).footprint_centre()
	_check(placer.aids().reach_tile_count() == WellReach.cells(centre, radius, state.map.rect()).size(), "the reach is tinted")
	_check(placer.marker().text().contains("Reaches 1 building that can burn"), "and counted: " + placer.marker().text())
	placer.cancel()
	_check(placer.aids().reach_tile_count() == 0, "no reach after cancelling")

	# The grove's quiet ring.
	var trees: Array[Vector2i] = [spot + Vector2i(10, 2)]
	state.grove.plant(trees)
	var ring := state.grove.def().quiet_radius
	_check(state.grove.quiet_cells().size() == (2 * ring + 1) * (2 * ring + 1), "the ring is a square round the tree")
	placer.start_placing(house)
	placer.preview_at(spot + Vector2i(10, 4))
	_check(placer.aids().grove_tile_count() > 0, "the ring is tinted")
	_check(placer.marker().text().contains("sacred grove"), "and the preview warns")
	placer.preview_at(spot + Vector2i(0, 3))
	_check(not placer.marker().text().contains("sacred grove"), "no warning outside it")
	placer.cancel()
	_check(placer.aids().grove_tile_count() == 0, "no ring after cancelling")

	# Roads get the grid and the ring too.
	road_placer.start_placing(load("res://data/roads/dirt_road.tres"))
	road_placer.begin_drag(spot)
	road_placer.drag_to(spot + Vector2i(3, 0))
	_check(road_placer.aids().grid_area().has_point(spot + Vector2i(3, 0)), "a road drag has a grid")
	_check(road_placer.aids().grove_tile_count() > 0, "and the grove ring")
	road_placer.cancel()
	_check(road_placer.aids().grid_area() == Rect2i() and road_placer.aids().grove_tile_count() == 0, "gone after")

	print("test_planning_aids: %s" % ("PASS" if _failures == 0 else "%d FAILED" % _failures))
	quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		printerr("FAIL: " + what)

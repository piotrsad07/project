extends SceneTree
## The pit (digs clay or sand): the clay / sand resources, deposits, patch tiles (walkable), the Digger
## profession training Mining, generated patches (deterministic, trees and stone untouched), one
## pit digging the nearer of both, old saves, digging (the patch becomes grass, goods go home), labels, "No clay or sand", the whole loop to the storehouse, and the map view.
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_digging_pit.gd

var _failures: int = 0
var _clay: ResourceDef = load("res://data/resources/clay.tres")
var _sand: ResourceDef = load("res://data/resources/sand.tres")
var _pit: BuildingDef = load("res://data/buildings/pit.tres")
var _quarry: BuildingDef = load("res://data/buildings/quarry.tres")
var _storehouse: BuildingDef = load("res://data/buildings/storehouse.tres")
var _unit: UnitDef = load("res://data/units/worker.tres")
var _terrain: TerrainCatalog = load("res://data/terrain_catalog.tres")
var _skills: SkillCatalog = load("res://data/skill_catalog.tres")
var _professions: ProfessionCatalog = load("res://data/profession_catalog.tres")
var _buildings: BuildingCatalog = load("res://data/building_catalog.tres")


func _initialize() -> void:
	WorkerProfiles.neutral_stats = true   # random traits would change the timings
	_test_definitions()
	_test_generation()
	_test_pit_digs_both()
	_test_old_save()
	_test_digging_and_carrying_home()
	_test_labels_and_status()
	_test_full_loop_by_walking()
	await _test_map_view()


class World:
	var state: GameState
	var service: PathfindingService
	var system: WorkerSystem
	var pit: PlacedBuilding


## A 30x20 grass map with a pit of this type at (2, 2) (door tile (2, 4)).
func _make_world(type: BuildingDef) -> World:
	var world := World.new()
	world.state = GameState.new(MapData.new(30, 20))
	world.service = PathfindingService.new(world.state, _terrain)
	world.system = WorkerSystem.new(world.state, world.service)
	world.pit = world.state.add_building(type, Vector2i(2, 2))
	return world


func _worker_inside(world: World) -> Worker:
	var worker := world.system.spawn_worker_at(_unit, world.pit.entrance_cell())
	world.state.execute(AssignWorkerCommand.new(worker, world.pit))
	return worker


func _walk(worker: Worker, world: World) -> void:
	worker.tile = worker.route[-1]
	worker.on_route_finished(world.system.board, world.service)


func _tick_until(world: World, worker: Worker, state: Worker.State) -> bool:
	var passed := 0.0
	while worker.state != state and passed < 20.0:
		world.system.tick(0.25)
		passed += 0.25
	return worker.state == state


func _run(system: WorkerSystem, done: Callable, seconds: float) -> float:
	var passed := 0.0
	while not done.call() and passed < seconds:
		system.tick(0.05)
		system.move_workers(0.05)
		passed += 0.05
	return passed


func _test_definitions() -> void:
	var clay_tile := _terrain.find(MapData.Tile.CLAY)
	var sand_tile := _terrain.find(MapData.Tile.SAND)
	_check(clay_tile != null and clay_tile.walkable and clay_tile.deposit != null and clay_tile.deposit.yields == _clay, "clay patches are walkable and hold clay")
	_check(sand_tile != null and sand_tile.walkable and sand_tile.deposit != null and sand_tile.deposit.yields == _sand, "sand patches are walkable and hold sand")
	_check(clay_tile.deposit.depleted_tile == MapData.Tile.GRASS and clay_tile.deposit.work_label == "Digging", "a dug-out patch becomes grass")
	_check(_pit in _buildings.buildings, "the pit is in the building catalog")
	_check(_pit.cost.get(load("res://data/resources/wood.tres"), 0) == 30 and _pit.footprint == Vector2i(2, 2) and _pit.worker_slots == 2 and _pit.work_radius == 8, "30 wood, 2x2, 2 slots, radius 8")
	_check(_pit.required_profession != null and _pit.required_profession.id == &"digger" and _pit.required_profession in _professions.professions, "the pit needs diggers (in the catalog)")
	_check(_pit.output == _clay and _pit.extra_outputs == [_sand] and _pit.storage.get(_clay, 0) == 20 and _pit.storage.get(_sand, 0) == 20, "the pit gives out and stores clay and sand")
	_check(_storehouse.storage.get(_clay, 0) > 0 and _storehouse.storage.get(_sand, 0) > 0, "the storehouse stores clay and sand")
	var mining := _skills.find(&"mining")
	_check(_skills.for_profession(_pit.required_profession) == mining and _skills.for_profession(_quarry.required_profession) == mining, "diggers and stonecutters both train Mining")
	_check(_skills.for_profession(_professions.find(&"hauler")) != mining, "other professions don't")


func _test_generation() -> void:
	var settings: MapSettings = load("res://data/default_map_settings.tres")
	var map := MapGenerator.generate(settings)
	var clay := map.count(MapData.Tile.CLAY)
	var sand := map.count(MapData.Tile.SAND)
	print("  default map: %d clay, %d sand" % [clay, sand])
	_check(clay > 0 and sand > 0, "the default map has clay and sand")
	_check(MapGenerator.generate(settings).equals(map), "the same seed gives the same patches")
	var none := settings.duplicate() as MapSettings
	none.clay_threshold = 1.0
	none.sand_threshold = 1.0
	var plain := MapGenerator.generate(none)
	_check(plain.count(MapData.Tile.CLAY) == 0 and plain.count(MapData.Tile.SAND) == 0, "thresholds of 1 make no patches")
	var only_grass_changed := true
	for y in map.height:
		for x in map.width:
			var a := plain.get_tile(x, y)
			var b := map.get_tile(x, y)
			if a != b and not (a == MapData.Tile.GRASS and b in [MapData.Tile.CLAY, MapData.Tile.SAND]):
				only_grass_changed = false
	_check(only_grass_changed, "patches only replace plain grass (trees, stone, bushes and lakes never move)")
	var next := settings.duplicate() as MapSettings
	next.world_cell = settings.world_cell + Vector2i(1, 0)
	var left := MapGenerator.generate(settings)
	var right := MapGenerator.generate(next)
	var world := MapGenerator.generate_world(settings, [settings.world_cell, next.world_cell] as Array[Vector2i])
	var same := true
	for y in map.height:
		for x in map.width:
			if world.get_tile(x, y) != left.get_tile(x, y) or world.get_tile(map.width + x, y) != right.get_tile(x, y):
				same = false
	_check(same, "a merged world cell has the same patches as its own map (they line up across the border)")
	_check(MapGenerator.GENERATOR_VERSION >= 3, "the generator version was raised for the new patches")


func _test_pit_digs_both() -> void:
	var world := _make_world(_pit)
	world.state.set_tile(Vector2i(7, 6), MapData.Tile.STONE)
	var worker := _worker_inside(world)
	world.system.tick(2.0)
	_check(worker.state == Worker.State.AT_WORKPLACE and world.pit.status == "No clay or sand", "only stone around: No clay or sand")
	for near: int in [MapData.Tile.CLAY, MapData.Tile.SAND]:
		var far: int = MapData.Tile.SAND if near == MapData.Tile.CLAY else MapData.Tile.CLAY
		var both := _make_world(_pit)
		both.state.set_tile(Vector2i(6, 6), near)
		both.state.set_tile(Vector2i(9, 6), far)
		_check(both.system.workplaces.deposits_for(_clay).free_in_range(both.pit).size() + both.system.workplaces.deposits_for(_sand).free_in_range(both.pit).size() == 2, "both patches are inside the work area")
		var digger := _worker_inside(both)
		_tick_until(both, digger, Worker.State.TO_ROCK)
		_check(digger.rock_cell == Vector2i(6, 6), "it picks the nearer patch (tile %d)" % near)
	var full := _make_world(_pit)
	full.state.set_tile(Vector2i(6, 6), MapData.Tile.CLAY)
	full.state.set_tile(Vector2i(9, 6), MapData.Tile.SAND)
	full.pit.storage.add_produced(_clay, 20)
	var other := _worker_inside(full)
	_tick_until(full, other, Worker.State.TO_ROCK)
	_check(other.rock_cell == Vector2i(9, 6), "clay full: it digs the sand instead")


## Saves made before the merge have clay and sand pits: they load as pits, goods kept.
func _test_old_save() -> void:
	var ctx := SaveContext.new()
	ctx.building_catalog = _buildings
	ctx.resource_catalog = load("res://data/resource_catalog.tres")
	var state := GameState.new(MapData.new(30, 20))
	var data := [
		{"type": "clay_pit", "x": 2, "y": 2, "name": "Clay Pit 1", "storage": {"clay": 8}},
		{"type": "sand_pit", "x": 8, "y": 2, "name": "Sand Pit 1", "storage": {"sand": 5}},
	]
	var loaded := SaveBuildingSerializer.apply(data, state, ctx)
	_check(loaded[0] != null and loaded[1] != null and loaded[0].type == _pit and loaded[1].type == _pit, "old clay and sand pits load as pits")
	_check(loaded[0].storage.get_amount(_clay) == 8 and loaded[1].storage.get_amount(_sand) == 5, "their goods are kept")
	_check(loaded[0].display_name.begins_with("Pit") and loaded[0].display_name != loaded[1].display_name, "they get fresh Pit names")


func _test_digging_and_carrying_home() -> void:
	var world := _make_world(_pit)
	var patch := Vector2i(6, 6)
	world.state.set_tile(patch, MapData.Tile.SAND)
	var worker := _worker_inside(world)
	_check(_tick_until(world, worker, Worker.State.TO_ROCK), "the digger goes to the sand patch")
	_walk(worker, world)
	_check(worker.state == Worker.State.MINING, "beside it, it digs")
	world.system.tick(5.2)
	_check(world.state.map.get_tile(patch.x, patch.y) == MapData.Tile.GRASS, "the dug-out patch is grass")
	_check(worker.carried_resource == _sand and worker.carried_amount == 8 and worker.state == Worker.State.TO_WORKPLACE, "it carries 8 sand home")
	_walk(worker, world)
	_check(world.pit.storage.get_amount(_sand) == 8, "the sand is in the pit")
	var mining := _skills.find(&"mining")
	_check(worker.skills.xp_of(mining) > 0.0, "digging trains Mining")


func _test_labels_and_status() -> void:
	var world := _make_world(_pit)
	var worker := _worker_inside(world)
	world.system.tick(2.0)
	_check(world.pit.status == "No clay or sand", "no patch: the pit says No clay or sand")
	world.state.set_tile(Vector2i(6, 6), MapData.Tile.CLAY)
	_tick_until(world, worker, Worker.State.TO_ROCK)
	_check(worker.state_text() == "Going to clay", "the label says Going to clay")
	_walk(worker, world)
	_check(worker.state_text() == "Digging", "the label says Digging")


func _test_full_loop_by_walking() -> void:
	var world := _make_world(_pit)
	world.state.add_building(_storehouse, Vector2i(14, 2))
	world.state.set_tile(Vector2i(6, 6), MapData.Tile.CLAY)
	for cell: Vector2i in [Vector2i(7, 6), Vector2i(8, 6), Vector2i(9, 6)]:
		world.state.set_tile(cell, MapData.Tile.SAND)
	world.state.set_tile(Vector2i(6, 7), MapData.Tile.CLAY)
	var digger := world.system.spawn_worker_at(_unit, Vector2i(14, 10))
	world.state.execute(AssignWorkerCommand.new(digger, world.pit))
	world.system.spawn_worker_at(_unit, Vector2i(15, 10))   # a hauler
	var done := func() -> bool: return world.state.stockpile.total(_clay) >= 8 and world.state.stockpile.total(_sand) >= 8
	var seconds := _run(world.system, done, 600.0)
	_check(done.call(), "clay and sand were dug, carried home and hauled to the storehouse (%.0f s)" % seconds)


func _test_map_view() -> void:
	var main: Node = (load("res://scenes/Main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await process_frame
	main.set_process(false)
	var state: GameState = main.get("game_state")
	var view: MapView = main.get_node("MapView")
	var found := Vector2i(-1, -1)
	for y in state.map.height:
		for x in state.map.width:
			if found.x < 0 and state.map.get_tile(x, y) == MapData.Tile.CLAY:
				found = Vector2i(x, y)
	_check(found.x >= 0 and view.shows_patch(found), "a clay patch is drawn")
	state.set_tile(found, MapData.Tile.GRASS)
	_check(not view.shows_patch(found), "a dug-out patch is no longer drawn")
	main.queue_free()
	await process_frame
	_finish()


func _finish() -> void:
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _check(condition: bool, label: String) -> void:
	print(("PASS: " if condition else "FAIL: ") + label)
	if not condition:
		_failures += 1

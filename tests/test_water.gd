extends SceneTree
## Water: ice fishing and thin ice, the pit turned fish pond, the ferry, the watermill and windmill.

var _failed := 0


func _init() -> void:
	WorkerProfiles.neutral_stats = true
	var rules: GameRulesDef = load("res://data/game_rules.tres").duplicate()
	rules.life = rules.life.duplicate()
	var wilds: WildsDef = rules.life.wilds.duplicate()
	rules.life.wilds = wilds
	var map := MapData.new(32, 32)
	var state := StateFactory.with_goods(map, {load("res://data/resources/wood.tres"): 500, load("res://data/resources/stone.tres"): 500})
	state.rules = rules
	state.clock = GameClock.new(load("res://data/game_clock.tres"))
	var paths := PathfindingService.new(state, load("res://data/terrain_catalog.tres"))
	var system := WorkerSystem.new(state, paths)
	var unit: UnitDef = load("res://data/units/worker.tres")
	var rng := RandomNumberGenerator.new()
	rng.seed = 1

	# Ferry: on water only, cheap, walkable and slow.
	var ferry: RoadDef = load("res://data/road_catalog.tres").find(&"ferry")
	var water := Vector2i(20, 2)
	state.set_tile(water, MapData.Tile.WATER)
	_check(not state.can_place_road(Vector2i(21, 2), ferry), "no ferry on land")
	_check(state.execute(PlaceRoadCommand.new(ferry, water)), "a ferry crosses water")
	_check(paths.is_walkable(water) and paths.speed_factor(water) == 0.5, "walkable and slow")

	# Ice fishing: a smaller catch in winter.
	state.set_tile(Vector2i(4, 2), MapData.Tile.WATER)
	var hut := state.add_building(load("res://data/buildings/fisher_hut.tres"), Vector2i(4, 4))
	var fisher := system.spawn_worker_at(unit, hut.entrance_cell())
	state.execute(AssignWorkerCommand.new(fisher, hut))
	state.clock.seasons.start_in(&"winter")
	_run(system, fisher, hut, 16.0)
	var fish := hut.type.output
	_check(hut.storage.available_to_take(fish) == 2, "ice catch is 2 (%d)" % hut.storage.available_to_take(fish))
	_check(hut.status == "Ice fishing", "says so (%s)" % hut.status)

	# Thin ice: the fish in the hut are lost, the fisher isn't.
	wilds.thin_ice_chance = 1.0
	var lines := Wilds.on_new_day(state, rules.life, rng)
	_check(hut.storage.available_to_take(fish) == 0 and lines.any(func(line: String) -> bool: return line.begins_with("The ice cracked")), "the ice cracks (%s)" % str(lines))
	state.clock.seasons.start_in(&"summer")
	_run(system, fisher, hut, 16.0)
	_check(hut.storage.available_to_take(fish) == 3 and hut.status == "", "open water again (%d)" % hut.storage.available_to_take(fish))
	Wilds.on_new_day(state, rules.life, rng)
	_check(hut.storage.available_to_take(fish) == 3, "no thin ice in summer")

	# A pit becomes a fish pond once its area is dug out.
	for research in state.research.catalog.researches if state.research.catalog != null else []:
		state.research.done.append(research.id)
	var pit := state.add_building(load("res://data/buildings/pit.tres"), Vector2i(14, 14))
	var clay := Vector2i(18, 14)
	state.set_tile(clay, MapData.Tile.CLAY)
	_check(not state.can_upgrade(pit), "not while clay is left")
	state.set_tile(clay, MapData.Tile.GRASS)
	var upgrade := UpgradeBuildingCommand.new(Vector2i(14, 14))
	_check(state.execute(upgrade), "dug out: the pond can be made")
	state.finish_construction(upgrade.site)
	_check(pit.type.id == &"fish_pond", "it is a pond")
	var keeper := system.spawn_worker_at(unit, pit.entrance_cell())
	state.execute(AssignWorkerCommand.new(keeper, pit))
	_run(system, keeper, pit, 21.0)
	_check(pit.storage.available_to_take(fish) == 2, "the pond gives fish (%d)" % pit.storage.available_to_take(fish))
	state.clock.seasons.start_in(&"winter")
	_run(system, keeper, pit, 21.0)
	_check(pit.storage.available_to_take(fish) == 2 and pit.status == "Pond frozen", "it freezes (%s)" % pit.status)

	# Watermill: by water, stops in winter. Windmill: faster in wind.
	var watermill: BuildingDef = load("res://data/buildings/watermill.tres")
	var windmill: BuildingDef = load("res://data/buildings/windmill.tres")
	_check(not state.can_place(watermill, Vector2i(26, 26)), "no watermill far from water")
	_check(state.can_place(watermill, Vector2i(21, 3)), "a watermill by the water")
	_check(windmill.wind_driven and watermill.rests_in_season(state.clock.season()), "wheel frozen")
	var storm: WeatherDef = load("res://data/weather/storm.tres")
	_check(storm.wind == 2.0, "storms are windy")
	var calm := WeatherCatalog.new()
	calm.weathers = [storm]
	rules.weather = calm
	var mill := state.add_building(windmill, Vector2i(24, 24))
	var wheat: ResourceDef = load("res://data/resources/wheat.tres")
	mill.storage.add_produced(wheat, 5)
	var miller := system.spawn_worker_at(unit, mill.entrance_cell())
	state.execute(AssignWorkerCommand.new(miller, mill))
	_run(system, miller, mill, 9.0)
	_check(mill.storage.available_to_take(mill.type.output) == 2, "double speed in a storm (%d)" % mill.storage.available_to_take(mill.type.output))

	print("PASS" if _failed == 0 else "FAILED %d" % _failed)
	quit(_failed)


## Lets the worker walk in, then ticks production for `seconds`.
func _run(system: WorkerSystem, worker: Worker, building: PlacedBuilding, seconds: float) -> void:
	for i in 200:
		if system.workers_inside(building).has(worker):
			break
		system.move_workers(0.25)
	system.production.tick(seconds)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failed += 1
		printerr("FAIL: ", what)

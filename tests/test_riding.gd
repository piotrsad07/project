extends SceneTree
## Stables: a settler told to ride moves faster on a fed horse, trains Riding, walks when the
## horse is hungry, keeps the horse through a save, and gives it back when it or the stable goes.

var _failed := 0


func _init() -> void:
	WorkerProfiles.neutral_stats = true
	var stable_def: BuildingDef = load("res://data/buildings/stable.tres")
	var state := GameState.new(MapData.new(24, 24))
	var system := WorkerSystem.new(state, PathfindingService.new(state, load("res://data/terrain_catalog.tres")))
	var stable := state.add_building(stable_def, Vector2i(4, 4))
	var unit: UnitDef = load("res://data/units/worker.tres")
	var first := system.spawn_worker_at(unit, Vector2i(8, 12))
	var second := system.spawn_worker_at(unit, Vector2i(10, 12))
	var third := system.spawn_worker_at(unit, Vector2i(12, 12))
	var on_foot := first.walker.speed
	_check(state.execute(RideHorseCommand.new(first, stable)), "a settler takes a horse")
	_check(is_equal_approx(first.walker.speed, on_foot * 1.6), "and moves 1.6 times faster (%f)" % first.walker.speed)
	_check(not state.execute(RideHorseCommand.new(first, stable)), "not twice")
	_check(state.execute(RideHorseCommand.new(second, stable)), "a second rider")
	_check(not state.execute(RideHorseCommand.new(third, stable)), "two horses, two riders")

	var riding: SkillDef = load("res://data/skills/riding.tres")
	var path: Array[Vector2i] = [Vector2i(8, 12), Vector2i(8, 20)]
	first.route = path
	first.route_changed.emit()
	for i in 10:
		WorkerWalk.walk(first, 0.1)
	_check(first.skills.to_dictionary().get("riding", 0.0) > 0.0, "riding trains the skill")
	first.skills.load_dictionary({"riding": riding.xp_per_level * 50})
	first.refresh_move_speed()
	_check(first.walker.speed > on_foot * 1.6, "a skilled rider is faster")

	stable.herd.hungry_days = 1
	system.herds.tick(0.1)
	_check(is_equal_approx(second.walker.speed, on_foot), "a hungry horse is not ridden")
	stable.herd.hungry_days = 0
	system.herds.tick(0.1)
	_check(second.walker.speed > on_foot, "fed again")

	var store := state.add_building(load("res://data/buildings/storehouse.tres"), Vector2i(12, 4))
	store.storage.deposit(load("res://data/resources/wheat.tres"), 40)
	system.plan_jobs()
	_check(not system.board.open_jobs().is_empty(), "horses get feed without a herder")

	stable.herd.count = 1
	system.herds.tick(0.1)
	_check(stable.herd.riders.size() == 1 and (first.mount == null) != (second.mount == null), "a horse dies, one rider walks")
	var rider := first if first.mount != null else second
	system.remove_worker(rider)
	_check(stable.herd.riders.is_empty(), "a dead settler frees the horse")

	var panel := SettlerPanel.new()
	root.add_child(panel)
	panel.setup(state, system)
	panel.show_worker(third)
	_check(panel.horse_choice_texts().size() == 2, "the panel offers the stable (%s)" % str(panel.horse_choice_texts()))
	panel.choose_horse(1)
	_check(third.mount == stable, "picking it mounts")
	panel.choose_horse(0)
	_check(third.mount == null, "picking On foot dismounts")
	state.execute(RideHorseCommand.new(third, stable))
	_check(state.execute(DismountCommand.new(third)) and third.walker.speed == on_foot, "dismount")
	state.execute(RideHorseCommand.new(third, stable))
	var ctx := SaveContext.new()
	ctx.building_catalog = load("res://data/building_catalog.tres")
	ctx.resource_catalog = load("res://data/resource_catalog.tres")
	ctx.road_catalog = load("res://data/road_catalog.tres")
	ctx.unit_catalog = load("res://data/unit_catalog.tres")
	ctx.terrain_catalog = load("res://data/terrain_catalog.tres")
	ctx.path_wear_def = load("res://data/path_wear.tres")
	ctx.game_rules = load("res://data/game_rules.tres")
	ctx.clock_def = load("res://data/game_clock.tres")
	ctx.hunger_def = load("res://data/hunger.tres")
	ctx.crop_catalog = load("res://data/crop_catalog.tres")
	var session := GameSession.new()
	session.settings = (load("res://data/default_map_settings.tres") as MapSettings).duplicate()
	session.settings.width = 24
	session.settings.height = 24
	session.state = state
	session.worker_system = system
	session.pathfinding = PathfindingService.new(state, ctx.terrain_catalog)
	session.path_wear = PathWearSystem.new(state, session.pathfinding, ctx.path_wear_def)
	state.clock = GameClock.new(ctx.clock_def)
	var yard := state.add_building(stable_def, Vector2i(16, 16))
	stable.herd.count = 2
	_check(state.execute(RideHorseCommand.new(second, stable)), "a second horse gets a rider")
	var text := JSON.stringify(SaveLoadService.to_dictionary(session, ctx))
	var loaded := SaveLoadService.from_dictionary(JSON.parse_string(text), ctx)
	var riders: Array = loaded.worker_system.workers.filter(func(w: Worker) -> bool: return w.mount != null)
	_check(not riders.is_empty() and riders.all(func(w: Worker) -> bool: return w.mount.type.id == &"stable"), "riders survive saving (%d)" % riders.size())
	state.remove_building(yard)
	state.remove_building(stable)
	_check(third.mount == null and is_equal_approx(third.walker.speed, on_foot), "no stable, no horse")
	print("FAILED: %d" % _failed if _failed > 0 else "test_riding PASSED")
	quit(1 if _failed > 0 else 0)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failed += 1
		print("FAIL: " + what)

extends SceneTree
## The wilds: hard winters burn more fuel and are foretold, wolves take from unguarded pens, the
## autumn hunt fills the lodge once a year and the game roams with the seasons.

var _failed := 0


func _init() -> void:
	WorkerProfiles.neutral_stats = true
	var rules: GameRulesDef = load("res://data/game_rules.tres").duplicate()
	rules.life = rules.life.duplicate()
	var life: LifeDef = rules.life
	var wilds: WildsDef = life.wilds.duplicate()
	life.wilds = wilds
	var state := GameState.new(MapData.new(32, 32))
	state.rules = rules
	state.clock = GameClock.new(load("res://data/game_clock.tres"))
	var system := WorkerSystem.new(state, PathfindingService.new(state, load("res://data/terrain_catalog.tres")))
	var rng := RandomNumberGenerator.new()
	rng.seed = 1

	_check(not Wilds.is_hard_winter(wilds, 1), "the first winter is never hard")
	wilds.hard_winter_percent = 100
	_check(Wilds.is_hard_winter(wilds, 2), "a later one can be")
	wilds.first_hard_year = 1

	state.clock.seasons.start_in(&"spring")
	_check(Wilds.heat_scale(state) == 1.0, "no extra fuel in spring")
	state.clock.seasons.start_in(&"autumn")
	_check(Wilds.heat_scale(state) == wilds.hard_heat_multiplier, "stock up in autumn")
	var lines := Wilds.on_new_day(state, life, rng)
	_check(lines.has(wilds.signs[0]), "autumn brings the first sign (%s)" % str(lines))

	var coop: BuildingDef = load("res://data/buildings/sheep_pen.tres")
	var pen := state.add_building(coop, Vector2i(4, 4))
	pen.herd.count = 4
	state.clock.seasons.start_in(&"winter")
	wilds.wolf_chance = 1.0
	Wilds.on_new_day(state, life, rng)
	_check(pen.herd.count == 3, "wolves take a sheep (%d)" % pen.herd.count)
	var tower := state.add_building(load("res://data/buildings/watchtower.tres"), Vector2i(9, 4))
	Wilds.on_new_day(state, life, rng)
	_check(pen.herd.count == 3, "a watchtower keeps them off")
	state.remove_building(tower)
	pen.herd.count = wilds.wolves_leave
	Wilds.on_new_day(state, life, rng)
	_check(pen.herd.count == wilds.wolves_leave, "enough are left to breed")

	var lodge := state.add_building(load("res://data/buildings/hunter_lodge.tres"), Vector2i(16, 16))
	Wildlife.populate(state, 10, rng)
	_check(not state.execute(AutumnHuntCommand.new(lodge)), "no hunt in winter")
	state.clock.seasons.start_in(&"autumn")
	_check(not state.execute(AutumnHuntCommand.new(lodge)), "no hunt without a hunter")
	var worker := system.spawn_worker_at(load("res://data/units/worker.tres"), Vector2i(8, 12))
	state.execute(AssignWorkerCommand.new(worker, lodge))
	state.life.dogs = 0
	_check(state.execute(AutumnHuntCommand.new(lodge)), "the hunt is called")
	_check(state.life.animals.size() == 4, "six animals taken (%d left)" % state.life.animals.size())
	_check(lodge.storage.available_to_take(lodge.type.output) == 6 * wilds.meat_per_animal, "their meat is in the lodge")
	_check(not state.execute(AutumnHuntCommand.new(lodge)), "only once a year")
	var saved := VillageLifeState.new()
	saved.read(JSON.parse_string(JSON.stringify(state.life.to_dictionary())))
	_check(saved.last_hunt_year == state.life.last_hunt_year, "the hunt year is saved")

	wilds.drift_chance = 1.0
	state.map.set_tile(2, 25, MapData.Tile.TREE)
	state.life.animals = [Vector2i(8, 25)] as Array[Vector2i]
	Wildlife.wander(state, rng, wilds)
	_check(state.life.animals[0] == Vector2i(7, 25), "autumn game steps towards the woods (%s)" % state.life.animals[0])

	state.clock.seasons.start_in(&"winter")
	life.animal_breed_chance = 1.0
	Wildlife.breed(state, life, rng)
	_check(state.life.animals.size() == 1, "no young in winter")
	state.clock.seasons.start_in(&"spring")
	Wilds.on_new_day(state, life, rng)
	_check(state.life.animals.size() == 2, "newcomers arrive in spring")

	print("PASS" if _failed == 0 else "FAILED %d" % _failed)
	quit(_failed)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failed += 1
		printerr("FAIL: ", what)

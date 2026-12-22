extends "res://tests/sweep_base.gd"
## Overnight sweep. There is no combat yet; this covers the nearest things that exist: number
## clamping, effects running out, and death of old age happening exactly once.

var _deaths: int = 0
var _removed: int = 0


func _run() -> void:
	test("effects_expire_once", _effects)
	test("unsupported_effects_are_refused", _bad_effects)
	test("hunger_stays_in_range", _hunger)
	test("clock_ignores_negative_time", _clock)
	test("old_age_death_happens_once", _death)


func _effects() -> void:
	var effects := VillageEffects.new()
	var changes := [0]
	effects.changed.connect(func() -> void: changes[0] += 1)
	effects.add(&"a", Stats.WORK_SPEED, 0.2, 10.0)
	effects.add(&"a", Stats.WORK_SPEED, 0.1, 10.0)
	check(is_equal_approx(effects.bonus(Stats.WORK_SPEED), 0.1), "same id stacked")
	effects.expire(9.999)
	check(effects.has(&"a"), "ended early")
	changes[0] = 0
	effects.expire(10.0)
	effects.expire(10.0)
	effects.expire(11.0)
	check(not effects.has(&"a") and changes[0] == 1, "changed sent %d times" % changes[0])
	check(effects.bonus(Stats.WORK_SPEED) == 0.0, "bonus left over")


func _bad_effects() -> void:
	var effects := VillageEffects.new()
	check(not effects.add(&"", Stats.WORK_SPEED, 1.0, 1.0), "empty id")
	check(not effects.add(&"x", &"nonsense", 1.0, 1.0), "unknown stat")


func _hunger() -> void:
	var def: HungerDef = load("res://data/hunger.tres")
	var system := HungerSystem.new(def, 10.0)
	var worker := Worker.new(load("res://data/units/worker.tres"), null, Vector2i.ZERO)
	worker.hunger = def.max_hunger
	worker.hunger_def = def
	var workers: Array[Worker] = [worker]
	system.tick(workers, -100.0)
	check(worker.hunger == def.max_hunger, "negative time changed hunger")
	system.tick(workers, 1e12)
	check(worker.hunger == 0.0 and is_finite(worker.hunger), "hunger %s" % worker.hunger)


func _clock() -> void:
	var clock := GameClock.new(load("res://data/game_clock.tres"))
	var before := clock.total_hours
	check(clock.advance(-5.0) == 0.0 and clock.total_hours == before, "time went back")


func _death() -> void:
	var rules := (load("res://data/game_rules.tres") as GameRulesDef).duplicate() as GameRulesDef
	rules.life = rules.life.duplicate()
	rules.life.old_age = 70
	rules.life.old_age_death_chance = 1.0
	var state := GameState.new(MapData.new(30, 30))
	state.rules = rules
	state.clock = GameClock.new(load("res://data/game_clock.tres"))
	var pathfinding := PathfindingService.new(state, load("res://data/terrain_catalog.tres"))
	var system := WorkerSystem.new(state, pathfinding)
	var unit: UnitDef = load("res://data/units/worker.tres")
	for i in 3:
		system.add_restored_worker(unit, "Old %d" % i, Vector2i(5 + i, 5), null).age = 80
	system.add_restored_worker(unit, "Young", Vector2i(9, 5), null).age = 30
	system.life.died.connect(func(_w: Worker, _line: String) -> void: _deaths += 1)
	system.worker_removed.connect(func(_w: Worker) -> void: _removed += 1)
	system.life.tick(1.0)
	for day in 3:
		state.clock.total_hours += state.clock.def.hours_per_day
		system.life.tick(1.0)
	check(_deaths == 3 and _removed == 3, "died %d, removed %d" % [_deaths, _removed])
	check(system.workers.size() == 1 and state.life.memorials.size() == 3, "left %d, memorials %d" % [system.workers.size(), state.life.memorials.size()])

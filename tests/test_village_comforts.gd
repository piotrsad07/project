extends SceneTree
## The bathhouse, the night watch and lamps, the loyal dog, fears and a life owed.

var _failed := 0


func _init() -> void:
	WorkerProfiles.neutral_stats = true
	var rules: GameRulesDef = load("res://data/game_rules.tres").duplicate()
	rules.life = rules.life.duplicate()
	var life: LifeDef = rules.life
	life.wilds = life.wilds.duplicate()
	life.bath_chance = 1.0
	var state := GameState.new(MapData.new(32, 32))
	state.rules = rules
	state.clock = GameClock.new(load("res://data/game_clock.tres"))
	state.clock.seasons.start_in(&"winter")
	var service := PathfindingService.new(state, load("res://data/terrain_catalog.tres"))
	var system := WorkerSystem.new(state, service)
	system.set_routine_def(load("res://data/daily_routine.tres"))
	var routine := system.routine
	var unit: UnitDef = load("res://data/units/worker.tres")
	var wood: ResourceDef = life.bath_fuel

	StateFactory.add_virtual_warehouse(state, {wood: 10, rules.candles.resource: 5} as Dictionary[ResourceDef, int])
	var bath := state.add_building(load("res://data/buildings/bathhouse.tres"), Vector2i(8, 8))
	var worker := system.spawn_worker_at(unit, Vector2i(9, 12))
	var other := system.spawn_worker_at(unit, Vector2i(10, 12))

	# Bathhouse.
	state.clock.total_hours = 21.0
	routine.def = routine.def.duplicate()
	routine.def.tavern_chance = 0.0
	var bathing := routine.off_duty_task(worker)
	_check(bathing is PastimeTask and (bathing as PastimeTask).kind == PastimeTask.Kind.BATHE, "an evening bath")
	var before := state.stockpile.total(wood)
	worker.begin(bathing)
	TestHelpers.run_until(system, func() -> bool: return state.life.bathed.has(worker.settler_id), 20.0)
	_check(state.stockpile.total(wood) == before - 1, "one bath burns one wood")
	_check(worker.moments.any(func(m: Dictionary) -> bool: return m["text"] == "A hot bath"), "and cheers")
	var illness := IllnessSystem.new(load("res://data/illness.tres"), state, system)
	_check(illness.risk_for(worker) < illness.risk_for(other), "the bathed fall ill less")
	state.remove_building(bath)
	worker.finish_task()

	# Night watch and lamps.
	var tower := state.add_building(load("res://data/buildings/watchtower.tres"), Vector2i(14, 8))
	var watch: PastimeTask = null
	var watcher: Worker = null
	for candidate: Worker in [worker, other]:
		var task := routine.off_duty_task(candidate) as PastimeTask
		if task != null and task.kind == PastimeTask.Kind.WATCH:
			_check(watcher == null, "only one stands at a tower")
			watcher = candidate
			watch = task
	_check(watcher != null, "somebody takes the watch")
	watcher.begin(watch)
	TestHelpers.run_until(system, func() -> bool: return routine.watch_posted(), 20.0)
	_check(routine.watch_posted(), "the watch is posted")
	state.clock.total_hours = 25.0
	system.tick(0.1)
	_check(watcher.task == watch, "the watch lasts past midnight")
	var chance := system.fire.daily_chance()
	life.watch_fire_multiplier = 1.0
	_check(system.fire.daily_chance() > chance, "fires are rarer with a watch")
	state.clock.total_hours = 31.0
	watcher.tick_task(0.1)
	_check(watcher.task != watch, "the watch ends when work starts")
	var pen := state.add_building(load("res://data/buildings/sheep_pen.tres"), Vector2i(26, 8))
	pen.herd.count = 4
	var shepherd := system.spawn_worker_at(unit, Vector2i(22, 12))
	state.execute(AssignWorkerCommand.new(shepherd, pen))
	life.wilds.wolf_chance = 1.0
	var rng := RandomNumberGenerator.new()
	Wilds.on_new_day(state, life, rng, true)
	_check(pen.herd.count == 4, "the watch reaches further than an empty tower")
	Wilds.on_new_day(state, life, rng, false)
	_check(pen.herd.count == 3, "without it the wolves get through")
	_check(state.life.fear_of(shepherd.settler_id) == "wolves", "and the shepherd is afraid")
	var lamp := state.add_building(load("res://data/buildings/lamp_post.tres"), Vector2i(18, 18))
	system.candles.light_houses()
	_check(system.candles.has_light(lamp), "a lamp burns a candle in winter")

	# Dog, fears and happiness.
	state.life.dogs = 1
	system.hearts.on_new_day()
	_check(state.life.dog_friend != 0, "the dog picks someone")
	var friend := system.worker_by_id(state.life.dog_friend)
	system.happiness.refresh()
	_check(_has(friend, "A loyal dog at their side"), "who is happier for it")
	_check(_has(shepherd, "Afraid of wolves"), "a fright shows")
	state.life.frighten(other.settler_id, "fire", 99)
	_check(not system.fire.can_fight(other), "afraid of fire: no bucket")
	state.life.frighten(shepherd.settler_id, "wolves", state.clock.day())
	system.hearts.on_new_day()
	_check(state.life.fear_of(shepherd.settler_id) == "", "time heals")

	# A life owed.
	var hut := state.add_building(load("res://data/buildings/healers_hut.tres"), Vector2i(20, 20))
	state.execute(AssignWorkerCommand.new(other, hut))
	hut.storage.deposit(illness.def.remedy, 10)
	illness.make_ill(worker)
	worker.untreated_days = illness.def.grave_after_days
	illness.on_new_day()
	_check(state.life.debts.get(worker.settler_id, 0) == other.settler_id, "the saved owe the healer")
	worker.ill_days = 0
	state.execute(UnassignWorkerCommand.new(other))
	illness.def = illness.def.duplicate()
	illness.def.daily_chance = 0.0
	illness.make_ill(other)
	var left := other.ill_days
	illness.on_new_day()
	_check(state.life.debts.is_empty() and other.ill_days < left - 1, "and repay it when the healer is ill")

	# Saved and read back.
	state.life.debts[5] = 6
	var copy := VillageLifeState.new()
	copy.read(JSON.parse_string(JSON.stringify(state.life.to_dictionary())))
	_check(copy.debts == state.life.debts and copy.bathed == state.life.bathed \
			and copy.fears == state.life.fears and copy.dog_friend == state.life.dog_friend, "saved and loaded")
	_check(SaveValidator.is_well_formed({"life": JSON.parse_string(JSON.stringify(state.life.to_dictionary()))}), "and valid")

	print("test_village_comforts: %s" % ("PASS" if _failed == 0 else "FAIL"))
	quit(_failed)


func _has(worker: Worker, text: String) -> bool:
	return worker.happiness_reasons.any(func(reason: HappinessReason) -> bool: return reason.text == text)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failed += 1
		print("FAILED: ", what)

extends SceneTree
## Heroes: who can come, no village jobs, advisor bonuses, the Captain's reach and saving.
## Run from the project folder:
##   bash .claude/scripts/godot_locked.sh --headless -s res://tests/test_heroes.gd

var _failures: int = 0
var _unit: UnitDef = load("res://data/units/worker.tres")


func _initialize() -> void:
	WorkerProfiles.neutral_stats = true
	var settings := load("res://data/default_map_settings.tres").duplicate() as MapSettings
	var state := GameState.new(MapGenerator.generate(settings))
	state.rules = load("res://data/game_rules.tres")
	state.clock = GameClock.new(load("res://data/game_clock.tres"))
	state.map_settings = settings
	var paths := PathfindingService.new(state, load("res://data/terrain_catalog.tres"))
	var system := WorkerSystem.new(state, paths)
	var stories := LifeStories.new(state, system, null, _unit)
	var heroes := stories.heroes
	var middle := state.map.rect().get_center()
	var house_def: BuildingDef = load("res://data/buildings/house.tres")
	var house := state.add_building(house_def, state.find_building_spot(house_def, middle), 0)
	var captain := HeroesDef.find(&"captain")
	var steward := HeroesDef.find(&"steward")

	_check(not heroes.can_come(captain), "no Captain without a barracks")
	var barracks_def: BuildingDef = load("res://data/buildings/barracks.tres")
	var barracks := state.add_building(barracks_def, state.find_building_spot(barracks_def, middle), 0)
	_check(heroes.can_come(captain), "a Captain may come with a free barracks")
	_check(not heroes.can_come(steward), "no advisor without the Hall")
	_check(heroes.offer(captain), "a Captain waits at a door")
	var person := state.stranger.person
	_check(person.hero == &"captain" and person.weapon == captain.weapon, "with their sword")
	_check(not state.village_orders.is_promising(person), "never welcomed by rule")
	_check(state.execute(WelcomeStrangerCommand.new(system)), "welcomed")
	_check(not person.can_work_as(load("res://data/professions/guard.tres")), "takes no job")
	_check(not person.can_help(), "does no helping work")
	_check(not BrowseOrder.is_idle(person), "is not counted as idle")
	_check(not heroes.can_come(captain), "one Captain per barracks")
	_test_guards(state, system, barracks, middle)

	var hall_def: BuildingDef = load("res://data/buildings/great_hall.tres")
	var hall := state.add_building(hall_def, state.find_building_spot(hall_def, middle), 0)
	_check(heroes.can_come(steward), "advisors come once the Hall stands")
	heroes.offer(steward)
	state.execute(WelcomeStrangerCommand.new(system))
	heroes.refresh_bonuses()
	_check(is_equal_approx(state.effects.bonus(Stats.HUNGER_DRAIN), -0.15), "the Steward slows hunger")

	var data: Dictionary = SaveStoriesSerializer.write(stories, state)
	_check(SaveWorkerSerializer._write_worker(person, state)["hero"] == "captain", "the hero is saved")
	var def: CombatDef = load("res://data/combat.tres")
	var fighter := Combatant.for_worker(person, def)
	_check(fighter.lead == captain, "the Captain leads in a fight")

	system.remove_worker(person)
	data = SaveStoriesSerializer.write(stories, state)
	_check(data["heroes"].has("captain"), "the day they were lost is saved")
	_check(not heroes.can_come(captain), "a new one waits a year")
	state.clock.total_hours += heroes.def.return_days * state.clock.def.hours_per_day
	_check(heroes.can_come(captain), "and may come after it")
	_check(house != null and hall != null, "buildings placed")

	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


## Two guards: one by day, one by night; the day one mans the watchtower.
func _test_guards(state: GameState, system: WorkerSystem, barracks: PlacedBuilding, middle: Vector2i) -> void:
	var tower_def: BuildingDef = load("res://data/buildings/watchtower.tres")
	var tower := state.add_building(tower_def, state.find_building_spot(tower_def, middle), 0)
	var day: Worker = system.spawn_worker_at(_unit, barracks.entrance_cell())
	var night: Worker = system.spawn_worker_at(_unit, barracks.entrance_cell())
	for worker: Worker in [day, night]:
		worker.age = 25
		_check(state.execute(AssignWorkerCommand.new(worker, barracks)), "a guard is assigned")
	var guards := system.guards
	_check(guards.role(day) == GuardSystem.Role.TOWER, "the day guard takes the tower")
	_check(guards.role(night) == GuardSystem.Role.REST, "the night guard sleeps by day")
	_check(guards.covers_tower(tower), "the tower needs no ordinary watcher")
	_check(guards.keep(day) and day.task is GuardTask, "the guard goes on watch")
	for i in 3000:
		system.move_workers(0.1)
		if guards.tower_manned():
			break
	_check(guards.tower_manned(), "and mans the tower")
	_check(not state.can_place(barracks.type, state.find_building_spot(barracks.type, middle), 0)
			or state.buildings.filter(func(b: PlacedBuilding) -> bool: return b.type.is_barracks).size() < 2,
			"never more than two barracks")
	system.remove_worker(day)
	var walker: Worker = system.spawn_worker_at(_unit, barracks.entrance_cell())
	walker.age = 25
	state.execute(AssignWorkerCommand.new(walker, barracks))
	state.remove_building(tower)
	_check(guards.route().size() > 1, "a round is made about the village")
	var on_day := walker if not guards.on_night_shift(walker) else night
	state.clock.total_hours += 1.0
	_check(guards.role(on_day) == GuardSystem.Role.PATROL, "with no tower, the day guard patrols")
	_check(guards.keep(on_day) and guards.on_watch(), "and is on watch")
	var seen: Dictionary = {}
	for i in 2000:
		system.move_workers(0.1)
		seen[on_day.tile] = true
	_check(seen.size() > 10 and on_day.task is GuardTask, "the patrol keeps walking")
	system.remove_worker(walker)
	system.remove_worker(night)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		printerr("FAIL: " + what)

extends SceneTree
## Passions, skill curves, perks, general skills, trait stat changes, blocked jobs and fading.
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_skill_stats.gd

var _failures: int = 0
var _unit: UnitDef = load("res://data/units/worker.tres")
var _skills: SkillCatalog = load("res://data/skill_catalog.tres")
var _passions: PassionCatalog = load("res://data/passion_catalog.tres")
var _traits: TraitCatalog = load("res://data/trait_catalog.tres")
var _rules: GameRulesDef = load("res://data/game_rules.tres")
var _terrain: TerrainCatalog = load("res://data/terrain_catalog.tres")
var _woodcutter: BuildingDef = load("res://data/buildings/woodcutter.tres")


func _initialize() -> void:
	_test_passion_data()
	_test_passion_cap_and_speed()
	_test_passion_rolls()
	_test_passion_save()
	_test_perks_and_curves()
	_test_general_skills()
	_test_walking_trains_agility()
	_test_traits()
	_test_blocked_job()
	_test_fading()
	_test_hunger_drain_and_fade_in_system()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _worker() -> Worker:
	var state := GameState.new(MapData.new(30, 20))
	var system := WorkerSystem.new(state, PathfindingService.new(state, _terrain))
	var worker := system.spawn_worker_at(_unit, Vector2i(10, 10))
	worker.traits.clear()
	worker.skills.passions.clear()
	return worker


func _test_passion_data() -> void:
	_check(_unit.passions == _passions, "the worker unit uses the passion catalog")
	_check(_passions.none.level_cap == 100 and is_equal_approx(_passions.none.xp_multiplier, 1.0), "no passion: cap 100, 1x")
	_check(_passions.find(&"interested").level_cap == 125 and is_equal_approx(_passions.find(&"interested").xp_multiplier, 1.5), "interested: cap 125, 1.5x")
	_check(_passions.find(&"burning").level_cap == 150 and is_equal_approx(_passions.find(&"burning").xp_multiplier, 2.0), "burning: cap 150, 2x")
	_check(_passions.find(&"none") == _passions.none and _passions.find(&"nope") == null, "find() also finds none; unknown ids give null")
	_check(_rules.passion_limit == 3, "the passion limit is 3 (GameRulesDef)")


func _test_passion_cap_and_speed() -> void:
	var woodcutting := _skills.find(&"woodcutting")
	var worker := _worker()
	_check(worker.skills.cap(woodcutting) == 100, "without a passion the cap is 100")
	worker.skills.add_xp(woodcutting, 10.0)
	_check(is_equal_approx(worker.skills.xp_of(woodcutting), 10.0), "no passion: 10 s of work = 10 xp")
	worker.skills.passions[woodcutting.id] = _passions.find(&"burning")
	worker.skills.add_xp(woodcutting, 10.0)
	_check(is_equal_approx(worker.skills.xp_of(woodcutting), 30.0), "burning passion: 10 s of work = 20 xp")
	worker.skills.add_xp(woodcutting, woodcutting.xp_per_level * 1000.0)
	_check(worker.skills.level(woodcutting) == 150, "burning passion reaches level 150, no further")
	var before := worker.skills.xp_of(woodcutting)
	worker.skills.add_xp(woodcutting, 100.0)
	_check(is_equal_approx(worker.skills.xp_of(woodcutting), before), "at the cap no more experience is gained")
	worker.skills.passions[woodcutting.id] = _passions.find(&"interested")
	_check(worker.skills.level(woodcutting) == 125, "a lower passion caps the level again at 125")
	worker.skills.add_xp(woodcutting, 10.0, 0.5)
	_check(worker.skills.level(woodcutting) == 125, "(rate) a rate of 0.5 still works at the cap")


func _test_passion_rolls() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var seen := {}
	for i in 100:
		var rolled := WorkerProfiles.roll_passions(_unit, 3, rng)
		_check(rolled.size() >= 1 and rolled.size() <= 3, "1 to 3 passions rolled (%d)" % rolled.size())
		for skill_id in rolled:
			_check(_skills.find(skill_id) != null and rolled[skill_id] != _passions.none, "passion on a real skill, never 'none'")
			seen[rolled[skill_id].id] = true
	_check(seen.has(&"interested") and seen.has(&"burning"), "both interested and burning appear")
	_check(WorkerProfiles.roll_passions(_unit, 1, rng).size() == 1, "a limit of 1 gives one passion")
	_check(WorkerProfiles.roll_passions(_unit, 0, rng).is_empty(), "a limit of 0 gives none")
	var worker := Worker.new(_unit, null, Vector2i.ZERO)
	WorkerProfiles.roll(worker, rng)
	_check(not worker.skills.passions.is_empty(), "roll() gives the worker its passions")


func _test_passion_save() -> void:
	var woodcutting := _skills.find(&"woodcutting")
	var skills := WorkerSkills.new()
	skills.passions[woodcutting.id] = _passions.find(&"burning")
	var copy := WorkerSkills.new()
	copy.load_passions(JSON.parse_string(JSON.stringify(skills.passions_to_dictionary())), _passions)
	_check(copy.passions.get(woodcutting.id) == _passions.find(&"burning"), "passions survive a JSON round trip")
	copy.load_passions({"farming": "nonsense"}, _passions)
	_check(copy.passions.is_empty(), "an unknown passion id is skipped")


func _test_perks_and_curves() -> void:
	var woodcutting := _skills.find(&"woodcutting")
	var below := woodcutting.bonus_for(Stats.YIELD, 99)
	var at := woodcutting.bonus_for(Stats.YIELD, 100)
	_check(at - below > 0.2, "the level 100 perk adds +25%% yield on top of the curve (%.2f -> %.2f)" % [below, at])
	var foraging := _skills.find(&"foraging")
	_check(foraging.bonus_for(Stats.WORK_SPEED, 100) - foraging.bonus_for(Stats.WORK_SPEED, 99) > 0.25, "foraging curve jumps at level 100")
	_check(foraging.bonus_for(Stats.CARRY_CAPACITY, 124) == 0.0 and is_equal_approx(foraging.bonus_for(Stats.CARRY_CAPACITY, 125), 0.25), "the level 125 carry perk unlocks at 125")
	var worker := _worker()
	var cutter_skill := woodcutting
	worker.workplace = PlacedBuilding.new(_woodcutter, Vector2i(2, 2), 0)
	worker.skills.passions[cutter_skill.id] = _passions.find(&"burning")
	worker.skills.xp[cutter_skill.id] = cutter_skill.xp_per_level * 100.0
	_check(is_equal_approx(worker.stat(Stats.YIELD), 1.0 + woodcutting.bonus_for(Stats.YIELD, 100)), "a level 100 woodcutter has the yield bonus")
	_check(is_equal_approx(worker.stat(Stats.WORK_SPEED), 1.0 + woodcutting.bonus_for(Stats.WORK_SPEED, 100)), "and the work speed bonus")
	worker.workplace = null
	_check(is_equal_approx(worker.stat(Stats.YIELD), 1.0), "a job skill's bonus only counts while that job is done")


func _test_general_skills() -> void:
	var strength := _skills.find(&"strength")
	var agility := _skills.find(&"agility")
	var endurance := _skills.find(&"endurance")
	var worker := _worker()
	_check(worker.carry_capacity() == _unit.carry_capacity, "a new worker carries the unit's capacity")
	worker.skills.xp[strength.id] = strength.xp_per_level * 100.0
	_check(worker.carry_capacity() == int(_unit.carry_capacity * 2.0), "strength 100 doubles the carry capacity (%d)" % worker.carry_capacity())
	worker.skills.xp[agility.id] = agility.xp_per_level * 100.0
	worker.refresh_move_speed()
	_check(is_equal_approx(worker.walker.speed, _unit.move_speed * 1.5), "agility 100: 1.5x walking speed")
	worker.skills.xp[endurance.id] = endurance.xp_per_level * 100.0
	_check(is_equal_approx(worker.stat(Stats.HUNGER_DRAIN), 0.6), "endurance 100: hunger drains at 0.6x")
	var fresh := _worker()
	fresh.work_progress(3.0)
	_check(is_equal_approx(fresh.skills.xp_of(endurance), 3.0), "any timed work trains endurance")


func _test_walking_trains_agility() -> void:
	var state := GameState.new(MapData.new(30, 20))
	var service := PathfindingService.new(state, _terrain)
	var system := WorkerSystem.new(state, service)
	var worker := system.spawn_worker_at(_unit, Vector2i(5, 10))
	worker.traits.clear()
	worker.skills.passions.clear()
	var agility := _skills.find(&"agility")
	var strength := _skills.find(&"strength")
	_check(WorkerWalk.plan_route_next_to(worker, Vector2i(20, 10), service), "(setup) a route exists")
	for i in 40:
		system.move_workers(0.05)
	_check(worker.skills.xp_of(agility) > 1.0, "walking trains agility (%.2f xp)" % worker.skills.xp_of(agility))
	_check(worker.skills.xp_of(strength) == 0.0, "walking without a load does not train strength")
	worker.carried_amount = 5
	var before := worker.skills.xp_of(strength)
	WorkerWalk.plan_route_next_to(worker, Vector2i(5, 10), service)
	for i in 40:
		system.move_workers(0.05)
	_check(worker.skills.xp_of(strength) > before, "walking with a load trains strength")


func _test_traits() -> void:
	var worker := _worker()
	var strong := _traits.find(&"strong")
	var lazy := _traits.find(&"lazy")
	worker.traits.append(strong)
	_check(is_equal_approx(worker.stat(Stats.CARRY_CAPACITY), 1.25) and worker.carry_capacity() == 12, "Strong: +25% carry (12 of 10)")
	worker.traits.clear()
	worker.traits.append(lazy)
	_check(is_equal_approx(worker.work_speed_multiplier(), 0.85), "Lazy: 15% slower work")
	var clumsy := _traits.find(&"clumsy")
	worker.traits.clear()
	worker.traits.append(clumsy)
	_check(is_equal_approx(worker.work_speed_multiplier(), 1.0), "Clumsy: no penalty outside building")
	var state := GameState.new(MapData.new(30, 20))
	var builder := state.add_building(load("res://data/buildings/workshop.tres") as BuildingDef, Vector2i(2, 2))
	worker.workplace = builder
	_check(worker.work_speed_multiplier() < 1.5 * 0.9, "Clumsy builders work slower (%.2f)" % worker.work_speed_multiplier())
	worker.workplace = null
	worker.traits.clear()
	worker.traits.append(_traits.find(&"cheerful"))
	var woodcutting := _skills.find(&"woodcutting")
	worker.skills.add_xp(woodcutting, 10.0, worker.stat(Stats.XP_RATE, woodcutting))
	_check(is_equal_approx(worker.skills.xp_of(woodcutting), 11.0), "Cheerful: +10% experience")
	for item in _traits.traits:
		for change in item.changes:
			_check(change.stat != &"" and change.amount != 0.0, "trait '%s' has meaningful changes" % item.id)


func _test_blocked_job() -> void:
	var state := GameState.new(MapData.new(30, 20))
	var service := PathfindingService.new(state, _terrain)
	var system := WorkerSystem.new(state, service)
	var worker := system.spawn_worker_at(_unit, Vector2i(10, 10))
	worker.traits.clear()
	var cutter := state.add_building(_woodcutter, Vector2i(2, 2))
	var blocker := TraitDef.new()
	blocker.id = &"test_blocker"
	var blocked: Array[ProfessionDef] = [_woodcutter.required_profession]
	blocker.blocked_professions = blocked
	_check(worker.can_work_as(_woodcutter.required_profession), "without the trait the worker can be a woodcutter")
	_check(system.best_free_worker(cutter) == worker and system.nearest_free_worker(cutter) == worker, "(setup) the free worker is picked")
	worker.traits.append(blocker)
	_check(not worker.can_work_as(_woodcutter.required_profession) and worker.can_work_as(null), "the trait blocks woodcutting only")
	_check(not state.can_assign_worker(worker, cutter), "assigning is refused")
	_check(system.best_free_worker(cutter) == null and system.nearest_free_worker(cutter) == null, "auto-assign skips the worker")


func _test_fading() -> void:
	var woodcutting := _skills.find(&"woodcutting")
	var farming := _skills.find(&"farming")
	var skills := WorkerSkills.new()
	skills.xp[woodcutting.id] = 100.0
	skills.xp[farming.id] = 100.0
	skills.add_xp(woodcutting, 1.0)   # trained this hour
	skills.fade(_skills.skills, 10.0)
	_check(is_equal_approx(skills.xp_of(woodcutting), 101.0), "a skill trained this hour does not fade")
	_check(is_equal_approx(skills.xp_of(farming), 100.0 - woodcutting.fade_per_hour * 10.0), "an untrained skill fades by fade_per_hour")
	skills.fade(_skills.skills, 10.0)
	_check(skills.xp_of(woodcutting) < 101.0, "next hour, without training, it fades too")
	skills.fade(_skills.skills, 100000.0)
	_check(skills.xp_of(farming) == 0.0, "fading stops at 0")
	skills.xp[farming.id] = 50.0
	skills.fade(_skills.skills, 0.0)
	_check(is_equal_approx(skills.xp_of(farming), 50.0), "no time, no fading")


func _test_hunger_drain_and_fade_in_system() -> void:
	var hunger_def: HungerDef = load("res://data/hunger.tres")
	var worker := _worker()
	var farming := _skills.find(&"farming")
	worker.skills.xp[farming.id] = 100.0
	var system := HungerSystem.new(hunger_def, 10.0)
	var list: Array[Worker] = [worker]
	system.tick(list, 10.0)   # one game hour
	_check(is_equal_approx(worker.hunger, hunger_def.max_hunger - hunger_def.loss_per_game_hour), "plain worker: normal hunger loss")
	_check(is_equal_approx(worker.skills.xp_of(farming), 100.0 - farming.fade_per_hour), "the hunger tick fades unused skills")
	var glutton := _worker()
	glutton.traits.append(_traits.find(&"glutton"))
	var glutton_list: Array[Worker] = [glutton]
	system.tick(glutton_list, 10.0)
	_check(glutton.hunger < worker.hunger, "a Glutton gets hungry faster")


func _check(condition: bool, label: String) -> void:
	print(("PASS: " if condition else "FAIL: ") + label)
	if not condition:
		_failures += 1

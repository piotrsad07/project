extends SceneTree
## Worker skills: every profession with timed work has a skill (data/skill_catalog.tres), a
## second of that work gives one point of experience, levels follow SkillDef.xp_per_level up to
## the passion's level cap, each level makes that work faster (the work_speed curve), only the
## current profession's skill trains, and a skilled woodcutter chops a tree sooner than a new one.
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_skills.gd

var _failures: int = 0
var _catalog: SkillCatalog = load("res://data/skill_catalog.tres")
var _professions: ProfessionCatalog = load("res://data/profession_catalog.tres")
var _woodcutting: SkillDef = load("res://data/skills/woodcutting.tres")
var _building: SkillDef = load("res://data/skills/building.tres")
var _woodcutter: BuildingDef = load("res://data/buildings/woodcutter.tres")
var _unit: UnitDef = load("res://data/units/worker.tres")
var _terrain: TerrainCatalog = load("res://data/terrain_catalog.tres")


func _initialize() -> void:
	WorkerProfiles.neutral_stats = true   # random traits would change the numbers
	_test_catalog()
	_test_levels()
	_test_speed()
	_test_level_up_signal()
	_test_only_current_profession_trains()
	_test_save_dictionary()
	_test_system_reports_level_ups()
	_test_skilled_woodcutter_chops_sooner()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _test_catalog() -> void:
	_check(_unit.skills == _catalog, "the worker unit uses the skill catalog")
	var ids := {}
	for skill in _catalog.skills:
		_check(skill.id != &"" and not ids.has(skill.id), "skill id '%s' is set and unique" % skill.id)
		ids[skill.id] = true
		_check(skill.profession != null or skill.category != SkillDef.Category.JOB, "job skill '%s' names a profession" % skill.id)
		_check(skill.xp_per_level > 0.0 and (not skill.bonuses.is_empty() or skill.category == SkillDef.Category.COMBAT), "skill '%s' has sensible numbers" % skill.id)
	for profession in _professions.professions:
		if profession == _unit.default_profession:
			continue   # unassigned haulers train nothing
		if profession.id == &"pupil":
			continue   # pupils learn the lesson picked at their school
		if profession.id == &"guard":
			continue   # guards use the combat skills, which belong to no job
		_check(_catalog.for_profession(profession) != null, "profession '%s' has a skill" % profession.id)
	_check(_catalog.find(&"strength").category == SkillDef.Category.GENERAL, "strength is a general skill")
	_check(_building.profession.id == &"builder", "Building is trained by builders")
	_check(_catalog.find(&"woodcutting") == _woodcutting, "find() looks a skill up by id")
	_check(_catalog.for_profession(null) == null, "no profession, no skill")


func _test_levels() -> void:
	var skills := WorkerSkills.new()
	_check(skills.level(_woodcutting) == 0, "a new worker is level 0")
	skills.add_xp(_woodcutting, _woodcutting.xp_per_level * 0.5)
	_check(skills.level(_woodcutting) == 0 and is_equal_approx(skills.level_progress(_woodcutting), 0.5), "half a level of work: still 0, halfway there")
	skills.add_xp(_woodcutting, _woodcutting.xp_per_level * 2.0)
	_check(skills.level(_woodcutting) == 2, "two and a half levels of work: level 2")
	skills.add_xp(_woodcutting, _woodcutting.xp_per_level * 500.0)
	_check(skills.level(_woodcutting) == WorkerSkills.FALLBACK_CAP, "the level stops at the cap (100 without a passion)")
	_check(is_equal_approx(skills.level_progress(_woodcutting), 1.0), "at the cap the bar is full")
	skills.add_xp(_woodcutting, -50.0)
	_check(skills.level(_woodcutting) == WorkerSkills.FALLBACK_CAP, "negative experience is ignored")


func _test_speed() -> void:
	_check(is_equal_approx(_woodcutting.bonus_for(Stats.WORK_SPEED, 0), 0.0), "level 0 has no bonus")
	_check(is_equal_approx(_woodcutting.bonus_for(Stats.WORK_SPEED, 50), 0.4), "level 50 woodcutting: +40% work speed (the curve)")
	_check(is_equal_approx(_woodcutting.bonus_for(Stats.WORK_SPEED, 150), 1.2), "level 150 woodcutting: +120% work speed")
	_check(is_equal_approx(_woodcutting.bonus_for(&"nothing", 50), 0.0), "a stat the skill does not touch gets no bonus")


func _test_level_up_signal() -> void:
	var skills := WorkerSkills.new()
	var levels: Array[int] = []
	skills.level_up.connect(func(_skill: SkillDef, reached: int) -> void: levels.append(reached))
	skills.add_xp(_woodcutting, _woodcutting.xp_per_level * 0.9)
	_check(levels.is_empty(), "no level_up before a level is reached")
	skills.add_xp(_woodcutting, _woodcutting.xp_per_level * 0.2)
	_check(levels == [1], "level_up(1) when level 1 is reached")


func _test_only_current_profession_trains() -> void:
	var state := GameState.new(MapData.new(20, 20))
	var service := PathfindingService.new(state, _terrain)
	var system := WorkerSystem.new(state, service)
	var worker := system.spawn_worker_at(_unit, Vector2i(10, 10))
	_check(worker.current_skill() == null, "an unassigned hauler trains no skill")
	var progress := worker.work_progress(2.0)
	_check(is_equal_approx(progress, 2.0), "two seconds of hauler work make two seconds of progress")
	_check(worker.skills.xp.keys() == [&"endurance"], "and train only endurance, a general skill (%s)" % str(worker.skills.xp.keys()))
	var cutter := state.add_building(_woodcutter, Vector2i(2, 2))
	worker.traits.clear()
	worker.skills.passions.clear()
	state.execute(AssignWorkerCommand.new(worker, cutter))
	_check(worker.current_skill() == _woodcutting, "once a woodcutter, its work trains Woodcutting")
	_check(WorkerText.skill_text(worker).begins_with("Woodcutting 0"), "the UI text names the skill and level (\"%s\")" % WorkerText.skill_text(worker))
	worker.skills.add_xp(_woodcutting, _woodcutting.xp_per_level * 50.0)
	_check(is_equal_approx(worker.work_speed_multiplier(), 1.0 + _woodcutting.bonus_for(Stats.WORK_SPEED, 50)), "work speed uses the woodcutting level")


func _test_save_dictionary() -> void:
	var skills := WorkerSkills.new()
	skills.add_xp(_woodcutting, 75.5)
	skills.add_xp(_building, 12.0)
	var copy := WorkerSkills.new()
	copy.load_dictionary(JSON.parse_string(JSON.stringify(skills.to_dictionary())))
	_check(is_equal_approx(copy.xp_of(_woodcutting), 75.5) and is_equal_approx(copy.xp_of(_building), 12.0), "experience survives a JSON round trip")
	copy.load_dictionary({"woodcutting": "lots", "farming": -3})
	_check(copy.xp_of(_woodcutting) == 0.0 and copy.xp_of(_catalog.find(&"farming")) == 0.0, "bad saved values are skipped or floored at 0")


func _test_system_reports_level_ups() -> void:
	var state := GameState.new(MapData.new(20, 20))
	var service := PathfindingService.new(state, _terrain)
	var system := WorkerSystem.new(state, service)
	var worker := system.spawn_worker_at(_unit, Vector2i(10, 10))
	worker.traits.clear()
	worker.skills.passions.clear()
	state.execute(AssignWorkerCommand.new(worker, state.add_building(_woodcutter, Vector2i(2, 2))))
	var reports: Array[String] = []
	system.worker_levelled_up.connect(func(who: Worker, skill: SkillDef, reached: int) -> void:
		reports.append(WorkerText.level_up_message(who, skill, reached)))
	worker.work_progress(_woodcutting.xp_per_level - 1.0)
	_check(reports.is_empty(), "no level-up report before the level is reached")
	worker.work_progress(2.0)
	_check(reports == ["%s is now Woodcutting 1" % worker.display_name], "the system reports \"<name> is now Woodcutting 1\" (%s)" % str(reports))
	var restored := system.add_restored_worker(_unit, "Saved Sam", Vector2i(5, 5), null)
	restored.skills.load_dictionary({"building": _building.xp_per_level * 4.0})
	_check(reports.size() == 1, "loading saved experience reports nothing")


## Seconds spent in CHOPPING until the tree falls, for a woodcutter with this much experience.
func _chop_time(xp: float) -> float:
	var state := GameState.new(MapData.new(30, 20))
	var service := PathfindingService.new(state, _terrain)
	var system := WorkerSystem.new(state, service)
	var cutter := state.add_building(_woodcutter, Vector2i(2, 2))
	var tree := Vector2i(6, 6)
	state.set_tile(tree, MapData.Tile.TREE)
	var worker := system.spawn_worker_at(_unit, cutter.entrance_cell())
	worker.traits.clear()
	worker.skills.xp[_woodcutting.id] = xp
	state.execute(AssignWorkerCommand.new(worker, cutter))
	var chopping := 0.0
	var passed := 0.0
	while state.map.get_tile(tree.x, tree.y) == MapData.Tile.TREE and passed < 120.0:
		system.tick(0.05)
		system.move_workers(0.05)
		passed += 0.05
		if worker.state == Worker.State.CHOPPING:
			chopping += 0.05
	return chopping


func _test_skilled_woodcutter_chops_sooner() -> void:
	var novice := _chop_time(0.0)
	var master := _chop_time(_woodcutting.xp_per_level * 100.0)
	print("  chopping took %.2f s at level 0, %.2f s at max level" % [novice, master])
	_check(novice > 0.0 and master > 0.0, "(setup) both woodcutters chopped the tree")
	_check(master < novice * 0.8, "a max-level woodcutter chops clearly faster")


func _check(condition: bool, label: String) -> void:
	print(("PASS: " if condition else "FAIL: ") + label)
	if not condition:
		_failures += 1

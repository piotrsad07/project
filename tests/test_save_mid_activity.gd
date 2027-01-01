extends SceneTree
## Saving in the middle of every activity: the first time a settler is at each step of each task,
## the village is saved. Every save is then loaded: the same goods, people and buildings come
## back, and the village carries on.
## Run: bash .claude/scripts/godot_locked.sh --headless -s res://tests/test_save_mid_activity.gd

const Village = preload("res://tests/checked_village.gd")
const ErrorCatcher = preload("res://tests/sweep_base.gd").ErrorCatcher
const SEED := 3
const EARLY_DAYS := 7
const MAX_DAYS := 20
const HOURS_AFTER_LOAD := 6.0
## Base classes, never given to a settler.
const BASES: Array[String] = ["WorkerTask", "FieldWorkTask"]

var _village: Village
var _catcher := ErrorCatcher.new()
var _failures: int = 0
var _site_added := false
var _heroes_added := false
## "TaskClass STATE" -> {"text": save text, "kept": snapshot}
var _saves: Dictionary = {}
var _done: Dictionary = {}


func _initialize() -> void:
	OS.add_logger(_catcher)
	_village = Village.new()
	await _village.start(self, SEED, true, true)
	_village.after_step = _save_new_activities
	_allow_loot()
	_stage_rare_activities()
	_play_days(EARLY_DAYS)
	while _village.state.clock.day() < MAX_DAYS and not _missing().is_empty():
		_play_days(1)
		_stir()
	_village.after_step = Callable()
	_check(_missing().is_empty(), "every task was saved in the middle (never seen: %s)" % [_missing()])
	_check(_village.goods_reports.is_empty(), "goods add up while the village lives %s" % [_village.goods_reports])
	for key: String in _saves:
		await _check_load(key)
	_village.close()
	_check(_catcher.errors.is_empty(), "no script errors %s" % [_catcher.errors.slice(0, 3)])
	OS.remove_logger(_catcher)
	print("ALL TESTS PASSED (%d activities)" % _saves.size() if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _play_days(days: int) -> void:
	_village.play(float(days * _village.state.clock.def.hours_per_day))


func _save_new_activities() -> void:
	for worker in _village.system.workers:
		if worker.task == null:
			continue
		var task_name: String = worker.task.get_script().get_global_name()
		var key := "%s %s" % [task_name, Worker.State.keys()[worker.state]]
		if _saves.has(key):
			continue
		_done[task_name] = true
		_saves[key] = {"text": _village.save_text(), "kept": _village.snapshot(false)}


## Task classes of the game no save was made for. A new *_task.gd is picked up by itself.
func _missing() -> Array[String]:
	var result: Array[String] = []
	for file_name in DirAccess.get_files_at("res://logic"):
		if file_name.ends_with("_task.gd"):
			var task_name: String = (load("res://logic/" + file_name) as GDScript).get_global_name()
			if not task_name in BASES and not _done.has(task_name):
				result.append(task_name)
	return result


## Buildings, people and troubles the scripted player never gets to, set up directly.
func _stage_rare_activities() -> void:
	var state := _village.state
	var system := _village.system
	var middle: Vector2i = _village._pile_door()
	var unit: UnitDef = _village.main.start_settings.starting_worker_unit
	var open := StartSetup._open_tiles(_village.main.pathfinding, middle, [])
	for i in 8:
		system.spawn_worker_at(unit, open.keys()[i * 3])
	# Unlocked for this test: some of these wait for a higher rank or for research.
	state.ranks.current_id = &"town"
	for research in state.research.catalog.researches:
		state.research.done.append(research.id)
	for id: String in ["tavern", "lumber_camp", "healers_hut", "workshop", "orchard", "school"]:
		var type: BuildingDef = _village._type(id)
		var spot: Variant = state.find_building_spot(type, middle, 40)
		if spot == null:
			_check(false, "found room for a %s" % id)
			continue
		var building := state.add_building(type, spot as Vector2i)
		if type.lesson_skills != null:
			state.execute(SetLessonCommand.new(building, load("res://data/skills/farming.tres")))
		for worker in system.workers:
			if state.workplace_of(worker) == null and not worker.is_child() \
					and state.execute(AssignWorkerCommand.new(worker, building)):
				break
	# A pupil for the school, and builders skilled enough to mend (they get no workplace).
	system.spawn_worker_at(unit, open.keys()[30]).age = 8
	var building_skill: SkillDef = load("res://data/skills/building.tres")
	for i in 3:
		system.spawn_worker_at(unit, open.keys()[31 + i]).skills.add_xp(building_skill, 1.0e9)
	# Two old people, so one of the young has someone to help.
	for worker in system.workers.slice(0, 2):
		worker.age = 60
	var routine := system.routine.def.duplicate() as DailyRoutineDef
	routine.tavern_chance = 1.0
	system.routine.def = routine


## A barracks with its Captain and a guard, and the Great Banner Hall with an advisor.
func _add_heroes() -> void:
	var state := _village.state
	var system := _village.system
	var unit: UnitDef = _village.main.start_settings.starting_worker_unit
	var places := {}
	for id: String in ["barracks", "great_hall"]:
		var type: BuildingDef = _village._type(id)
		var spot: Variant = state.find_building_spot(type, _village._pile_door(), 40)
		if spot == null:
			_check(false, "found room for a %s" % id)
			return
		places[id] = state.add_building(type, spot as Vector2i)
	var guard := system.spawn_worker_at(unit, places["barracks"].entrance_cell())
	_check(state.execute(AssignWorkerCommand.new(guard, places["barracks"])), "a guard is assigned")
	for id: StringName in [&"captain", &"steward"]:
		state.stranger = null   # whoever else waits at a door
		# The homeless take new beds at once, so build until one stays free.
		var house: BuildingDef = _village._type("house")
		for i in 12:
			if system.house_for_newcomer(null) != null:
				break
			var spot: Variant = state.find_building_spot(house, _village._pile_door(), 40)
			if spot != null:
				state.add_building(house, spot as Vector2i)
		var offered: bool = system.stories_heroes != null and system.stories_heroes.offer(HeroesDef.find(id))
		var welcomed: bool = offered and state.execute(WelcomeStrangerCommand.new(system))
		_check(welcomed, "the %s moves in" % id)
		var weapon := HeroesDef.find(id).weapon
		if welcomed and weapon != null:
			_village.goods.allow({weapon: 1})   # they bring their own


## Troubles that come and go, started again each day until seen.
func _stir() -> void:
	var state := _village.state
	# Late, so the guard and the Captain don't change the rest of the village's days.
	if not _heroes_added and _missing().all(func(n: String) -> bool: return n in ["AdviseTask", "GuardTask", "MarchTask"]):
		_heroes_added = true
		_add_heroes()
	# Last, because a posted settler takes no other work.
	if _missing() == ["MarchTask"]:
		var one: Array[Worker] = [_village.system.workers[-1]]
		state.execute(MarchCommand.new(_village.system, one, state.map.rect().get_center()))
	if not (_done.has("FightTask") and _done.has("ShelterTask")):
		_stage_raid()
	if not _done.has("CarryTask"):
		for worker in _village.system.workers:
			if not worker.has_post() and not worker.is_child() and not worker.is_lying():
				worker.lie_down()
				break
	if not _done.has("MendTask"):
		for building in state.buildings:
			building.fire_damage = 0.5
	if not _done.has("SiteBuildTask") and not _site_added:
		_site_added = true
		_add_supplied_site()
	# Not at the start: it would clear away the woodcutter's trees.
	if not _done.has("ClearTileTask"):
		var centre := state.map.rect().get_center()
		state.execute(MarkClearingCommand.new(Rect2i(centre - Vector2i(8, 8), Vector2i(16, 16))))
	if not _done.has("CutBlightTask"):
		for building in state.buildings:
			for cell in state.fields.cells_of(building):
				state.fields.infect(cell)
	if not _done.has("BucketTask"):
		for building in state.buildings:
			if state.execute(StartFireCommand.new(_village.system.fire, building)):
				break


## A bell, two swords and raiders on their way: the armed muster and fight, the rest hide.
func _stage_raid() -> void:
	var state := _village.state
	var raids := _village.system.raids
	if raids.raid != null or _village.system.combat.is_fighting():
		return
	if raids.bell() == null:
		var bell: BuildingDef = _village._type("warning_bell")
		var spot: Variant = state.find_building_spot(bell, _village._pile_door(), 40)
		if spot == null:
			_check(false, "found room for a warning bell")
			return
		state.add_building(bell, spot as Vector2i)
		var armed := 0
		for worker in _village.system.workers:
			if armed < 2 and not worker.is_child() and not worker.is_elder():
				worker.weapon = load("res://data/resources/sword.tres")
				armed += 1
		_village.goods.allow({&"sword": armed})
	raids.start_raid("the hills", 2)


## What raiders carry off is a reason for goods to vanish.
func _allow_loot() -> void:
	_village.system.raids.raid_ended.connect(func(_raid: Raid, report: Dictionary) -> void:
		var taken: Dictionary = report.get("taken", {}).duplicate()
		taken.erase(&"silver")
		_village.goods.allow(taken, -1))


## A house site with everything already brought, for the builders from the workshop.
func _add_supplied_site() -> void:
	var state := _village.state
	var type: BuildingDef = _village._type("house")
	var spot: Variant = state.find_building_spot(type, _village._pile_door())
	if spot == null:
		return
	var site := state.add_construction_site(type, spot as Vector2i)
	site.construction.build_time = 1000.0   # long enough for a builder to join in
	site.construction.builder_choice = 4
	for resource in type.cost:
		site.construction.materials.deposit(resource, type.cost[resource])
	_village.goods.allow(type.cost)
	# The scripted player staffs only what is on its list: the builders go first.
	_village._staff.insert(0, "workshop")
	_village._staff.insert(0, "workshop")


func _check_load(key: String) -> void:
	var save: Dictionary = _saves[key]
	_village.stuck_reports.clear()
	_village.goods_reports.clear()
	await _village.load_text(save["text"])
	_allow_loot()
	var loaded := _village.snapshot(false)
	var same: bool = loaded == save["kept"]
	_village.play(HOURS_AFTER_LOAD)
	var fine := same and _village.goods_reports.is_empty() and _catcher.errors.is_empty()
	if not fine:
		_check(false, "%s: saved %s, loaded %s, afterwards %s %s" % [key, save["kept"], loaded,
				_village.goods_reports, _catcher.errors.slice(0, 2)])
		_catcher.errors.clear()


func _check(condition: bool, label: String) -> void:
	print("%s: %s" % ["PASS" if condition else "FAIL", label])
	if not condition:
		_failures += 1

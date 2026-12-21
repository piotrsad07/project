extends SceneTree
## Research: the data, locked buildings and upgrades, starting and finishing, scholars in the
## Scholar's hut making points, prospecting revealing coal, saving, and the Research scroll.
## Run: bash .claude/scripts/godot_locked.sh --headless -s res://tests/test_research.gd

const STEP := 0.1

var _failures: int = 0
var _catalog: ResearchCatalog = load("res://data/research_catalog.tres")
var _buildings: BuildingCatalog = load("res://data/building_catalog.tres")
var _hut: BuildingDef = load("res://data/buildings/scholars_hut.tres")
var _storehouse: BuildingDef = load("res://data/buildings/storehouse.tres")
var _house: BuildingDef = load("res://data/buildings/house.tres")
var _mill: BuildingDef = load("res://data/buildings/mill.tres")
var _plank: ResourceDef = load("res://data/resources/plank.tres")
var _unit: UnitDef = load("res://data/units/worker.tres")


func _initialize() -> void:
	WorkerProfiles.neutral_stats = true
	_test_data()
	_test_locks()
	_test_start_and_finish()
	_test_scholar_studies()
	_test_save()
	await _test_scroll()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures += 1
		print("FAIL: " + message)


func _make_state() -> GameState:
	var state := GameState.new(MapData.new(30, 20))
	state.research.catalog = _catalog
	return state


func _finish(state: GameState, id: StringName) -> void:
	state.execute(StartResearchCommand.new(_catalog.find(id)))
	state.research.add_points(_catalog.find(id).points)


func _test_data() -> void:
	_check(_catalog.researches.size() == 11, "11 researches")
	for research in _catalog.researches:
		_check(research != null and research.id != &"" and research.display_name != "", "every research has an id and a name")
		for type in research.unlocks_buildings:
			_check(type != null and type in _buildings.buildings, "%s unlocks a catalog building" % research.id)
		for before in research.prerequisites:
			_check(before in _catalog.researches, "%s needs a catalog research" % research.id)
	_check(_hut in _buildings.buildings and _hut.research_per_second > 0.0, "the hut is in the catalog")


func _test_locks() -> void:
	var state := _make_state()
	_check(not state.can_place(_mill, Vector2i(5, 5)), "the mill is locked")
	_check(state.can_place(_house, Vector2i(5, 5)) and state.can_place(_hut, Vector2i(5, 5)), "house and hut are free")
	_check(GameState.new(MapData.new(30, 20)).can_place(_mill, Vector2i(5, 5)), "no catalog, no locks")
	var house := state.add_building(_house, Vector2i(10, 10))
	_check(not state.can_upgrade(house), "the house upgrade is locked")
	_finish(state, &"milling")
	_check(state.can_place(_mill, Vector2i(5, 5)), "milling unlocks the mill")


func _test_start_and_finish() -> void:
	var state := _make_state()
	var store := state.add_building(_storehouse, Vector2i(2, 2))
	var timber := _catalog.find(&"timber_framing")
	_check(not state.execute(StartResearchCommand.new(timber)), "refused before its prerequisite")
	_finish(state, &"stonemasonry")
	_check(not state.execute(StartResearchCommand.new(timber)), "refused without the goods")
	store.storage.deposit(_plank, 15)
	_check(state.execute(StartResearchCommand.new(timber)), "starts with the goods")
	_check(state.stockpile.total(_plank) == 5, "10 planks paid")
	state.research.add_points(50.0)
	_check(state.execute(StartResearchCommand.new(_catalog.find(&"digging"))), "switching works")
	_check(state.execute(StartResearchCommand.new(timber)), "and back")
	_check(state.research.points_of(timber) == 50.0 and state.stockpile.total(_plank) == 5, "points kept, not paid twice")
	state.research.add_points(1000.0)
	_check(&"timber_framing" in state.research.done and state.research.active == null, "finished")
	_check(not state.execute(StartResearchCommand.new(timber)), "a done research can't start again")
	_check(state.underground.revealed_materials.is_empty(), "no coal yet")
	_finish(state, &"prospecting")
	_check(&"coal" in state.underground.revealed_materials, "prospecting reveals coal")


func _test_scholar_studies() -> void:
	var state := _make_state()
	var service := PathfindingService.new(state, load("res://data/terrain_catalog.tres"))
	var system := WorkerSystem.new(state, service)
	var hut := state.add_building(_hut, Vector2i(5, 5))
	var worker := system.spawn_worker_at(_unit, Vector2i(10, 10))
	_check(state.execute(AssignWorkerCommand.new(worker, hut)), "a scholar can be assigned")
	_run(system, 20.0)
	_check(hut.status == "No research picked", "the hut says nothing is picked (%s)" % hut.status)
	var milling := _catalog.find(&"milling")
	state.execute(StartResearchCommand.new(milling))
	_run(system, 20.0)
	_check(state.research.points_of(milling) > 15.0, "the scholar makes points (%f)" % state.research.points_of(milling))
	var skill: SkillDef = load("res://data/skills/scholarship.tres")
	_check(worker.skills.xp.get(skill.id, 0.0) > 0.0 or worker.skills.level(skill) > 0, "and learns Scholarship")
	_run(system, 200.0)
	_check(&"milling" in state.research.done, "milling gets finished")


func _run(system: WorkerSystem, seconds: float) -> void:
	for i in int(seconds / STEP):
		system.tick(STEP)
		system.move_workers(STEP)


func _test_save() -> void:
	var state := _make_state()
	_finish(state, &"digging")
	state.execute(StartResearchCommand.new(_catalog.find(&"milling")))
	state.research.add_points(30.0)
	var data: Dictionary = JSON.parse_string(JSON.stringify(state.research.write()))
	var loaded := _make_state()
	loaded.research.read(data)
	_check(loaded.research.done == state.research.done, "done list saved")
	_check(loaded.research.active == _catalog.find(&"milling") and loaded.research.points_of(loaded.research.active) == 30.0, "active and points saved")
	loaded.research.read({})
	_check(loaded.research.done.is_empty() and loaded.research.active == null, "old saves start empty")


func _test_scroll() -> void:
	var state := _make_state()
	var panel: ResearchPanel = (load("res://ui/ResearchPanel.tscn") as PackedScene).instantiate()
	root.add_child(panel)
	await process_frame
	panel.setup(state)
	panel.open()
	_check(panel.study_button(&"baking").disabled and panel.study_button(&"baking").text == "Locked", "baking is locked")
	panel.study_button(&"milling").pressed.emit()
	_check(state.research.active == _catalog.find(&"milling") and panel.study_button(&"milling").text == "Studying", "the button starts it")
	state.research.add_points(1000.0)
	_check(panel.study_button(&"milling").text == "Done" and panel.study_button(&"baking").text == "Study", "the scroll follows")
	panel.queue_free()

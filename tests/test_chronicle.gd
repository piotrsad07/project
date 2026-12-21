extends SceneTree
## Village chronicle: the add call, births, newcomers, coming of age, first harvest of the year,
## first job, skill milestones, and saving.
## Run: godot --headless --path . -s res://tests/test_chronicle.gd

var _failures: int = 0
var _unit: UnitDef = load("res://data/units/worker.tres")
var _terrain: TerrainCatalog = load("res://data/terrain_catalog.tres")
var _def: ChronicleDef = load("res://data/chronicle.tres")

var _state: GameState
var _system: WorkerSystem
var _population: PopulationSystem
var _recorder: ChronicleRecorder


func _initialize() -> void:
	WorkerProfiles.neutral_stats = true
	_setup()
	_test_add_and_founding()
	_test_family_events()
	_test_first_harvest()
	_test_work_events()
	_test_save()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _setup() -> void:
	_state = GameState.new(MapData.new(20, 20))
	_system = WorkerSystem.new(_state, PathfindingService.new(_state, _terrain))
	var population_def: PopulationDef = load("res://data/population.tres")
	_population = PopulationSystem.new(population_def, _state, _system, _unit, func() -> float: return 0.0)
	_recorder = ChronicleRecorder.new(_def, _state, _system, _population)


func _spawn(x: int, worker_name: String) -> Worker:
	var worker := _system.spawn_worker_at(_unit, Vector2i(x, 2))
	worker.display_name = worker_name
	return worker


func _last() -> ChronicleEntry:
	return _state.chronicle.entries[-1]


func _test_add_and_founding() -> void:
	var a := _spawn(2, "Anna")
	var b := _spawn(5, "Bert")
	var c := _spawn(8, "Cecily")
	_recorder.record_founding(_system.workers)
	_check(_last().text == "Anna, Bert and Cecily founded the village.", "founding names everyone")
	_check(_last().day == 1 and _last().people == [a.settler_id, b.settler_id, c.settler_id], "dated, with people")
	_state.chronicle.add(&"feast", "A feast was held.")
	_check(_last().kind == &"feast" and _last().people.is_empty(), "other features can add a line")
	_check(_state.chronicle.entries_about(b.settler_id).size() == 1, "a life story holds only their lines")


func _test_family_events() -> void:
	var a := _system.workers[0]
	var b := _system.workers[1]
	var child := _spawn(11, "Kit")
	_population.child_born.emit(child, a, b)
	_check(_last().text == "Kit was born to Anna and Bert.", "birth line")
	_check(_state.chronicle.entries_about(a.settler_id).size() == 2, "a birth is in the mother's story")
	_population.newcomer_arrived.emit(child)
	_check(_last().kind == &"newcomer", "newcomer line")
	_population.came_of_age.emit(child)
	_check(_last().text == "Kit came of age.", "coming of age line")


func _test_first_harvest() -> void:
	var farmer := _system.workers[0]
	var crop: CropDef = (load("res://data/crop_catalog.tres") as CropCatalog).crops[0]
	var before := _state.chronicle.entries.size()
	_state.fields.crop_harvested.emit(Vector2i.ZERO, crop, farmer)
	_state.fields.crop_harvested.emit(Vector2i.ONE, crop, farmer)
	_check(_state.chronicle.entries.size() == before + 1, "only the first harvest of the year")
	_check(_last().text.begins_with("Anna brought in the first"), "harvest line names the farmer")


func _test_work_events() -> void:
	var worker := _system.workers[1]
	var house: BuildingDef = load("res://data/buildings/woodcutter.tres")
	var hut := _state.add_building(house, Vector2i(10, 10))
	_state.assign_worker(worker, hut)
	_check(_last().kind == &"first_job", "first job is written")
	var before := _state.chronicle.entries.size()
	_state.unassign_worker(worker)
	_state.assign_worker(worker, hut)
	_check(_state.chronicle.entries.size() == before, "only the first job")
	var skill: SkillDef = worker.type.skills.skills[0]
	_system.worker_levelled_up.emit(worker, skill, 24)
	_check(_state.chronicle.entries.size() == before, "an ordinary level is not written")
	_system.worker_levelled_up.emit(worker, skill, 25)
	_check(_last().kind == &"skill" and _last().text.contains("level 25"), "a milestone level is written")


func _test_save() -> void:
	_state.chronicle.recorded_harvests["wheat:9"] = true
	var data: Dictionary = JSON.parse_string(JSON.stringify(SaveChronicleSerializer.write(_state.chronicle)))
	var loaded := GameState.new(MapData.new(20, 20))
	SaveChronicleSerializer.apply(data, loaded.chronicle)
	_check(loaded.chronicle.entries.size() == _state.chronicle.entries.size(), "all lines are loaded")
	var first := loaded.chronicle.entries[0]
	_check(first.kind == &"founding" and first.people.has(1) and first.day == 1, "a line survives the round trip")
	_check(loaded.chronicle.recorded_harvests.has("wheat:9"), "recorded harvests are kept")
	SaveChronicleSerializer.apply({}, loaded.chronicle)
	_check(loaded.chronicle.entries.is_empty(), "an old save has an empty chronicle")


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		print("FAIL: ", what)

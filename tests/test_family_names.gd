extends SceneTree
## Surnames, couples, children, renaming, the family tree and saving them.
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_family_names.gd

var _failures: int = 0
var _house: BuildingDef = load("res://data/buildings/house.tres")
var _unit: UnitDef = load("res://data/units/worker.tres")
var _terrain: TerrainCatalog = load("res://data/terrain_catalog.tres")
var _rules: GameRulesDef = load("res://data/game_rules.tres")
var _state: GameState
var _system: WorkerSystem
var _house_built: PlacedBuilding


func _initialize() -> void:
	WorkerProfiles.neutral_stats = true
	_test_new_settlers()
	_test_couple()
	_test_family_tree()
	_test_rename()
	_test_save()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _new_world() -> void:
	_state = GameState.new(MapData.new(40, 30))
	_state.rules = _rules
	_system = WorkerSystem.new(_state, PathfindingService.new(_state, _terrain))
	_house_built = _state.add_building(_house, Vector2i(8, 4))


func _spawn(gender: Worker.Gender) -> Worker:
	var worker := _system.spawn_worker_at(_unit, Vector2i(2, 16), gender)
	worker.age = 20
	return worker


func _test_new_settlers() -> void:
	_new_world()
	var seen := {}
	for index in 8:
		var worker := _spawn(Worker.Gender.MALE)
		_check(not worker.surname.is_empty(), "a new settler has a surname")
		_check(worker.display_name == "%s %s" % [worker.first_name, worker.surname], "full name")
		seen[worker.surname] = true
	_check(seen.size() == 8, "surnames don't repeat while there are spare ones")


func _test_couple() -> void:
	_new_world()
	var man := _spawn(Worker.Gender.MALE)
	var woman := _spawn(Worker.Gender.FEMALE)
	var maiden := woman.surname
	var taken: Array[String] = []
	_system.family.married_name_taken.connect(func(_w: Worker, old: String) -> void: taken.append(old))
	_system.settle_homeless()
	_check(man.home == _house_built and woman.home == _house_built, "both moved in")
	_check(man.partner_id == woman.settler_id and woman.partner_id == man.settler_id, "married")
	_check(woman.surname == man.surname and woman.surname != maiden, "she takes his surname")
	_check(taken == ["%s %s" % [woman.first_name, maiden]], "told once, with the old name")
	_check(_system.family.house_family(_house_built) == "the %ss" % man.surname, "the house family")
	_system.settle_homeless()
	_check(taken.size() == 1, "not told twice")


func _test_family_tree() -> void:
	_new_world()
	var grandmother := _spawn(Worker.Gender.FEMALE)
	var mother := _spawn(Worker.Gender.FEMALE)
	var father := _spawn(Worker.Gender.MALE)
	var child := _spawn(Worker.Gender.FEMALE)
	var brother := _spawn(Worker.Gender.MALE)
	mother.mother_id = grandmother.settler_id
	for one in [child, brother]:
		one.mother_id = mother.settler_id
		one.father_id = father.settler_id
	var family := _system.family
	var old_name := grandmother.display_name
	var grandmother_id := grandmother.settler_id
	_system.remove_worker(grandmother)
	_check(family.parents(child.settler_id) == [mother.settler_id, father.settler_id], "parents")
	_check(family.grandparents(child.settler_id) == [grandmother_id], "a dead grandmother stays")
	_check(family.full_name(grandmother_id) == old_name and not family.is_alive(grandmother_id), "her name")
	_check(family.siblings(child.settler_id) == [brother.settler_id], "brother")
	_check(family.children(mother.settler_id) == [child.settler_id, brother.settler_id], "children")


func _test_rename() -> void:
	_new_world()
	var worker := _spawn(Worker.Gender.MALE)
	var face := worker.look_name
	_state.life.wishes.append({"id": worker.settler_id, "who": worker.display_name, "resource": "bread", "amount": 1})
	_check(not _state.execute(RenameSettlerCommand.new(_system, worker, "  ", "X")), "no empty first name")
	_check(_state.execute(RenameSettlerCommand.new(_system, worker, " Tom ", "Hill")), "renamed")
	_check(worker.display_name == "Tom Hill" and worker.look_name == face, "new name, same face")
	_check(_state.life.wishes[0]["who"] == "Tom Hill", "the wish follows")
	var namesake := _spawn(Worker.Gender.MALE)
	namesake.first_name = "Tom"
	namesake.surname = "Hill"
	_check(not _state.life.has_wish(namesake.settler_id), "a namesake has no wish of their own")
	_state.life.drop_wishes_of(namesake.settler_id)
	_check(_state.life.wishes.size() == 1, "and takes nobody else's away")
	_state.life.wishes[0]["id"] = 0   # as an older save wrote it
	_state.life.find_wisher_ids([worker] as Array[Worker])
	_check(_state.life.wishes[0]["id"] == worker.settler_id, "an old wish finds its settler by name")
	_system.remove_worker(namesake)
	worker.epithet = "the Builder"
	_state.execute(RenameSettlerCommand.new(_system, worker, "Tim", "Hill"))
	_check(worker.display_name == "Tim the Builder", "an earned name stays")


func _test_save() -> void:
	_new_world()
	var man := _spawn(Worker.Gender.MALE)
	var woman := _spawn(Worker.Gender.FEMALE)
	_system.settle_homeless()
	var lost := _spawn(Worker.Gender.MALE)
	var lost_id := lost.settler_id
	var lost_name := lost.display_name
	_system.remove_worker(lost)
	woman.epithet = "the Reaper"
	woman.deeds[&"reaper"] = 60
	var entries := SaveWorkerSerializer.write_workers(_system, _state)
	var departed: Variant = JSON.parse_string(JSON.stringify(_system.family.departed_to_array()))
	var old_entries: Variant = JSON.parse_string(JSON.stringify(entries))
	var ctx := SaveContext.new()
	var units := UnitCatalog.new()
	units.units = [_unit]
	ctx.unit_catalog = units
	var copy := _restore(JSON.parse_string(JSON.stringify(entries)), ctx)
	copy.family.load_departed(departed)
	var wife := copy.worker_by_id(woman.settler_id)
	_check(wife.display_name == woman.display_name and wife.surname == man.surname, "names saved")
	_check(wife.partner_id == man.settler_id and wife.deeds == woman.deeds, "partner and deeds saved")
	_check(wife.look_name == woman.look_name, "face saved")
	_check(copy.family.full_name(lost_id) == lost_name, "the dead are saved")
	for entry in old_entries:
		for key in ["surname", "epithet", "partner", "look", "deeds"]:
			entry.erase(key)
	var old := _restore(old_entries, ctx)
	var found := old.worker_by_id(man.settler_id)
	_check(not found.surname.is_empty() and found.first_name == man.first_name, "old saves get surnames")


func _restore(entries: Array, ctx: SaveContext) -> WorkerSystem:
	var state := GameState.new(MapData.new(40, 30))
	state.rules = _rules
	var system := WorkerSystem.new(state, PathfindingService.new(state, _terrain))
	var buildings: Array[PlacedBuilding] = [state.add_building(_house, Vector2i(8, 4))]
	SaveWorkerSerializer.apply_workers(entries, system, state, buildings, ctx)
	return system


func _check(condition: bool, label: String) -> void:
	if not condition:
		_failures += 1
		printerr("FAIL: ", label)

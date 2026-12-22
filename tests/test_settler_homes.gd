extends SceneTree
## Choosing homes (SetHomeCommand), the game leaving placed settlers alone, no babies between
## relatives, saving the choice, the settler list's sorting and the three drop-downs/scroll.
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_settler_homes.gd

var _failures: int = 0
var _house: BuildingDef = load("res://data/buildings/house.tres")
var _unit: UnitDef = load("res://data/units/worker.tres")
var _terrain: TerrainCatalog = load("res://data/terrain_catalog.tres")
var _rules: GameRulesDef = load("res://data/game_rules.tres")
var _state: GameState
var _system: WorkerSystem
var _first: PlacedBuilding
var _second: PlacedBuilding


func _initialize() -> void:
	WorkerProfiles.neutral_stats = true
	_test_move_and_swap()
	_test_children()
	_test_game_leaves_them()
	_test_births()
	_test_save()
	_test_list()
	await process_frame
	_test_ui()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _new_world() -> void:
	_state = GameState.new(MapData.new(40, 30))
	_state.rules = _rules
	_system = WorkerSystem.new(_state, PathfindingService.new(_state, _terrain))
	_first = _state.add_building(_house, Vector2i(8, 4))
	_second = _state.add_building(_house, Vector2i(20, 4))


func _spawn(gender: Worker.Gender, home: PlacedBuilding, age: int = 20) -> Worker:
	var worker := _system.spawn_worker_at(_unit, Vector2i(2, 16), gender)
	worker.age = age
	worker.home = home
	return worker


func _move(worker: Worker, house: PlacedBuilding, other: Worker = null) -> SetHomeCommand:
	var command := SetHomeCommand.new(_system, worker, house, other)
	_check(_state.execute(command), "%s can move" % worker.display_name)
	return command


func _test_move_and_swap() -> void:
	_new_world()
	var man := _spawn(Worker.Gender.MALE, _first)
	var woman := _spawn(Worker.Gender.FEMALE, _first)
	_move(man, _second)
	_check(man.home == _second and man.home_chosen, "moved and remembered")
	_check(woman.home == _first, "the other one stays")
	_check(not _state.execute(SetHomeCommand.new(_system, man, _second)), "not into the home they have")
	var other := _spawn(Worker.Gender.MALE, _second)
	_check(not _state.execute(SetHomeCommand.new(_system, woman, _second)), "a full house needs a swap")
	_move(woman, _second, other)
	_check(woman.home == _second and other.home == _first, "they traded places")
	_check(woman.home_chosen and other.home_chosen, "both count as placed")
	_check(man.partner_id == woman.settler_id, "a man and woman put together marry")


func _test_children() -> void:
	_new_world()
	var mother := _spawn(Worker.Gender.FEMALE, _first)
	var child := _spawn(Worker.Gender.MALE, _first, 5)
	child.mother_id = mother.settler_id
	_move(mother, _second)
	_check(child.home == _second, "a child follows a lone parent")

	var father := _spawn(Worker.Gender.MALE, _second)
	child.father_id = father.settler_id
	_move(mother, _first)
	_check(child.home == _second, "a child stays with the other parent")

	var stranger := _spawn(Worker.Gender.MALE, _first, 6)
	father.home = null
	mother.home = _second
	child.home = _second
	var command := _move(mother, _first)
	_check(child.home == _second and command.children_left.has(child), "no child bed: the child stays")
	_check(stranger.home == _first, "the child there is not disturbed")


func _test_game_leaves_them() -> void:
	_new_world()
	var man := _spawn(Worker.Gender.MALE, _second)
	var woman := _spawn(Worker.Gender.FEMALE, _first)
	var social := SocialSystem.new(load("res://data/social.tres"), _state, _system)
	_move(man, _first)
	_move(man, _second)
	social.add_affinity(man, woman, 1000.0)
	woman.home_chosen = true
	social.on_new_day()
	_check(man.home == _second and woman.home == _first, "placed friends are not moved together")
	_state.execute(DemolishBuildingCommand.new(_second.grid_position))
	_check(not man.home_chosen or man.home != null, "a demolished home forgets the choice")


func _test_births() -> void:
	_new_world()
	var mother := _spawn(Worker.Gender.FEMALE, _first, 40)
	var son := _spawn(Worker.Gender.MALE, _first)
	son.mother_id = mother.settler_id
	var def: PopulationDef = (load("res://data/population.tres") as PopulationDef).duplicate()
	def.birth_chance_per_day = 1.0
	def.newcomer_chance_per_day = 0.0
	var population := PopulationSystem.new(def, _state, _system, _unit, func() -> float: return 1000.0)
	population.on_new_day()
	_check(_system.workers.size() == 2, "no baby between a parent and a grown child")
	son.mother_id = 0
	population.on_new_day()
	_check(_system.workers.size() == 3, "unrelated adults can have one")


func _test_save() -> void:
	_new_world()
	var man := _spawn(Worker.Gender.MALE, _first)
	_move(man, _second)
	var written := SaveWorkerSerializer.write_workers(_system, _state)
	_check(written[0]["home_chosen"] == true, "the choice is saved")


func _test_list() -> void:
	_new_world()
	var old := _spawn(Worker.Gender.MALE, _first, 40)
	var young := _spawn(Worker.Gender.FEMALE, null, 18)
	var by_age := SettlerList.sorted(_system.workers, SettlerList.Column.AGE)
	_check(by_age[0] == young and by_age[1] == old, "youngest first")
	_check(SettlerList.sorted(_system.workers, SettlerList.Column.AGE, true)[0] == old, "reversed")
	_check(SettlerList.sorted(_system.workers, SettlerList.Column.HOME)[0] == young, "homeless first")
	_check(SettlerList.cell(young, SettlerList.Column.HOME) == "Homeless", "homeless text")


func _test_ui() -> void:
	_new_world()
	var man := _spawn(Worker.Gender.MALE, _first)
	var woman := _spawn(Worker.Gender.FEMALE, null)
	var picker := HomePicker.new()
	root.add_child(picker)
	picker.setup(_state, _system)
	picker.show_worker(man)
	_check(picker.item_count == 2 and picker.get_item_text(1) == "%s (free bed)" % _second.display_name, "one other house offered")
	picker.choose(1)
	_check(man.home == _second, "picking moves them")
	woman.home = null

	var move_in := ResidentPicker.new(_state, _system, _second)
	root.add_child(move_in)
	_check(move_in.item_count == 2, "the homeless woman can move in")
	move_in.choose(1)
	_check(woman.home == _second, "she moved in")

	var list := (load("res://ui/SettlerListPanel.tscn") as PackedScene).instantiate() as SettlerListPanel
	root.add_child(list)
	list.setup(_system)
	list.open()
	var clicked: Array[Worker] = []
	list.settler_clicked.connect(func(who: Worker) -> void: clicked.append(who))
	_check(list.name_buttons().size() == 2, "one row per settler")
	list.header(SettlerList.Column.NAME).pressed.emit()
	var expected := SettlerList.sorted(_system.workers, SettlerList.Column.NAME, true)
	_check(list.name_buttons()[0].text == expected[0].display_name, "clicking the sorted column turns it round")
	list.name_buttons()[0].pressed.emit()
	_check(clicked == [expected[0]], "clicking a name sends the settler")


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		printerr("FAIL: " + what)

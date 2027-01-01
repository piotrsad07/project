extends SceneTree
## "Fill all workplaces" (AutoAssign): who counts as best, when the player is asked, the order
## places are filled in, how many settlers stay free, and the pop-up.
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_auto_assign.gd

var _failures: int = 0
var _unit: UnitDef = load("res://data/units/worker.tres")
var _terrain: TerrainCatalog = load("res://data/terrain_catalog.tres")
var _burning: PassionDef = load("res://data/passions/burning.tres")


class World:
	var state: GameState
	var system: WorkerSystem


func _initialize() -> void:
	WorkerProfiles.neutral_stats = true   # random traits would change the numbers
	_test_places_and_keeps_two_free()
	_test_builders_keep_nobody_free()
	_test_ties_ask_nothing()
	_test_question_and_choice()
	_test_level_beats_passion()
	_test_stopped_and_employed()
	_test_dialog.call_deferred()


func _make_world(settlers: int) -> World:
	var world := World.new()
	world.state = GameState.new(MapData.new(40, 20))
	var service := PathfindingService.new(world.state, _terrain)
	world.system = WorkerSystem.new(world.state, service)
	for i in settlers:
		var worker := world.system.spawn_worker_at(_unit, Vector2i(2 + i, 15))
		worker.skills.passions.clear()
		worker.traits.clear()
	return world


func _build(world: World, id: String, cell: Vector2i) -> PlacedBuilding:
	return world.state.add_building(load("res://data/buildings/%s.tres" % id), cell)


func _count(world: World, building: PlacedBuilding) -> int:
	return world.state.assigned_workers(building).size()


func _fill(world: World, choices: Dictionary = {}) -> int:
	return AutoAssign.apply(world.state, AutoAssign.plan(world.state, world.system, choices))


func _test_places_and_keeps_two_free() -> void:
	var world := _make_world(5)
	var sawmill := _build(world, "sawmill", Vector2i(2, 2))
	var farm := _build(world, "farmhouse", Vector2i(12, 2))
	_check(_fill(world) == 3, "5 settlers: 3 are placed and 2 stay free")
	_check(_count(world, farm) == 2 and _count(world, sawmill) == 1, "one each first, then the food job gets the second")


func _test_builders_keep_nobody_free() -> void:
	var world := _make_world(3)
	var farm := _build(world, "farmhouse", Vector2i(2, 2))
	var workshop := _build(world, "workshop", Vector2i(12, 2))
	_check(_fill(world) == 3, "with a builder's workshop that gets a worker nobody is kept free")
	_check(_count(world, workshop) >= 1 and _count(world, farm) >= 1, "workshop and farm are both staffed")
	world = _make_world(3)
	_build(world, "farmhouse", Vector2i(2, 2))
	_build(world, "storehouse", Vector2i(12, 2))
	_check(_fill(world) == 1, "a storehouse alone doesn't lift the reserve: 2 stay free")


func _test_ties_ask_nothing() -> void:
	var world := _make_world(4)
	_build(world, "farmhouse", Vector2i(2, 2))
	_build(world, "sawmill", Vector2i(12, 2))
	_check(AutoAssign.questions(world.state, world.system).is_empty(), "everyone equal: no question")
	for worker in [world.system.workers[0], world.system.workers[1]]:
		for id: StringName in [&"farming", &"craftsmanship"]:
			worker.skills.passions[id] = _burning
	_check(AutoAssign.questions(world.state, world.system).is_empty(), "two equally good settlers: no question")


func _test_question_and_choice() -> void:
	var world := _make_world(4)
	var farm := _build(world, "farmhouse", Vector2i(2, 2))
	var sawmill := _build(world, "sawmill", Vector2i(12, 2))
	var star := world.system.workers[2]
	star.skills.passions[&"farming"] = _burning
	star.skills.passions[&"craftsmanship"] = _burning
	var questions := AutoAssign.questions(world.state, world.system)
	_check(questions.size() == 1 and questions.has(star) and (questions[star] as Array).size() == 2,
			"the one settler best at both jobs is asked about")
	_check(world.state.workplace_of(star) == null, "asking assigns nobody")
	_fill(world, {star: sawmill.type.required_profession})
	_check(world.state.workplace_of(star) == sawmill, "the player's choice is followed")
	_check(_count(world, farm) == 1 and _count(world, sawmill) == 1, "the other place goes to someone else")


func _test_level_beats_passion() -> void:
	var world := _make_world(4)
	var farm := _build(world, "farmhouse", Vector2i(2, 2))
	var keen := world.system.workers[0]
	var skilled := world.system.workers[3]
	keen.skills.passions[&"farming"] = _burning
	skilled.skills.xp[&"farming"] = 100.0
	_check(world.system.best_free_worker(farm) == skilled, "a level counts before a passion")
	_fill(world)
	_check(world.state.workplace_of(skilled) == farm and world.state.workplace_of(keen) == farm,
			"the skilled one, then the keen one")


func _test_stopped_and_employed() -> void:
	var world := _make_world(5)
	var sawmill := _build(world, "sawmill", Vector2i(2, 2))
	var farm := _build(world, "farmhouse", Vector2i(12, 2))
	var first := world.system.workers[0]
	world.state.execute(AssignWorkerCommand.new(first, sawmill))
	farm.set_stop_reason("Paused")
	_fill(world)
	_check(_count(world, farm) == 0, "a stopped workplace is skipped")
	_check(world.state.workplace_of(first) == sawmill, "a settler with a job stays there")


func _test_dialog() -> void:
	var world := _make_world(4)
	_build(world, "farmhouse", Vector2i(2, 2))
	_build(world, "sawmill", Vector2i(12, 2))
	var star := world.system.workers[1]
	star.skills.passions[&"farming"] = _burning
	star.skills.passions[&"craftsmanship"] = _burning
	var dialog := AutoAssignDialog.new()
	root.add_child(dialog)
	var sent: Array[Dictionary] = []
	dialog.chosen.connect(func(picked: Dictionary) -> void: sent.append(picked))
	dialog.ask(world.state, AutoAssign.questions(world.state, world.system))
	_check(world.state.clock.paused, "the game pauses while the question is open")
	var picker := dialog.picker_of(star)
	_check(picker != null and picker.item_count == 2, "the settler's row offers both jobs")
	picker.select(1)
	dialog.confirmed.emit()
	_check(sent.size() == 1 and sent[0][star].display_name == picker.get_item_text(1).get_slice(" (", 0), "Assign sends the picked job")
	_check(not world.state.clock.paused, "the game goes on after Assign")
	dialog.queue_free()
	await _test_jobs_button()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


## The button on the Jobs tab: it asks first, and fills the places after the answer.
func _test_jobs_button() -> void:
	var main: Node = (load("res://scenes/Main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await process_frame
	main.set_process(false)
	var state: GameState = main.game_state
	var system: WorkerSystem = main.worker_system
	var panel: JobsPanel = main.get_node("UI/JobsPanel")
	for worker in system.workers:
		worker.skills.passions.clear()
		worker.traits.clear()
	var star := system.workers[0]
	star.skills.passions[&"farming"] = _burning
	star.skills.passions[&"woodcutting"] = _burning
	var buildings: Array[PlacedBuilding] = []
	for id: String in ["farmhouse", "woodcutter"]:
		var def: BuildingDef = load("res://data/buildings/%s.tres" % id)
		var middle := Vector2i(Vector2(state.map.width, state.map.height) / 2.0)
		buildings.append(state.add_building(def, state.find_building_spot(def, middle)))
	panel.open()
	await process_frame
	var button := _find_button(panel, "Fill all workplaces")
	button.pressed.emit()
	var dialogs := main.find_children("*", "AutoAssignDialog", true, false) + main.find_children("*", "ConfirmationDialog", true, false)
	var dialog: AutoAssignDialog = null
	for node in dialogs:
		if node is AutoAssignDialog:
			dialog = node
	_check(dialog != null and dialog.visible, "the button opens the pop-up")
	_check(state.assigned_workers(buildings[0]).is_empty(), "nobody is placed before the answer")
	dialog.confirmed.emit()
	dialog.hide()
	await process_frame
	_check(state.workplace_of(star) != null, "after Assign the places are filled")
	_check(_find_button(panel, "Fill all workplaces") != null, "the tab is still there")
	main.queue_free()


func _find_button(node: Node, text: String) -> Button:
	if node is Button and (node as Button).text == text and not node.is_queued_for_deletion():
		return node
	for child in node.get_children():
		var found := _find_button(child, text)
		if found != null:
			return found
	return null


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		print("FAIL: ", what)

extends SceneTree
## Checks getting around: names, "Works at", "Lives in" and relatives open what they name,
## the panel arrows, the next idle settler, and the Jobs scroll opening a building.
## Run from the project folder:
##   bash .claude/scripts/godot_locked.sh --headless -s res://tests/test_getting_around.gd

var _failures: int = 0


func _initialize() -> void:
	WorkerProfiles.neutral_stats = true   # random traits would change the numbers
	var main: Node = (load("res://scenes/Main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await process_frame
	main.set_process(false)
	var state: GameState = main.game_state
	var system: WorkerSystem = main.worker_system
	var panel: BuildingPanel = main.get_node("UI/BuildingPanel")
	var settler_panel: SettlerPanel = main.get_node("UI/SettlerPanel")
	var note: VillageNeedsNote = main.get_node("UI/VillageNeedsNote")
	var jobs: JobsPanel = main.get_node("UI/JobsPanel")
	var spot := TestHelpers.find_grass_area(state.map, 14, 6)
	var cutter := state.add_building(load("res://data/buildings/woodcutter.tres"), spot)
	var house := state.add_building(load("res://data/buildings/house.tres"), spot + Vector2i(4, 0))
	var cutter_two := state.add_building(load("res://data/buildings/woodcutter.tres"), spot + Vector2i(8, 0))
	var first: Worker = system.workers[0]
	var second: Worker = system.workers[1]
	state.execute(AssignWorkerCommand.new(first, cutter))
	first.home = house
	second.home = house

	# The building panel's names and arrows.
	main.open_building(cutter)
	_check(panel.shown_building() == cutter, "open_building shows the panel")
	_check(panel.name_links().size() == 1 and panel.name_links()[0].text == first.display_name, "the worker's name is a link")
	panel.name_links()[0].pressed.emit()
	_check(settler_panel.shown_worker() == first and not panel.visible, "the name opens the settler")

	# "Works at" and "Lives in".
	settler_panel.click_card("works_at")
	_check(panel.shown_building() == cutter and not settler_panel.visible, "Works at opens the workplace")
	main.worker_selector.select(first)
	settler_panel.click_card("lives_in")
	_check(panel.shown_building() == house, "Lives in opens the house")
	_check(panel.name_links().size() == 2, "residents are links")
	second.home = null
	main.worker_selector.select(second)
	settler_panel.click_card("lives_in")
	_check(settler_panel.visible and main.building_selector.selected() == null, "a homeless card does nothing")

	# Building arrows: both woodcutters before the house, round at the ends.
	var order := BrowseOrder.by_type(state.buildings)
	_check(order.find(cutter_two) == order.find(cutter) + 1, "buildings are grouped by type")
	_check(order.all(func(b: PlacedBuilding) -> bool: return not b.type.is_pile), "piles are skipped")
	main.open_building(cutter)
	(panel.find_child("Next", true, false) as Button).pressed.emit()
	_check(panel.shown_building() == cutter_two, "next goes to the other woodcutter")
	(panel.find_child("Previous", true, false) as Button).pressed.emit()
	_check(panel.shown_building() == cutter, "and previous goes back")
	for i in order.size():
		(panel.find_child("Next", true, false) as Button).pressed.emit()
	_check(panel.shown_building() == cutter, "the arrows go round")

	# Settler arrows.
	main.worker_selector.select(first)
	(settler_panel.find_child("Next", true, false) as Button).pressed.emit()
	_check(settler_panel.shown_worker() == second, "next settler")
	(settler_panel.find_child("Previous", true, false) as Button).pressed.emit()
	(settler_panel.find_child("Previous", true, false) as Button).pressed.emit()
	_check(settler_panel.shown_worker() == system.workers.back(), "previous goes round to the last one")

	# Relatives.
	system.family.update_couples()
	second.home = house
	system.family.update_couples()
	var partner_id := system.family.partner(first.settler_id)
	if partner_id == 0:
		second.mother_id = first.settler_id
	main.worker_selector.select(first)
	settler_panel.refresh()
	_check(not settler_panel.family_links().is_empty(), "a living relative is a link")
	if not settler_panel.family_links().is_empty():
		settler_panel.family_links()[0].pressed.emit()
		_check(settler_panel.shown_worker() != first and settler_panel.visible, "the relative opens")

	# The Jobs scroll.
	jobs.open()
	jobs.building_clicked.emit(cutter_two)
	_check(not jobs.is_open() and panel.shown_building() == cutter_two, "a Jobs building opens its panel")

	# Next idle settler.
	main.worker_selector.deselect()
	for worker in system.workers:
		worker.state = Worker.State.IDLE
	var idle: Array[Worker] = []
	for worker in system.workers:
		if BrowseOrder.is_idle(worker):
			idle.append(worker)
	_check(not idle.has(first) and idle.size() >= 2, "a settler with a job is not idle")
	var press := InputEventAction.new()
	press.action = &"next_idle_settler"
	press.pressed = true
	main._unhandled_input(press)
	_check(settler_panel.shown_worker() == idle[0], "the key goes to the first idle one")
	main._unhandled_input(press)
	_check(settler_panel.shown_worker() == idle[1], "then the next")

	main.worker_selector.deselect()
	var line := VillageNeeds.Line.new()
	line.key = VillageNeeds.IDLE_KEY
	note.line_clicked.emit(line)
	_check(settler_panel.visible and BrowseOrder.is_idle(settler_panel.shown_worker()), "the idle line goes to one")

	for worker in system.workers:
		worker.state = Worker.State.AT_HOME
	main.worker_selector.deselect()
	main.jump_to_next_idle()
	_check(not settler_panel.visible, "nobody idle, nothing opens")

	print("PASS" if _failures == 0 else "%d FAILED" % _failures)
	quit(_failures)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		printerr("FAILED: " + what)

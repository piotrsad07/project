extends SceneTree
## The building panel on its own (no Main): name and subtitle, Workers / Residents / Storage
## sections, the buttons going through the commands, the three request signals, live refresh and
## closing when the building is removed.
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_building_panel.gd

var _failures: int = 0
var _unit: UnitDef = load("res://data/units/worker.tres")
var _house: BuildingDef = load("res://data/buildings/house.tres")
var _woodcutter: BuildingDef = load("res://data/buildings/woodcutter.tres")
var _storehouse: BuildingDef = load("res://data/buildings/storehouse.tres")
var _farmhouse: BuildingDef = load("res://data/buildings/farmhouse.tres")
var _wood: ResourceDef = load("res://data/resources/wood.tres")
var _terrain: TerrainCatalog = load("res://data/terrain_catalog.tres")


func _initialize() -> void:
	WorkerProfiles.neutral_stats = true   # random traits would change the numbers
	var state := GameState.new(MapData.new(40, 40))
	var system := WorkerSystem.new(state, PathfindingService.new(state, _terrain))
	system.set_hunger_def(load("res://data/hunger.tres"))
	var panel := BuildingPanel.new()
	root.add_child(panel)
	await process_frame
	panel.setup(state, system)
	_check(not panel.visible, "the panel starts hidden")
	_test_workplace(panel, state, system)
	_test_house(panel, state, system)
	_test_storage(panel, state)
	_test_field_building(panel, state)
	_test_demolish_and_removal(panel, state)
	_test_upgrade(panel, state)
	await _test_places_stepper()
	await _test_copy_settings()
	await _test_builders_stepper()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _test_workplace(panel: BuildingPanel, state: GameState, system: WorkerSystem) -> void:
	var cutter := state.add_building(_woodcutter, Vector2i(20, 5))
	panel.show_building(cutter)
	_check(panel.visible and panel.shown_building() == cutter, "show_building shows the panel")
	_check(panel.name_text() == cutter.display_name, "the name is shown (%s)" % panel.name_text())
	_check(panel.subtitle_text() == "Woodcutter, work area %d tiles" % _woodcutter.work_radius, "subtitle (%s)" % panel.subtitle_text())
	_check(panel.heading_texts() == ["Workers 0 of %d" % _woodcutter.worker_slots, "Stop making at (whole village)", "Storage"], "headings (%s)" % str(panel.heading_texts()))
	_check(panel.button("AutoAssign") != null, "a free slot offers Auto-assign")
	var worker := system.spawn_worker_at(_unit, Vector2i(22, 8))
	panel.button("AutoAssign").pressed.emit()
	_check(state.workplace_of(worker) == cutter, "Auto-assign assigns a free worker")
	panel.refresh()
	_check(panel.worker_row_texts() == ["%s|%s" % [worker.display_name, WorkerText.state_text(worker)]], "the worker row (%s)" % str(panel.worker_row_texts()))
	_check(panel.heading_texts()[0] == "Workers 1 of %d" % _woodcutter.worker_slots, "the count follows (%s)" % panel.heading_texts()[0])
	cutter.set_status("No trees")
	panel.refresh()
	_check(panel.subtitle_text().begins_with("Woodcutter, No trees"), "the status shows in the subtitle (%s)" % panel.subtitle_text())
	panel.unassign_buttons()[0].pressed.emit()
	_check(state.workplace_of(worker) == null, "Unassign takes the worker off")
	panel.refresh()
	_check(panel.worker_row_texts().is_empty(), "the row is gone after a refresh")
	for i in _woodcutter.worker_slots:
		state.execute(AssignWorkerCommand.new(system.spawn_worker_at(_unit, Vector2i(25, 25 + i)), cutter))
	panel.refresh()
	_check(panel.button("AutoAssign") == null, "a full workplace has no Auto-assign")
	_check(panel.button("Close") != null and panel.button("WorkArea") != null and panel.button("Demolish") != null, "buttons of a workplace")
	_check(panel.button("AddField") == null and panel.button("RemoveField") == null, "no field buttons without fields")
	var fired: Array[String] = []
	panel.work_area_requested.connect(func() -> void: fired.append("area"))
	panel.close_requested.connect(func() -> void: fired.append("close"))
	panel.button("WorkArea").pressed.emit()
	panel.button("Close").pressed.emit()
	_check(fired == ["area", "close"], "Set work area and X send their signals (%s)" % str(fired))
	var worker_state: Worker = system.workers[0]
	panel.show_building(null)
	_check(not panel.visible and panel.shown_building() == null, "show_building(null) hides the panel")
	_check(not worker_state.state_changed.is_connected(panel.refresh) and not cutter.status_changed.is_connected(panel.refresh), "the hidden panel does not listen")


func _test_house(panel: BuildingPanel, state: GameState, system: WorkerSystem) -> void:
	var house := state.add_building(_house, Vector2i(5, 5))
	var worker := system.spawn_worker_at(_unit, Vector2i(10, 10))
	worker.home = house
	panel.show_building(house)
	var living := system.workers.filter(func(w: Worker) -> bool: return w.home == house)
	_check(worker in living, "the test worker lives in the house")
	_check(panel.heading_texts() == ["Residents %d of %d" % [living.size(), _house.beds()]], "a house shows residents (%s)" % str(panel.heading_texts()))
	_check("%s|%s" % [worker.display_name, WorkerText.state_text(worker)] in panel.worker_row_texts() and panel.worker_row_texts().size() == living.size(), "a row per resident (%s)" % str(panel.worker_row_texts()))
	_check(panel.unassign_buttons().is_empty() and panel.button("AutoAssign") == null, "residents have no assign buttons")
	_check(panel.storage_texts().is_empty(), "a house has no storage section")
	_check(panel.button("WorkArea") == null, "a house has no work area button")


func _test_storage(panel: BuildingPanel, state: GameState) -> void:
	var store := state.add_building(_storehouse, Vector2i(30, 30))
	store.storage.add_produced(_wood, 14)
	panel.show_building(store)
	var capacity := _storehouse.storage[_wood]
	_check("14 / %d wood" % capacity in panel.storage_texts(), "storage line (%s)" % str(panel.storage_texts()))
	_check(panel.storage_bars().size() == QualityGoods.with_variants(_storehouse.storage.keys()).size(), "a bar per stored resource")
	_check(panel.storage_bars()[0].max_value == capacity or panel.storage_bars()[1].max_value == capacity, "the bar's maximum is the capacity")
	store.storage.add_produced(_wood, 6)
	panel.refresh()
	_check("20 / %d wood" % capacity in panel.storage_texts(), "the storage line follows a refresh (%s)" % str(panel.storage_texts()))
	panel.position.y = 200.0
	panel.refresh()
	var bottom := panel.global_position.y + panel.size.y
	var screen := panel.get_viewport_rect().size.y
	_check(bottom <= screen, "a long storage list stays on the screen (%d of %d)" % [int(bottom), int(screen)])
	panel.position.y = 0.0


func _test_field_building(panel: BuildingPanel, state: GameState) -> void:
	var farm := state.add_building(_farmhouse, Vector2i(10, 20))
	panel.show_building(farm)
	var fired: Array[String] = []
	panel.add_field_requested.connect(func() -> void: fired.append("add"))
	panel.remove_field_requested.connect(func() -> void: fired.append("remove"))
	panel.button("AddField").pressed.emit()
	panel.button("RemoveField").pressed.emit()
	_check(fired == ["add", "remove"], "field buttons send their signals (%s)" % str(fired))
	_check(panel.button("Demolish").theme_type_variation == &"DangerButton", "Demolish uses the danger style")


func _test_demolish_and_removal(panel: BuildingPanel, state: GameState) -> void:
	var cutter := state.add_building(_woodcutter, Vector2i(2, 30))
	panel.show_building(cutter)
	var messages: Array[String] = []
	panel.demolished.connect(func(message: String) -> void: messages.append(message))
	panel.button("Demolish").pressed.emit()
	_check(state.building_at(Vector2i(2, 30)) == null, "Demolish removes the building")
	_check(messages.size() == 1 and messages[0].begins_with("Demolished Woodcutter"), "the demolish message (%s)" % str(messages))
	_check(not panel.visible and panel.shown_building() == null, "the panel closes after Demolish")
	var other := state.add_building(_woodcutter, Vector2i(2, 20))
	panel.show_building(other)
	state.execute(DemolishBuildingCommand.new(other.grid_position))
	_check(not panel.visible and panel.shown_building() == null, "the panel closes when the building is removed elsewhere")


func _check(condition: bool, label: String) -> void:
	if not condition:
		_failures += 1
		push_error("FAIL: " + label)
		print("FAIL: " + label)


func _test_upgrade(panel: BuildingPanel, state: GameState) -> void:
	var house := state.add_building(_house, Vector2i(30, 30))
	panel.show_building(house)
	var upgrade := panel.button("Upgrade")
	_check(upgrade != null and upgrade.disabled and upgrade.tooltip_text.begins_with("Needs "), "a house offers its upgrade, greyed out without goods")
	for store in state.stockpile.warehouses():
		for resource in house.type.upgrade_to.cost:
			store.storage.deposit(resource, house.type.upgrade_to.cost[resource])
	panel.refresh()
	_check(not panel.button("Upgrade").disabled, "enabled once the goods are there")
	panel.button("Upgrade").pressed.emit()
	_check(house.upgrade_site != null, "pressing it starts the upgrade")
	panel.show_building(house)
	_check(panel.button("Upgrade") == null and panel.subtitle_text().ends_with("upgrading"), "no button while upgrading (%s)" % panel.subtitle_text())
	panel.show_building(null)



## A panel on its own empty game, so buildings from other tests don't count as "others".
func _fresh_panel() -> Array:
	var state := GameState.new(MapData.new(40, 40))
	var system := WorkerSystem.new(state, PathfindingService.new(state, _terrain))
	system.set_hunger_def(load("res://data/hunger.tres"))
	var panel := BuildingPanel.new()
	root.add_child(panel)
	panel.setup(state, system)
	return [panel, state, system]


func _test_places_stepper() -> void:
	var game := _fresh_panel()
	var panel: BuildingPanel = game[0]
	var state: GameState = game[1]
	var slots := _woodcutter.worker_slots
	var cutter := state.add_building(_woodcutter, Vector2i(5, 5))
	panel.show_building(cutter)
	_check(panel.button("PlacesDown") != null and not panel.button("PlacesDown").disabled
			and panel.button("PlacesUp") != null and panel.button("PlacesUp").disabled, "all places open: only - works")
	panel.button("PlacesDown").pressed.emit()
	_check(cutter.worker_places() == slots - 1, "- closes a place (%d)" % cutter.worker_places())
	await process_frame   # the panel reshows deferred
	_check(panel.heading_texts()[0] == "Workers 0 of %d" % (slots - 1), "the heading follows (%s)" % panel.heading_texts()[0])
	_check(not panel.button("PlacesUp").disabled, "+ works once a place is closed")
	panel.button("PlacesUp").pressed.emit()
	_check(cutter.worker_places() == slots, "+ opens it again")
	await process_frame
	for i in slots:
		panel.button("PlacesDown").pressed.emit()
		await process_frame
	_check(cutter.worker_places() == 0 and panel.button("PlacesDown").disabled, "- stops at 0 places")
	_check(panel.button("AutoAssign") == null, "no Auto-assign with every place closed")
	var house := state.add_building(_house, Vector2i(20, 20))
	panel.show_building(house)
	_check(panel.button("PlacesDown") == null and panel.button("PlacesUp") == null, "a house has no places row")
	panel.queue_free()


func _test_copy_settings() -> void:
	var game := _fresh_panel()
	var panel: BuildingPanel = game[0]
	var state: GameState = game[1]
	var system: WorkerSystem = game[2]
	var source := state.add_building(_woodcutter, Vector2i(5, 5))
	state.add_building(_farmhouse, Vector2i(30, 30))
	state.add_construction_site(_woodcutter, Vector2i(30, 5))
	panel.show_building(source)
	_check(panel.button("CopySettings") == null, "no copy button without another finished woodcutter")
	var other := state.add_building(_woodcutter, Vector2i(15, 15))
	for i in _woodcutter.worker_slots:
		state.execute(AssignWorkerCommand.new(system.spawn_worker_at(_unit, Vector2i(25, 25 + i)), other))
	var notices: Array[String] = []
	panel.notice.connect(func(message: String) -> void: notices.append(message))
	panel.refresh()
	_check(panel.button("CopySettings") != null, "the copy button appears with another woodcutter")
	state.execute(SetWorkerPlacesCommand.new(source.grid_position, _woodcutter.worker_slots - 1))
	await process_frame
	panel.button("CopySettings").pressed.emit()
	_check(other.worker_places() == source.worker_places(), "copy gives the same open places")
	_check(notices == ["1 settler left their job"], "one settler leaving is told (%s)" % str(notices))
	await process_frame
	notices.clear()
	state.execute(SetWorkerPlacesCommand.new(source.grid_position, _woodcutter.worker_slots))
	await process_frame
	panel.button("CopySettings").pressed.emit()
	_check(other.worker_places() == _woodcutter.worker_slots and notices.is_empty(), "no notice when nobody leaves (%s)" % str(notices))
	await process_frame
	panel.queue_free()


func _test_builders_stepper() -> void:
	var game := _fresh_panel()
	var panel: BuildingPanel = game[0]
	var state: GameState = game[1]
	var start := _woodcutter.max_builders
	var most := maxi(state.rules.max_builders_per_site, start)
	var site := state.add_construction_site(_woodcutter, Vector2i(5, 5))
	panel.show_building(site)
	_check(panel.button("BuildersDown") != null and panel.button("BuildersUp") != null, "a construction site has a builders row")
	panel.button("BuildersDown").pressed.emit()
	_check(site.builder_limit() == start - 1, "- takes a builder away (%d)" % site.builder_limit())
	await process_frame
	for i in most:
		if not panel.button("BuildersUp").disabled:
			panel.button("BuildersUp").pressed.emit()
			await process_frame
	_check(site.builder_limit() == most and panel.button("BuildersUp").disabled, "+ stops at the most (%d)" % site.builder_limit())
	for i in most:
		if not panel.button("BuildersDown").disabled:
			panel.button("BuildersDown").pressed.emit()
			await process_frame
	_check(site.builder_limit() == 1 and panel.button("BuildersDown").disabled, "- stops at 1 (%d)" % site.builder_limit())
	var house := state.add_building(_house, Vector2i(15, 15))
	panel.show_building(house)
	_check(panel.button("BuildersDown") == null, "a finished house has no builders row")
	for store in state.stockpile.warehouses():
		for resource in _house.upgrade_to.cost:
			store.storage.deposit(resource, _house.upgrade_to.cost[resource])
	var storehouse := state.add_building(_storehouse, Vector2i(30, 30))
	for resource in _house.upgrade_to.cost:
		storehouse.storage.deposit(resource, _house.upgrade_to.cost[resource])
	_check(state.execute(UpgradeBuildingCommand.new(house.grid_position)), "the upgrade starts")
	await process_frame
	_check(panel.button("BuildersDown") != null, "an upgrade has a builders row")
	panel.button("BuildersDown").pressed.emit()
	_check(house.upgrade_site.builder_limit() == house.upgrade_site.type.max_builders - 1, "- works on the upgrade site")
	var cutter := state.add_building(_woodcutter, Vector2i(25, 15))
	var move := state.add_move_site(cutter, Vector2i(25, 22), 0)
	panel.show_building(cutter)
	_check(panel.button("BuildersUp") != null, "a move has a builders row")
	panel.button("BuildersUp").pressed.emit()
	_check(move.builder_limit() == start + 1, "+ works on the move site (%d)" % move.builder_limit())
	await process_frame
	panel.queue_free()

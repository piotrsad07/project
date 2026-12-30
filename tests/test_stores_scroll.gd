extends SceneTree
## Checks the Stores scroll's reserve (workshops and selling leave it alone, saving), storage
## fullness, sorting, hiding, the silver line and the card about one good.
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_stores_scroll.gd

const SETTINGS := "user://test_stores_view.cfg"

var _failures: int = 0
var _catalog: ResourceCatalog = load("res://data/resource_catalog.tres")
var _wood: ResourceDef = load("res://data/resources/wood.tres")
var _plank: ResourceDef = load("res://data/resources/plank.tres")
var _wheat: ResourceDef = load("res://data/resources/wheat.tres")
var _storehouse: BuildingDef = load("res://data/buildings/storehouse.tres")
var _sawmill: BuildingDef = load("res://data/buildings/sawmill.tres")


func _initialize() -> void:
	WorkerProfiles.neutral_stats = true
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SETTINGS))
	_test_command_and_save()
	_test_fullness_and_selling()
	_test_workshop_leaves_the_reserve()
	_test_uses()
	await _test_scroll()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SETTINGS))
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _test_command_and_save() -> void:
	var state := GameState.new(MapData.new(8, 8))
	_check(state.reserves.of(_wood) == 0, "nothing is kept back at the start")
	_check(not state.execute(SetReserveCommand.new(_wood, -1)), "no negative reserve")
	_check(state.execute(SetReserveCommand.new(_wood, 30)) and state.reserves.of(_wood) == 30, "the reserve is set")
	var copy := ResourceReserves.new()
	copy.read(JSON.parse_string(JSON.stringify(state.reserves.to_dictionary())), _catalog.find)
	_check(copy.of(_wood) == 30, "the reserve is read back")
	copy.read({}, _catalog.find)
	_check(copy.of(_wood) == 0, "an older save has no reserve")


func _test_fullness_and_selling() -> void:
	var state := GameState.new(MapData.new(30, 20))
	state.rules = load("res://data/game_rules.tres")
	_check(state.stockpile.fullness_percent(_wood) == -1, "no storehouse: no percentage")
	var store := state.add_building(_storehouse, Vector2i(4, 4))
	store.storage.deposit(_wood, 126)
	_check(state.stockpile.fullness_percent(_wood) == 63, "126 of 200 wood is 63%")
	_check(Market.spare_above_keep(state, _wood) == 126 - state.market.keep_of(_wood), "spare is above the market's keep")
	state.execute(SetReserveCommand.new(_wood, 120))
	_check(Market.spare_above_keep(state, _wood) == 6, "the reserve is not for sale")
	state.market.trade_days = 99   # a known village: full prices
	_check(Market.spare_value(state, _catalog) == int(floor(6 * _wood.silver_value * state.rules.market.sell_share + 0.0001)), "silver value of spare goods")
	_check(state.stockpile.can_afford({_wood: 126} as Dictionary[ResourceDef, int]), "building may use the reserve")


func _test_workshop_leaves_the_reserve() -> void:
	var state := GameState.new(MapData.new(30, 20))
	var service := PathfindingService.new(state, load("res://data/terrain_catalog.tres"))
	var system := WorkerSystem.new(state, service)
	var store := state.add_building(_storehouse, Vector2i(4, 4))
	var mill := state.add_building(_sawmill, Vector2i(14, 4))
	var worker: Worker = system.spawn_worker_at(load("res://data/units/worker.tres"), Vector2i(8, 10))
	_check(state.execute(AssignWorkerCommand.new(worker, mill)), "the sawyer is assigned")
	store.storage.deposit(_wood, 50)
	state.execute(SetReserveCommand.new(_wood, 50))
	system.plan_jobs()
	_check(_wood_jobs(system, mill) == 0, "all wood kept back: nothing is ordered")
	system.production.tick(0.1)
	_check(mill.status == "Wood held in reserve", "the sawmill says why: '%s'" % mill.status)
	state.execute(SetReserveCommand.new(_wood, 46))
	system.plan_jobs()
	_check(_wood_jobs(system, mill) == 4, "only the 4 spare wood are ordered")
	# The reserve is raised before anyone picks the order up.
	state.execute(SetReserveCommand.new(_wood, 48))
	var job := system.board.claim_nearest(RefCounted.new(), Vector2i(8, 10), service, 100, false)
	_check(job != null and job.amount == 2, "a claimed order is cut to what is spare")
	system.board.release(job)
	state.execute(SetReserveCommand.new(_wood, 49))
	system.plan_jobs()
	_check(_wood_jobs(system, mill) == 1, "an open order shrinks to what is spare")
	state.execute(SetReserveCommand.new(_wood, 0))
	system.plan_jobs()
	_check(_wood_jobs(system, mill) > 0, "without a reserve the sawmill is supplied again")


## Wood that open orders ask to bring to this building.
func _wood_jobs(system: WorkerSystem, target: PlacedBuilding) -> int:
	var sum := 0
	for job in system.board.open_jobs():
		if job.target == target and job.resource == _wood:
			sum += job.amount
	return sum


func _test_uses() -> void:
	var rules: GameRulesDef = load("res://data/game_rules.tres")
	_check(ResourceUses.makers(_plank).has("Sawmill"), "planks come from the sawmill")
	_check(ResourceUses.users(_wood, rules).has("Sawmill"), "the sawmill uses wood")
	_check(ResourceUses.users(_wood, rules).has("Building"), "wood is used for building")
	_check(ResourceUses.makers(_wheat).has("Fields (wheat)"), "wheat grows on fields")
	_check(ResourceUses.users(_wheat, rules).has("Mill"), "the mill uses wheat")


func _test_scroll() -> void:
	var state := GameState.new(MapData.new(30, 20))
	state.rules = load("res://data/game_rules.tres")
	var store := state.add_building(_storehouse, Vector2i(4, 4))
	store.storage.deposit(_wheat, 90)
	var panel := (load("res://ui/ResourcesPanel.tscn") as PackedScene).instantiate() as ResourcesPanel
	root.add_child(panel)
	await process_frame
	var view := StoresView.new(SETTINGS)
	panel.setup(state.stockpile, _catalog, ResourcePins.new(_catalog, SETTINGS), state, view)
	panel.open()
	_check(panel.listed() == _catalog.resources, "the usual order first")
	_check(panel.fullness_text(_wheat) == "90%", "the row shows the fullness")
	_check(panel.silver_text().begins_with("Spare goods are worth up to "), "the silver line")
	panel.sort_button().pressed.emit()
	_check(panel.listed()[0] == _wheat, "most first puts wheat on top")
	panel.toggle_info(_wheat)
	_check(panel.card_text().contains("Fields (wheat)") and panel.card_text().contains("Mill"), "the card: " + panel.card_text())
	panel.card_button("+").pressed.emit()
	_check(state.reserves.of(_wheat) == _wheat.reserve_step and panel.name_text(_wheat) == "Wheat (keep 10)", "+ keeps back a step")
	panel.card_button("−").pressed.emit()
	_check(state.reserves.of(_wheat) == 0 and panel.card_button("−").disabled, "− takes it off again")
	panel.card_button("Hide from list").pressed.emit()
	_check(not panel.listed().has(_wheat) and panel.hidden_button().text == "Show hidden (1)", "a good can be hidden")
	panel.hidden_button().pressed.emit()
	_check(panel.listed().has(_wheat), "hidden goods can be shown")
	var again := StoresView.new(SETTINGS)
	again.load_or_default()
	_check(again.is_hidden(_wheat) and again.sort_mode == StoresView.Sort.MOST, "sorting and hiding are remembered")
	_check(InputMap.has_action(ResourcesPanel.INFO_ACTION), "the right-click action exists")
	panel.queue_free()


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		printerr("FAIL: " + what)

extends SceneTree
## Mine shaft and coal: the coal resource / deposit / Miner / Mine Shaft definitions, deep deposits
## generated from the seed (deterministic, they line up across world cells), the shaft only
## placeable on a revealed deposit (debug reveal command), production from the deposit until it
## is used up, the Miner being tied to Mining, save data (amounts and the revealed flag, old saves),
## the old generator version being refused, quarry and pits still placing, and the map markers.
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_mine_shaft.gd

var _failures: int = 0
var _coal: ResourceDef = load("res://data/resources/coal.tres")
var _deposit: DepositDef = load("res://data/deposits/coal.tres")
var _shaft: BuildingDef = load("res://data/buildings/mine_shaft.tres")
var _quarry: BuildingDef = load("res://data/buildings/quarry.tres")
var _pit: BuildingDef = load("res://data/buildings/pit.tres")
var _storehouse: BuildingDef = load("res://data/buildings/storehouse.tres")
var _unit: UnitDef = load("res://data/units/worker.tres")
var _terrain: TerrainCatalog = load("res://data/terrain_catalog.tres")
var _skills: SkillCatalog = load("res://data/skill_catalog.tres")
var _professions: ProfessionCatalog = load("res://data/profession_catalog.tres")
var _buildings: BuildingCatalog = load("res://data/building_catalog.tres")
var _settings: MapSettings = load("res://data/default_map_settings.tres")


func _initialize() -> void:
	WorkerProfiles.neutral_stats = true
	_test_definitions()
	_test_generation()
	_test_placement_needs_revealed_deposit()
	_test_production_and_depletion()
	_test_miner_profession()
	_test_save_data()
	await _test_map_markers()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


## A 30x20 grass map with deposit tiles at (10, 10) and (11, 10), 100 coal each (still hidden).
func _make_state() -> GameState:
	var state := GameState.new(MapData.new(30, 20))
	for cell: Vector2i in [Vector2i(10, 10), Vector2i(11, 10)]:
		state.underground.amounts[cell] = 100
		state.underground.kinds[cell] = _deposit
	return state


func _test_definitions() -> void:
	_check(_deposit.yields == _coal and _deposit.amount == 200 and _deposit.hidden_until_researched, "coal deposits hold 200 and stay hidden until revealed")
	_check(_shaft in _buildings.buildings and _shaft.requires_deposit == _deposit, "the mine shaft is in the catalog and needs a coal deposit")
	_check(_shaft.cost.get(load("res://data/resources/wood.tres"), 0) == 60 and _shaft.cost.get(load("res://data/resources/stone.tres"), 0) == 20, "it costs 60 wood and 20 stone")
	_check(_shaft.footprint == Vector2i(2, 2) and _shaft.worker_slots == 2 and _shaft.output == _coal, "2x2, 2 slots, outputs coal")
	_check(_shaft.production.amount == 4 and _shaft.production.interval_seconds == 12.0, "it makes 4 coal every 12 s")
	_check(_shaft.required_profession != null and _shaft.required_profession.id == &"miner" and _shaft.required_profession in _professions.professions, "it needs miners (in the catalog)")
	_check(_storehouse.storage.get(_coal, 0) > 0, "the storehouse stores coal")
	_check(_settings.deep_deposit == _deposit, "the map settings name the coal deposit")


func _test_generation() -> void:
	var area := Rect2i(0, 0, _settings.width, _settings.height)
	var cells := MapGenerator.deposit_cells(_settings, area)
	print("  default cell: %d coal tiles" % cells.size())
	_check(cells.size() > 0, "the start cell has coal deposits")
	_check(MapGenerator.deposit_cells(_settings, area) == cells, "the same seed gives the same deposits")
	var next := Rect2i(_settings.width, 0, _settings.width, _settings.height)
	var both := MapGenerator.deposit_cells(_settings, Rect2i(0, 0, _settings.width * 2, _settings.height))
	var parts := cells + MapGenerator.deposit_cells(_settings, next)
	both.sort()
	parts.sort()
	_check(both == parts, "deposits of two neighbouring cells line up (no seam)")
	var none := _settings.duplicate() as MapSettings
	none.deep_deposit = null
	_check(MapGenerator.deposit_cells(none, area).is_empty(), "no deposit def, no deposits")
	var state := GameState.new(MapData.new(_settings.width, _settings.height))
	state.map_settings = _settings
	state.generate_underground()
	_check(state.underground.amounts.size() == cells.size() and state.underground.amount_at(cells[0]) == 200, "the game state holds them with 200 each")
	_check(state.underground.visible_cells().is_empty(), "hidden deposits are not visible")
	_check(MapGenerator.GENERATOR_VERSION == 7, "the generator version is 7")


func _test_placement_needs_revealed_deposit() -> void:
	var state := _make_state()
	_check(not state.can_place(_shaft, Vector2i(10, 9)), "a shaft on a hidden deposit is refused")
	_check(state.lacks_deposit(_shaft, Vector2i(10, 9)) and GameState.deposit_message(_shaft) == "Needs a prospected coal deposit", "the reason is 'Needs a prospected coal deposit'")
	_check(state.execute(RevealDepositsCommand.new(&"coal")), "the reveal command works")
	_check(not state.execute(RevealDepositsCommand.new(&"coal")), "a second reveal is refused")
	_check(state.can_place(_shaft, Vector2i(10, 9)), "after the reveal a shaft on the deposit is accepted")
	_check(state.can_place(_shaft, Vector2i(11, 10)), "a footprint covering only one deposit tile is accepted")
	_check(not state.can_place(_shaft, Vector2i(2, 2)), "a shaft away from any deposit is still refused")
	_check(state.underground.visible_cells().size() == 2, "revealed deposits become visible")
	_check(state.can_place(_quarry, Vector2i(2, 2)) and state.can_place(_pit, Vector2i(5, 5)), "quarries and pits still place anywhere free")
	StateFactory.add_virtual_warehouse(state, _quarry.cost)
	_check(state.execute(PlaceBuildingCommand.new(_quarry, Vector2i(2, 2))), "(the quarry command is not blocked by the deposit rule)")


func _test_production_and_depletion() -> void:
	var state := _make_state()
	state.underground.reveal(&"coal")
	state.underground.amounts[Vector2i(10, 10)] = 6
	state.underground.amounts[Vector2i(11, 10)] = 0
	var service := PathfindingService.new(state, _terrain)
	var system := WorkerSystem.new(state, service)
	var shaft := state.add_building(_shaft, Vector2i(10, 9))
	var worker := system.spawn_worker_at(_unit, shaft.entrance_cell())
	state.execute(AssignWorkerCommand.new(worker, shaft))
	system.tick(0.6)
	system.tick(12.0)
	_check(shaft.storage.get_amount(_coal) == 4, "one worker: 4 coal after 12 s")
	_check(state.underground.amount_at(Vector2i(10, 10)) == 2, "it came out of the deposit")
	system.tick(12.0)
	_check(shaft.storage.get_amount(_coal) == 6 and state.underground.amount_at(Vector2i(10, 10)) == 0, "the last 2 coal come up, then the deposit is empty")
	system.tick(12.0)
	_check(shaft.storage.get_amount(_coal) == 6 and shaft.status == "Deposit empty", "an empty deposit makes nothing and the shaft says Deposit empty")


func _test_miner_profession() -> void:
	var mining := _skills.find(&"mining")
	_check(_skills.for_profession(_shaft.required_profession) == mining, "miners train Mining")
	var state := _make_state()
	state.underground.reveal(&"coal")
	var system := WorkerSystem.new(state, PathfindingService.new(state, _terrain))
	var shaft := state.add_building(_shaft, Vector2i(10, 9))
	var worker := system.spawn_worker_at(_unit, shaft.entrance_cell())
	state.execute(AssignWorkerCommand.new(worker, shaft))
	_check(worker.profession() == _shaft.required_profession, "the assigned worker is a miner")


func _test_save_data() -> void:
	var state := GameState.new(MapData.new(_settings.width, _settings.height))
	state.map_settings = _settings
	state.generate_underground()
	state.underground.reveal(&"coal")
	var cell: Vector2i = state.underground.amounts.keys()[0]
	state.underground.amounts[cell] = 37
	var data := {"deposits": state.underground.export_amounts(), "prospected": ["coal"]}
	var loaded := GameState.new(MapData.new(_settings.width, _settings.height))
	SaveWorldSerializer.apply_world(data, loaded, _settings)
	_check(loaded.underground.amount_at(cell) == 37 and loaded.underground.is_revealed(_deposit), "a save keeps the amounts and the revealed flag")
	var old := GameState.new(MapData.new(_settings.width, _settings.height))
	SaveWorldSerializer.apply_world({}, old, _settings)
	_check(not old.underground.is_revealed(_deposit) and old.underground.amount_at(cell) == 200, "a save without the keys starts hidden, with full deposits")
	_check(SaveWorldSerializer.read_map({"generator_version": 4}, _settings) == null, "a save from generator version 4 is refused")
	_check(SaveWorldSerializer.read_map({"generator_version": MapGenerator.GENERATOR_VERSION}, _settings) != null, "a save from this generator version loads")


func _test_map_markers() -> void:
	var main: Node = (load("res://scenes/Main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await process_frame
	main.set_process(false)
	var state: GameState = main.get("game_state")
	var view: MapView = main.get_node("MapView")
	var cell: Vector2i = state.underground.amounts.keys()[0]
	_check(not view.shows_deposit_marker(cell), "hidden deposits have no marker")
	state.execute(RevealDepositsCommand.new(&"coal"))
	_check(view.shows_deposit_marker(cell), "a revealed deposit gets a marker")
	main.queue_free()
	await process_frame


func _check(condition: bool, label: String) -> void:
	print(("PASS: " if condition else "FAIL: ") + label)
	if not condition:
		_failures += 1

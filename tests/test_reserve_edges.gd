extends SceneTree
## End-to-end checks of the "keep back" reserve with the WorkerSystem ticking: one and two
## workshops, a storehouse hauler, construction sites, substitutes, a full game save and load,
## and the command's recording.
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_reserve_edges.gd

const WORKER := "res://data/units/worker.tres"

var _failures: int = 0
var _wood: ResourceDef = load("res://data/resources/wood.tres")
var _plank: ResourceDef = load("res://data/resources/plank.tres")
var _clay: ResourceDef = load("res://data/resources/clay.tres")
var _coal: ResourceDef = load("res://data/resources/coal.tres")
var _charcoal: ResourceDef = load("res://data/resources/charcoal.tres")
var _storehouse: BuildingDef = load("res://data/buildings/storehouse.tres")
var _sawmill: BuildingDef = load("res://data/buildings/sawmill.tres")
var _kiln: BuildingDef = load("res://data/buildings/charcoal_kiln.tres")
var _brickworks: BuildingDef = load("res://data/buildings/brickworks.tres")

var _state: GameState
var _system: WorkerSystem
var _store: PlacedBuilding


func _initialize() -> void:
	WorkerProfiles.neutral_stats = true
	_test_one_sawmill(false)
	_test_one_sawmill(true)
	_test_two_workshops()
	_test_site_uses_the_reserve()
	_test_substitutes()
	_test_codec()
	await _test_full_save()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _new_village() -> void:
	_state = GameState.new(MapData.new(40, 30))
	var service := PathfindingService.new(_state, load("res://data/terrain_catalog.tres"))
	_system = WorkerSystem.new(_state, service)
	_store = _state.add_building(_storehouse, Vector2i(4, 4))


func _staff(building: PlacedBuilding) -> void:
	var worker: Worker = _system.spawn_worker_at(load(WORKER), Vector2i(8, 12))
	_check(_state.execute(AssignWorkerCommand.new(worker, building)), "a worker joins the %s" % building.type.display_name)


func _helpers(count: int) -> void:
	for i in count:
		_system.spawn_worker_at(load(WORKER), Vector2i(9 + i, 14))


## Ticks and walks for `seconds`. Returns the lowest amount of `resource` the storehouse held.
func _run(seconds: float, resource: ResourceDef) -> int:
	var lowest := _store.storage.get_amount(resource)
	var passed := 0.0
	while passed < seconds:
		_system.tick(0.05)
		_system.move_workers(0.05)
		passed += 0.05
		lowest = mini(lowest, _store.storage.get_amount(resource))
	return lowest


func _all_of(resource: ResourceDef) -> int:
	var sum := 0
	for building in _state.buildings:
		if not building.is_under_construction():
			sum += building.storage.get_amount(resource)
	for worker in _system.workers:
		if worker.carried_resource == resource:
			sum += worker.carried_amount
	return sum


func _test_one_sawmill(hauler: bool) -> void:
	var who := "storehouse hauler" if hauler else "free helpers"
	_new_village()
	var mill := _state.add_building(_sawmill, Vector2i(14, 4))
	_staff(mill)
	if hauler:
		_staff(_store)
	else:
		_helpers(3)
	_store.storage.deposit(_wood, 57)
	_state.execute(SetReserveCommand.new(_wood, 30))
	var lowest := _run(400.0, _wood)
	_check(lowest == 30, "%s: stores go down to exactly the reserve, lowest %d" % [who, lowest])
	_check(_all_of(_plank) == 13, "%s: the 27 spare wood became 13 planks, got %d" % [who, _all_of(_plank)])
	_check(mill.status == "Wood held in reserve", "%s: the sawmill says why: '%s'" % [who, mill.status])


func _test_two_workshops() -> void:
	for hauler in [false, true]:
		_new_village()
		var mill := _state.add_building(_sawmill, Vector2i(14, 4))
		var kiln := _state.add_building(_kiln, Vector2i(22, 4))
		_staff(mill)
		_staff(kiln)
		if hauler:
			_staff(_store)
			_staff(_store)
		else:
			_helpers(5)
		_store.storage.deposit(_wood, 75)
		_state.execute(SetReserveCommand.new(_wood, 40))
		var lowest := _run(500.0, _wood)
		_check(lowest == 40, "two workshops (hauler %s): lowest wood %d, reserve 40" % [hauler, lowest])
		_check(_all_of(_plank) > 0 and _all_of(_charcoal) > 0, "both made something: %d planks, %d charcoal" % [_all_of(_plank), _all_of(_charcoal)])


func _test_site_uses_the_reserve() -> void:
	_new_village()
	var mill := _state.add_building(_sawmill, Vector2i(14, 4))
	_staff(mill)
	_helpers(4)
	_store.storage.deposit(_wood, 40)
	_state.execute(SetReserveCommand.new(_wood, 40))
	_check(_state.execute(PlaceBuildingCommand.new(_sawmill, Vector2i(24, 4))), "a second sawmill is placed with reserved wood")
	var site := _state.building_at(Vector2i(24, 4))
	var lowest := _run(300.0, _wood)
	_check(lowest == 0, "the site took the reserved wood, lowest %d" % lowest)
	_check(site != null and not site.is_under_construction(), "the site is finished")
	_check(mill.storage.get_amount(_wood) == 0 and _all_of(_plank) == 0, "the working sawmill got none of it")


func _test_substitutes() -> void:
	# Coal all kept back, charcoal free: the brickworks runs on charcoal.
	_new_village()
	var works := _state.add_building(_brickworks, Vector2i(14, 4))
	_staff(works)
	_helpers(4)
	_store.storage.deposit(_clay, 30)
	_store.storage.deposit(_coal, 20)
	_store.storage.deposit(_charcoal, 8)
	_state.execute(SetReserveCommand.new(_coal, 20))
	var lowest := _run(400.0, _coal)
	_check(lowest == 20 and _all_of(_coal) == 20, "kept-back coal is untouched, lowest %d" % lowest)
	_check(_store.storage.get_amount(_charcoal) == 0, "charcoal is used instead")
	# Both kept back (partly): neither drops below its own reserve.
	_new_village()
	works = _state.add_building(_brickworks, Vector2i(14, 4))
	_staff(works)
	_helpers(4)
	_store.storage.deposit(_clay, 60)
	_store.storage.deposit(_coal, 20)
	_store.storage.deposit(_charcoal, 20)
	_state.execute(SetReserveCommand.new(_coal, 15))
	_state.execute(SetReserveCommand.new(_charcoal, 16))
	var coal_low := 999
	var charcoal_low := 999
	for i in 400:
		coal_low = mini(coal_low, _run(1.0, _coal))
		charcoal_low = mini(charcoal_low, _store.storage.get_amount(_charcoal))
	_check(coal_low == 15 and charcoal_low == 16, "each keeps its own reserve: coal %d, charcoal %d" % [coal_low, charcoal_low])
	print("NOTE: status with both held: '%s'" % works.status)
	# Only the stand-in is in the stores, and it is kept back.
	_new_village()
	works = _state.add_building(_brickworks, Vector2i(14, 4))
	_staff(works)
	_helpers(4)
	_store.storage.deposit(_clay, 20)
	_store.storage.deposit(_charcoal, 10)
	_state.execute(SetReserveCommand.new(_charcoal, 10))
	lowest = _run(100.0, _charcoal)
	_check(lowest == 10, "kept-back charcoal is not used as a stand-in, lowest %d" % lowest)
	print("NOTE: status with only charcoal, all held: '%s'" % works.status)


func _test_codec() -> void:
	_new_village()
	var entry := CommandCodec.encode(SetReserveCommand.new(_wood, 30), _state, _system)
	_check(not entry.is_empty(), "the command can be written down: %s" % [entry])
	var parsed: Dictionary = JSON.parse_string(JSON.stringify(entry))
	var command := CommandCodec.decode(parsed, _state, _system, {}) as SetReserveCommand
	_check(command != null and command.resource == _wood and command.amount == 30, "and read back")
	_check(command != null and _state.execute(command) and _state.reserves.of(_wood) == 30, "and played")


func _test_full_save() -> void:
	var main: Node = (load("res://scenes/Main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await process_frame
	main.set_process(false)
	var state: GameState = main.game_state
	_check(state.execute(SetReserveCommand.new(_wood, 35)), "reserve set in a real game")
	state.execute(SetReserveCommand.new(_coal, 5))
	var ctx: SaveContext = main.saves.make_save_context()
	var data: Dictionary = {}
	main.saves.save_paused_free(func(session: GameSession) -> bool:
		data.assign(SaveLoadService.to_dictionary(session, ctx))
		return true)
	var parsed: Dictionary = JSON.parse_string(JSON.stringify(data))
	var loaded := SaveLoadService.from_dictionary(parsed, ctx)
	_check(loaded != null and loaded.state.reserves.of(_wood) == 35 and loaded.state.reserves.of(_coal) == 5, "the reserve survives save and load")
	_check(parsed.has("reserve"), "the save has a 'reserve' key")
	parsed.erase("reserve")
	var old := SaveLoadService.from_dictionary(parsed, ctx)
	_check(old != null and old.state.reserves.of(_wood) == 0, "a save without 'reserve' loads")
	main.queue_free()
	await process_frame


func _check(condition: bool, label: String) -> void:
	print(("PASS: " if condition else "FAIL: ") + label)
	if not condition:
		_failures += 1

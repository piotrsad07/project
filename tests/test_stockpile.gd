extends SceneTree
## Checks the StockpileService: the player's resource total is what their warehouses, piles and
## workplaces (their own products only) hold.
## Deliveries change it, costs are paid from it, several warehouses add up, `changed` is sent
## when it changes, and a demolished warehouse leaves a pile of goods on the ground.
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_stockpile.gd

var _failures: int = 0
var _wood: ResourceDef = load("res://data/resources/wood.tres")
var _stone: ResourceDef = load("res://data/resources/stone.tres")
var _food: ResourceDef = load("res://data/resources/food.tres")
var _house: BuildingDef = load("res://data/buildings/house.tres")
var _unit: UnitDef = load("res://data/units/worker.tres")
var _cutter: BuildingDef = load("res://data/buildings/woodcutter.tres")
var _store: BuildingDef = load("res://data/buildings/storehouse.tres")
var _pile: BuildingDef = load("res://data/buildings/pile.tres")
var _road: RoadDef = load("res://data/roads/dirt_road.tres")
var _rules: GameRulesDef = load("res://data/game_rules.tres")
var _terrain: TerrainCatalog = load("res://data/terrain_catalog.tres")


func _initialize() -> void:
	WorkerProfiles.neutral_stats = true   # random traits would change the numbers
	_test_data()
	_test_total_counts_only_warehouses()
	_test_warehouses_add_up()
	_test_site_supplied_from_a_workplace()
	_test_delivery_increases_the_total()
	_test_costs_are_paid_from_warehouses()
	_test_not_enough_in_total_fails_cleanly()
	_test_commands_use_the_stockpile()
	_test_add_and_room()
	_test_signal_on_changes()
	_test_signal_once_per_command()
	_test_refund_goes_to_the_other_warehouses()
	_test_demolished_warehouse_leaves_a_pile()
	_test_pile_faces_the_old_door()
	_test_pile_overflow_and_no_warehouse_left()
	_test_pile_is_take_only()
	_test_spend_takes_from_piles_first()
	_test_last_warehouse_gone_pile_pays_for_a_new_one()
	_test_workers_prefer_pile_jobs()
	_test_new_warehouse_empties_piles_at_once()
	_test_no_worker_means_nothing_is_promised()
	_test_workers_empty_a_pile_and_it_disappears()
	_test_pile_stays_while_a_job_needs_it()
	await _test_starting_pile_and_resources_panel()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _state(width: int = 30, height: int = 14) -> GameState:
	var state := GameState.new(MapData.new(width, height))
	state.rules = _rules
	return state


func _test_data() -> void:
	_check(_store.is_warehouse and not _cutter.is_warehouse and not _house.is_warehouse, "the storehouse is a warehouse; the woodcutter and house are not")
	_check(_pile.is_pile and not _pile.is_warehouse and _pile.footprint == Vector2i(1, 1), "the pile is a 1x1 pile, not a warehouse")
	_check(_rules.pile_type == _pile, "the rules say which building is left behind")
	var start: StartSettings = load("res://data/start_settings.tres")
	_check(start.starting_pile == _pile, "the game starts with a pile")
	var holds_nothing := _pile.storage.is_empty()
	_check(holds_nothing, "the pile definition itself has no storage: the goods are put in when it is placed")


func _test_total_counts_only_warehouses() -> void:
	var state := _state()
	_check(state.stockpile.total(_wood) == 0 and not state.stockpile.can_afford({_wood: 1}), "no warehouse: nothing, nothing affordable")
	var cutter := state.add_building(_cutter, Vector2i(2, 2))
	cutter.storage.add_produced(_wood, 15)
	_check(state.stockpile.total(_wood) == 15, "wood waiting at a woodcutter counts")
	cutter.storage.add_produced(_stone, 1)
	_check(state.stockpile.total(_stone) == 0, "something it does not make does not count")
	_check(state.stockpile.spend({_wood: 15}) and cutter.storage.get_amount(_wood) == 0, "and it can be paid with")
	state.remove_building(cutter)
	var store := state.add_building(_store, Vector2i(20, 8))
	_check(state.stockpile.total(_wood) == 0, "a new empty warehouse counts 0")
	store.storage.add_produced(_wood, 50)
	_check(state.stockpile.total(_wood) == 50, "50 wood stored in the warehouse: 50")
	store.storage.reserve_take(_wood, 20)
	_check(state.stockpile.total(_wood) == 30, "20 wood promised to a pickup job are not counted")
	store.storage.cancel_reserved_take(_wood, 20)
	_check(state.stockpile.total(_wood) == 50, "a cancelled job gives them back")
	state.remove_building(store)
	_check(state.stockpile.total(_wood) == 0 and state.stockpile.warehouses().is_empty(), "a removed warehouse no longer counts")


## No storehouse at all: a site is supplied straight from the woodcutter.
func _test_site_supplied_from_a_workplace() -> void:
	var state := _state()
	var service := PathfindingService.new(state, _terrain)
	var system := WorkerSystem.new(state, service)
	var cutter := state.add_building(_cutter, Vector2i(2, 2))
	system.spawn_worker(_unit, state.add_building(_house, Vector2i(8, 8)))
	cutter.storage.add_produced(_wood, 40)
	var site := state.add_construction_site(_house, Vector2i(20, 8))
	TestHelpers.run_until(system, func() -> bool: return not site.is_under_construction(), 300.0)
	_check(not site.is_under_construction(), "a house is built from the woodcutter's wood")
	_check(cutter.storage.get_amount(_wood) == 40 - _house.cost[_wood], "the wood came out of the woodcutter")


func _test_warehouses_add_up() -> void:
	var state := _state()
	var first := state.add_building(_store, Vector2i(2, 2))
	var second := state.add_building(_store, Vector2i(10, 2))
	first.storage.add_produced(_wood, 120)
	second.storage.add_produced(_wood, 70)
	second.storage.add_produced(_stone, 30)
	_check(state.stockpile.total(_wood) == 190, "wood in two warehouses adds up (120 + 70)")
	_check(state.stockpile.total(_stone) == 30 and state.stockpile.total(_food) == 0, "other resources are counted separately")
	_check(state.stockpile.warehouses().size() == 2 and state.stockpile.warehouses()[0] == first and state.stockpile.warehouses()[1] == second, "the service lists both, oldest first")


func _test_delivery_increases_the_total() -> void:
	var state := _state()
	var service := PathfindingService.new(state, _terrain)
	var system := WorkerSystem.new(state, service)
	var cutter := state.add_building(_cutter, Vector2i(2, 2))
	var store := state.add_building(_store, Vector2i(20, 8))
	system.spawn_worker(_unit, state.add_building(_house, Vector2i(8, 8)))
	cutter.storage.add_produced(_wood, 20)
	var totals: Array[int] = []
	state.stockpile.changed.connect(func() -> void: totals.append(state.stockpile.total(_wood)))
	_check(state.stockpile.total(_wood) == 20, "(setup) the 20 wood at the woodcutter counts")
	system.plan_jobs()
	var worker := system.workers[0]
	worker.try_claim(system.board, service)
	_walk(worker, system, service)   # picks up 10 wood
	_check(state.stockpile.total(_wood) == 10, "goods on the worker's back are not counted")
	_walk(worker, system, service)   # delivers
	_check(state.stockpile.total(_wood) == 20, "after the delivery the total is 20 again")
	_check(store.storage.get_amount(_wood) == 10 and totals.has(20), "the warehouse holds it and the signal told the UI")
	worker.try_claim(system.board, service)
	_walk(worker, system, service)
	_walk(worker, system, service)
	_check(state.stockpile.total(_wood) == 20, "a second delivery raises it to 20")


func _test_costs_are_paid_from_warehouses() -> void:
	var state := _state()
	var first := state.add_building(_store, Vector2i(2, 2))
	var second := state.add_building(_store, Vector2i(10, 2))
	first.storage.add_produced(_wood, 60)
	second.storage.add_produced(_wood, 50)
	second.storage.add_produced(_stone, 40)
	_check(state.stockpile.can_afford({_wood: 100, _stone: 40}), "110 wood and 40 stone can pay for 100 wood and 40 stone")
	_check(state.stockpile.spend({_wood: 100, _stone: 10}), "spending works")
	_check(first.storage.get_amount(_wood) == 0 and second.storage.get_amount(_wood) == 10, "it took from the first warehouse first, then the second")
	_check(state.stockpile.total(_wood) == 10 and state.stockpile.total(_stone) == 30, "the totals went down by the cost")
	second.storage.reserve_take(_wood, 10)
	_check(not state.stockpile.spend({_wood: 5}) and second.storage.get_amount(_wood) == 10, "goods promised to a pickup job can't be spent")


func _test_not_enough_in_total_fails_cleanly() -> void:
	var state := _state()
	var first := state.add_building(_store, Vector2i(2, 2))
	var second := state.add_building(_store, Vector2i(10, 2))
	first.storage.add_produced(_wood, 30)
	second.storage.add_produced(_wood, 30)
	second.storage.add_produced(_stone, 5)
	var signals: Array[int] = []
	state.stockpile.changed.connect(func() -> void: signals.append(1))
	_check(not state.stockpile.can_afford({_wood: 61}), "61 wood is more than the 60 in total")
	_check(not state.stockpile.spend({_wood: 61}), "spend returns false")
	_check(not state.stockpile.spend({_wood: 20, _stone: 6}), "one resource short is enough to refuse everything")
	_check(state.stockpile.total(_wood) == 60 and state.stockpile.total(_stone) == 5, "nothing was taken from anywhere")
	_check(signals.is_empty(), "and no signal was sent")
	_check(not state.stockpile.spend({_wood: -5}) and state.stockpile.total(_wood) == 60, "a negative cost is refused")
	var missing := state.stockpile.missing({_wood: 70, _stone: 5, _food: 3})
	_check(_same(missing, {_wood: 10, _food: 3}), "missing() says what is short: 10 wood, 3 food")
	_check(state.stockpile.spend({_wood: 60, _stone: 5}) and state.stockpile.total(_wood) == 0, "spending exactly everything works")


func _test_commands_use_the_stockpile() -> void:
	var state := _state()
	var store := state.add_building(_store, Vector2i(2, 2))
	store.storage.add_produced(_wood, 100)
	_check(state.execute(PlaceBuildingCommand.new(_house, Vector2i(10, 5))), "a house can be built from warehouse goods")
	_check(store.storage.get_amount(_wood) == 100 and state.stockpile.total(_wood) == 70, "its 30 wood are reserved for the site, not taken out of the warehouse yet")
	_check(state.can_afford(_house), "(GameState.can_afford reads the stockpile)")
	store.storage.take_reserved(_wood, 0)
	var poor := _state()
	var empty_store := poor.add_building(_store, Vector2i(2, 2))
	empty_store.storage.add_produced(_wood, 20)
	_check(not poor.execute(PlaceBuildingCommand.new(_house, Vector2i(10, 5))) and poor.building_at(Vector2i(10, 5)) == null, "with 20 wood a 30 wood house is refused")
	_check(empty_store.storage.get_amount(_wood) == 20, "and nothing was taken")
	_check(poor.execute(PlaceRoadCommand.new(_road, Vector2i(5, 5))) and empty_store.storage.get_amount(_wood) == 20 - _road.cost[_wood], "a road tile is paid from the warehouse too")


func _test_add_and_room() -> void:
	var state := _state()
	var first := state.add_building(_store, Vector2i(2, 2))
	var second := state.add_building(_store, Vector2i(10, 2))
	_check(state.stockpile.can_store({_wood: 400}) and not state.stockpile.can_store({_wood: 401}), "two storehouses have room for 400 wood")
	var leftover := state.stockpile.add({_wood: 250})
	_check(leftover.is_empty() and first.storage.get_amount(_wood) == 200 and second.storage.get_amount(_wood) == 50, "adding fills the first warehouse, then the next")
	leftover = state.stockpile.add({_wood: 200, _stone: 10})
	_check(_same(leftover, {_wood: 50}) and state.stockpile.total(_wood) == 400, "what doesn't fit is handed back (50 wood)")
	_check(state.stockpile.room_for({_wood: 5}).is_empty(), "no room left for wood")
	var cmd := AddResourcesCommand.new({_wood: 5})
	_check(not state.execute(cmd), "the debug add is refused when there is no room")
	var empty := _state()
	_check(not empty.execute(AddResourcesCommand.new({_wood: 5})), "and when there is no warehouse at all")
	var cmd2 := AddResourcesCommand.new({_wood: 100, _stone: 5})
	_check(state.execute(cmd2) and _same(cmd2.stored, {_stone: 5}), "a partly fitting add stores only what fits")


func _test_signal_on_changes() -> void:
	var state := _state()
	var heard: Array[int] = [0]
	state.stockpile.changed.connect(func() -> void: heard[0] += 1)
	var store := state.add_building(_store, Vector2i(20, 8))
	_check(heard[0] == 1, "placing a warehouse sends the signal")
	store.storage.add_produced(_wood, 30)
	_check(heard[0] == 2, "goods arriving in a warehouse send it")
	store.storage.reserve_take(_wood, 10)
	_check(heard[0] == 3, "promising goods to a job sends it (the total drops)")
	store.storage.cancel_reserved_take(_wood, 10)
	_check(heard[0] == 4, "giving the promise back sends it")
	store.storage.reserve_take(_wood, 10)
	store.storage.take_reserved(_wood, 10)
	_check(heard[0] == 6, "a worker picking the goods up sends it")
	store.storage.reserve_space(_wood, 10)
	store.storage.receive_reserved(_wood, 10)
	_check(heard[0] == 7, "a worker delivering sends it")
	var before := heard[0]
	var cutter := state.add_building(_cutter, Vector2i(2, 2))
	cutter.storage.add_produced(_wood, 5)
	cutter.storage.reserve_take(_wood, 5)
	cutter.storage.take_reserved(_wood, 5)
	_check(heard[0] > before, "producer storage changes send it too")
	before = heard[0]
	state.remove_building(store)
	_check(heard[0] == before + 1, "removing a warehouse sends it")
	store.storage.add_produced(_wood, 1)
	_check(heard[0] == before + 1, "a removed warehouse is no longer listened to")


func _test_signal_once_per_command() -> void:
	var state := _state()
	var first := state.add_building(_store, Vector2i(2, 2))
	var second := state.add_building(_store, Vector2i(10, 2))
	first.storage.add_produced(_wood, 50)
	second.storage.add_produced(_wood, 50)
	var heard: Array[int] = [0]
	state.stockpile.changed.connect(func() -> void: heard[0] += 1)
	state.stockpile.spend({_wood: 80, _stone: 0})
	_check(heard[0] == 1, "spending from two warehouses sends the signal once")
	state.stockpile.add({_wood: 40, _stone: 10})
	_check(heard[0] == 2, "adding several resources sends it once")
	var nothing: Dictionary[ResourceDef, int] = {}
	state.stockpile.add(nothing)
	_check(heard[0] == 2, "adding nothing sends nothing")


func _test_refund_goes_to_the_other_warehouses() -> void:
	var state := _state()
	var keep := state.add_building(_store, Vector2i(2, 2))
	var gone := state.add_building(_store, Vector2i(10, 2))
	keep.storage.add_produced(_wood, 10)
	_check(state.execute(DemolishBuildingCommand.new(Vector2i(10, 2))), "demolishing a warehouse works")
	_check(state.stockpile.total(_wood) == 50 and state.stockpile.total(_stone) == 20, "the refund (40 wood, 20 stone) went into the warehouse that is left")
	_check(not state.buildings.has(gone) and state.buildings.size() == 1, "and no pile appeared, the empty warehouse left nothing")


func _test_demolished_warehouse_leaves_a_pile() -> void:
	var state := _state()
	var keep := state.add_building(_store, Vector2i(2, 2))
	var gone := state.add_building(_store, Vector2i(10, 2))
	gone.storage.add_produced(_wood, 90)
	gone.storage.add_produced(_food, 7)
	var command := DemolishBuildingCommand.new(Vector2i(10, 2))
	_check(state.execute(command), "demolished")
	var pile := command.pile
	_check(pile != null and state.buildings.has(pile) and pile.type == _pile, "a pile was left behind")
	_check(pile.grid_position == gone.entrance_cell() - gone.door_direction() and pile.cells().size() == 1, "it is 1x1, on the tile just inside the old door")
	_check(pile.storage.get_amount(_wood) == 90 and pile.storage.get_amount(_food) == 7, "it holds everything the warehouse held (90 wood, 7 food)")
	_check(state.stockpile.total(_wood) == 40 + 90 and keep.storage.get_amount(_wood) == 40, "the total counts the other warehouse (the 40 wood refund) and the pile (90): 130")
	_check(state.building_at(pile.grid_position) == pile, "the tile is taken by the pile")
	var goods := state.add_building(_cutter, Vector2i(2, 8))
	goods.storage.add_produced(_wood, 20)
	var producer := DemolishBuildingCommand.new(Vector2i(2, 8))
	var before := state.buildings.size()
	_check(state.execute(producer) and producer.pile == null and state.buildings.size() == before - 1, "a demolished woodcutter loses its goods and leaves no pile")


func _test_pile_faces_the_old_door() -> void:
	for rotation in [0, 90, 180, 270]:
		var state := _state()
		state.add_building(_store, Vector2i(2, 2))
		var gone := state.add_building(_store, Vector2i(12, 6), rotation)
		gone.storage.add_produced(_wood, 10)
		var door := gone.entrance_cell()
		var command := DemolishBuildingCommand.new(gone.grid_position)
		_check(state.execute(command) and command.pile != null, "rotation %d: demolished, pile left" % rotation)
		_check(command.pile.entrance_cell() == door, "rotation %d: the pile's entrance is the old entrance tile %s" % [rotation, door])


func _test_pile_overflow_and_no_warehouse_left() -> void:
	var state := _state()
	var only := state.add_building(_store, Vector2i(10, 2))
	only.storage.add_produced(_wood, 30)
	var command := DemolishBuildingCommand.new(Vector2i(10, 2))
	_check(state.execute(command), "demolishing the only warehouse works")
	_check(state.stockpile.warehouses().is_empty() and state.stockpile.total(_wood) == 70, "no warehouse left: the pile's 70 wood still count")
	var pile := command.pile
	_check(pile != null and pile.storage.get_amount(_wood) == 30 + 40 and pile.storage.get_amount(_stone) == 20, "the pile holds the stored wood and the refund that had nowhere to go (70 wood, 20 stone)")
	var full := _state()
	var keep := full.add_building(_store, Vector2i(2, 2))
	keep.storage.add_produced(_wood, 190)
	var gone := full.add_building(_store, Vector2i(10, 2))
	gone.storage.add_produced(_wood, 5)
	var second := DemolishBuildingCommand.new(Vector2i(10, 2))
	full.execute(second)
	_check(keep.storage.get_amount(_wood) == 200 and second.pile.storage.get_amount(_wood) == 5 + 30, "a refund that only partly fits fills the warehouse and the rest goes to the pile")


func _test_pile_is_take_only() -> void:
	var state := _state()
	state.add_building(_store, Vector2i(2, 2))
	var gone := state.add_building(_store, Vector2i(10, 2))
	gone.storage.add_produced(_wood, 20)
	var command := DemolishBuildingCommand.new(Vector2i(10, 2))
	state.execute(command)
	var pile := command.pile
	_check(not state.execute(DemolishBuildingCommand.new(pile.grid_position)), "a pile can't be demolished")
	_check(pile.storage.free_space(_wood) == 0, "a pile has no room to put things in")
	var service := PathfindingService.new(state, _terrain)
	var system := WorkerSystem.new(state, service)
	var cutter := state.add_building(_cutter, Vector2i(2, 8))
	cutter.storage.add_produced(_wood, 10)
	system.plan_jobs()
	var targets_pile := false
	for job in system.board.open_jobs():
		targets_pile = targets_pile or job.target == pile or job.target == cutter
	_check(not targets_pile, "no job delivers into a pile or a producer")
	_check(state.stockpile.warehouses().size() == 1 and not state.stockpile.warehouses().has(pile), "a pile is not a warehouse")
	_check(state.stockpile.piles().has(pile), "but the service knows it as a pile")


func _pile_with(state: GameState, wood: int, stone: int = 0) -> PlacedBuilding:
	var goods: Dictionary[ResourceDef, int] = {}
	if wood > 0:
		goods[_wood] = wood
	if stone > 0:
		goods[_stone] = stone
	return state.add_pile(_pile, Vector2i(20, 4), 0, goods)


func _test_spend_takes_from_piles_first() -> void:
	var state := _state()
	var store := state.add_building(_store, Vector2i(2, 2))
	store.storage.add_produced(_wood, 100)
	var pile := _pile_with(state, 30, 5)
	_check(state.stockpile.total(_wood) == 130 and state.stockpile.total(_stone) == 5, "piles and warehouses add up (130 wood, 5 stone)")
	_check(state.stockpile.spend({_wood: 20}), "spending 20 wood works")
	_check(pile.storage.get_amount(_wood) == 10 and store.storage.get_amount(_wood) == 100, "it came out of the pile, the warehouse is untouched")
	_check(state.stockpile.spend({_wood: 50, _stone: 5}), "a bigger cost works too")
	_check(pile.storage.get_amount(_wood) == 0 and pile.storage.get_amount(_stone) == 0 and store.storage.get_amount(_wood) == 60, "the pile gave all it had (10 wood, 5 stone), the warehouse the other 40 wood")
	var short := state.stockpile.spend({_wood: 61})
	_check(not short and state.stockpile.total(_wood) == 60, "more than the pool holds still fails cleanly")
	var heard: Array[int] = [0]
	state.stockpile.changed.connect(func() -> void: heard[0] += 1)
	var other := _pile_with(state, 10)
	other.storage.add_produced(_wood, 0)
	_check(heard[0] >= 1, "a new pile sends the signal")
	var before := heard[0]
	other.storage.reserve_take(_wood, 5)
	_check(heard[0] == before + 1 and state.stockpile.total(_wood) == 60 - 5 + 10 - 0, "goods promised from a pile are not counted, and the signal fires")


func _test_last_warehouse_gone_pile_pays_for_a_new_one() -> void:
	var state := _state()
	var only := state.add_building(_store, Vector2i(10, 2))
	only.storage.add_produced(_wood, 100)
	only.storage.add_produced(_stone, 30)
	var command := DemolishBuildingCommand.new(Vector2i(10, 2))
	state.execute(command)
	_check(state.stockpile.warehouses().is_empty() and state.stockpile.total(_wood) == 140, "no warehouse, but the pile holds 140 wood (100 + 40 refund)")
	_check(state.can_afford(_store), "so a new storehouse (80 wood, 40 stone) can be afforded")
	_check(state.execute(PlaceBuildingCommand.new(_store, Vector2i(2, 2))), "and built")
	_check(command.pile.storage.get_amount(_wood) == 140 and state.stockpile.total(_wood) == 60 and state.stockpile.total(_stone) == 10, "its materials are reserved: the pile still holds 140 wood, but only 60 wood and 10 stone are spendable")


func _test_workers_prefer_pile_jobs() -> void:
	var state := _state()
	var service := PathfindingService.new(state, _terrain)
	var system := WorkerSystem.new(state, service)
	var keep := state.add_building(_store, Vector2i(2, 2))
	var cutter := state.add_building(_cutter, Vector2i(4, 8))
	cutter.storage.add_produced(_wood, 10)
	var gone := state.add_building(_store, Vector2i(22, 8))
	gone.storage.add_produced(_stone, 10)
	system.spawn_worker(_unit, state.add_building(_house, Vector2i(5, 11)))
	var command := DemolishBuildingCommand.new(Vector2i(22, 8))
	state.execute(command)
	system.plan_jobs()
	var jobs := system.board.open_jobs()
	var has_cutter_job := false
	var has_pile_job := false
	for job in jobs:
		has_cutter_job = has_cutter_job or job.source == cutter
		has_pile_job = has_pile_job or job.source == command.pile
	_check(has_cutter_job and has_pile_job and jobs[0].target == keep, "(setup) a woodcutter job right next to the worker, a pile job far away")
	var worker := system.workers[0]
	worker.try_claim(system.board, service)
	_check(worker.job != null and worker.job.source == command.pile, "the worker takes the far pile job before the near woodcutter job")
	worker.release_job(system.board)
	worker.try_claim(system.board, service)
	_check(worker.job.source == command.pile, "every time, while pile jobs are open")


func _test_new_warehouse_empties_piles_at_once() -> void:
	var state := _state()
	var service := PathfindingService.new(state, _terrain)
	var system := WorkerSystem.new(state, service)
	var only := state.add_building(_store, Vector2i(18, 8))
	only.storage.add_produced(_wood, 20)
	var command := DemolishBuildingCommand.new(Vector2i(18, 8))
	state.execute(command)
	system.plan_jobs()
	_check(system.board.open_jobs().is_empty(), "(setup) with no warehouse there is nowhere to carry the pile")
	var cutter := state.add_building(_cutter, Vector2i(2, 8))
	cutter.storage.add_produced(_wood, 10)
	state.add_building(_store, Vector2i(2, 2))
	var jobs := system.board.open_jobs()
	var from_pile := 0
	for job in jobs:
		if job.source == command.pile and job.resource == _wood:
			from_pile += job.amount
		_check(job.source != cutter, "placing a warehouse does not post the woodcutter's jobs early")
	_check(from_pile == 60, "placing a new warehouse posts the hauling jobs of the pile at once (all 60 wood: 20 + the 40 refund)")


func _test_no_worker_means_nothing_is_promised() -> void:
	var state := _state()
	var service := PathfindingService.new(state, _terrain)
	var system := WorkerSystem.new(state, service)
	var gone := state.add_building(_store, Vector2i(18, 8))
	gone.storage.add_produced(_wood, 50)
	state.execute(DemolishBuildingCommand.new(Vector2i(18, 8)))
	var before := state.stockpile.total(_wood)
	state.add_building(_store, Vector2i(2, 2))
	system.tick(100.0)
	_check(not system.board.open_jobs().is_empty() and system.workers.is_empty(), "(setup) haul requests exist, but there is no worker")
	_check(state.stockpile.total(_wood) == before and before == 90, "the total is untouched: all 90 wood are still counted and spendable")
	_check(state.stockpile.spend({_wood: 90}), "and can all be spent on a building")
	system.tick(100.0)
	var wood_requests := 0
	for job in system.board.open_jobs():
		if job.resource == _wood:
			wood_requests += 1
	_check(wood_requests == 0, "the requests for the spent wood are dropped (the unspent stone stays requested)")


func _test_workers_empty_a_pile_and_it_disappears() -> void:
	var state := _state()
	var service := PathfindingService.new(state, _terrain)
	var system := WorkerSystem.new(state, service)
	var keep := state.add_building(_store, Vector2i(2, 2))
	var gone := state.add_building(_store, Vector2i(18, 8))
	gone.storage.add_produced(_wood, 25)
	system.spawn_worker(_unit, state.add_building(_house, Vector2i(8, 8)))
	var command := DemolishBuildingCommand.new(Vector2i(18, 8))
	state.execute(command)
	var pile := command.pile
	var worker := system.workers[0]
	_check(state.stockpile.total(_wood) == 40 + 25, "(setup) the refund and the pile count: 65 wood")
	system.plan_jobs()
	var loads: Array[int] = []
	for job in system.board.open_jobs():
		loads.append(job.amount)
		_check(job.source == pile and job.target == keep, "a job carries goods from the pile to the warehouse")
	loads.sort()
	_check(str(loads) == "[5, 10, 10]", "wood goes in loads of up to 10, the last one smaller: %s" % [loads])
	var guard := 0
	while not system.board.open_jobs().is_empty() and guard < 50:
		guard += 1
		worker.try_claim(system.board, service)
		_walk(worker, system, service)
		_walk(worker, system, service)
	_check(pile.storage.get_amount(_wood) == 0, "workers carried every bit of wood out of the pile")
	_check(state.stockpile.total(_wood) == 40 + 25 and keep.storage.get_amount(_wood) == 40 + 25, "all 65 wood are now inside the warehouse")
	_check(state.buildings.has(pile), "the pile stays until the next planning pass")
	system.tick(100.0)
	_check(not state.buildings.has(pile) and state.building_at(pile.grid_position) == null, "an empty pile with no jobs disappears")


func _test_pile_stays_while_a_job_needs_it() -> void:
	var state := _state()
	var service := PathfindingService.new(state, _terrain)
	var system := WorkerSystem.new(state, service)
	var keep := state.add_building(_store, Vector2i(2, 2))
	var gone := state.add_building(_store, Vector2i(18, 8))
	gone.storage.add_produced(_wood, 10)
	system.spawn_worker(_unit, state.add_building(_house, Vector2i(8, 8)))
	var command := DemolishBuildingCommand.new(Vector2i(18, 8))
	state.execute(command)
	var pile := command.pile
	system.plan_jobs()
	_check(system.board.open_jobs().size() == 1, "(setup) one load of 10 wood")
	var worker := system.workers[0]
	worker.try_claim(system.board, service)
	_check(pile.storage.get_amount(_wood) == 10 and not pile.storage.is_empty(), "claimed, but still in the pile")
	system.tick(100.0)
	_check(state.buildings.has(pile), "a pile with goods is not removed")
	_walk(worker, system, service)   # picks up the 10 wood: the pile is empty now
	_check(pile.storage.is_empty() and worker.state == Worker.State.TO_TARGET, "the worker took the last load and is on the way")
	system.tick(100.0)
	_check(state.buildings.has(pile), "an empty pile stays while the worker is still carrying its goods")
	var before := state.stockpile.total(_wood)
	_walk(worker, system, service)   # delivers
	_check(state.stockpile.total(_wood) == before + 10 and keep.storage.get_amount(_wood) == 40 + 10, "the delivery puts the 10 wood back into the total (carried goods are not counted meanwhile)")
	system.tick(100.0)
	_check(not state.buildings.has(pile), "once the job is done the empty pile disappears")


func _test_starting_pile_and_resources_panel() -> void:
	var main: Node = (load("res://scenes/Main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await process_frame
	var state: GameState = main.game_state
	var start: StartSettings = load("res://data/start_settings.tres")
	_check(state.stockpile.warehouses().is_empty() and state.stockpile.piles().size() == 1, "a new game starts with one pile and no warehouse")
	var pile := state.stockpile.piles()[0]
	_check(pile.type == start.starting_pile and pile.type.is_pile, "it is the pile from the start settings")
	var all_there := true
	for resource in start.starting_amounts:
		all_there = all_there and state.stockpile.total(resource) == start.starting_amounts[resource] \
				and pile.storage.get_amount(resource) == start.starting_amounts[resource]
	_check(all_there, "it holds the starting amounts")
	var panel: ResourcesPanel = main.get_node("UI/ResourcesPanel")
	var wood: int = start.starting_amounts[_wood]
	var stone: int = start.starting_amounts[_stone]
	_check(panel.total_text(_wood) == str(wood) and panel.total_text(_stone) == str(stone), "the Resources panel shows them: %s wood, %s stone" % [panel.total_text(_wood), panel.total_text(_stone)])
	var service: PathfindingService = main.pathfinding
	_check(service.is_entrance_open(pile), "the pile's door is free")
	state.execute(PlaceBuildingCommand.new(_house, state.find_building_spot(_house, Vector2i(5, 5)) as Vector2i))
	_check(panel.total_text(_wood) == str(wood - 30) and pile.storage.get_amount(_wood) == wood, "placing a house reserves 30 wood (the pile still holds it all): %s" % panel.total_text(_wood))
	var system: WorkerSystem = main.worker_system
	_check(system.board.open_jobs().is_empty(), "with no warehouse nothing is carried anywhere")
	var spot: Variant = state.find_building_spot(_store, Vector2i(5, 12))
	var warehouse := state.add_building(_store, spot as Vector2i)
	_check(not system.board.open_jobs().is_empty() and system.board.open_jobs()[0].source == pile and system.board.open_jobs()[0].target == warehouse, "building a storehouse posts jobs that carry the pile's goods into it")
	_check(state.stockpile.total(_wood) == wood - 30 and panel.total_text(_wood) == str(wood - 30), "posted jobs promise nothing: the panel is unchanged: %s" % panel.total_text(_wood))
	var worker := system.workers[0]
	_check(worker.try_claim(system.board, service), "a worker claims a job")
	var promised := state.stockpile.total(_wood)
	_check(promised == wood - 40 and panel.total_text(_wood) == str(wood - 40), "only its load (10 wood) is promised: %s" % panel.total_text(_wood))
	warehouse.storage.add_produced(_wood, 25)   # like a worker's delivery
	_check(panel.total_text(_wood) == str(wood - 40 + 25), "a delivery changes the panel at once: %s" % panel.total_text(_wood))
	main.queue_free()
	await process_frame


## True if both lists hold the same amounts (order does not matter).
func _same(a: Dictionary, b: Dictionary) -> bool:
	if a.size() != b.size():
		return false
	for key in a:
		if not b.has(key) or b[key] != a[key]:
			return false
	return true


## Pretends the worker walked its whole route.
func _walk(worker: Worker, system: WorkerSystem, service: PathfindingService) -> void:
	if worker.route.is_empty():
		return
	worker.tile = worker.route[-1]
	worker.on_route_finished(system.board, service)


func _check(condition: bool, label: String) -> void:
	print(("PASS: " if condition else "FAIL: ") + label)
	if not condition:
		_failures += 1

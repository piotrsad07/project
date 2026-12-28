extends SceneTree
## Village-wide orders: the wish reminder, one priority for everyone, the automatic welcome
## (rules, bed and food), saving, older saves and the controls in the game.
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_village_orders.gd

var _failures: int = 0
var _house: BuildingDef = load("res://data/buildings/house.tres")
var _storehouse: BuildingDef = load("res://data/buildings/storehouse.tres")
var _unit: UnitDef = load("res://data/units/worker.tres")
var _terrain: TerrainCatalog = load("res://data/terrain_catalog.tres")
var _hunger: HungerDef = load("res://data/hunger.tres")
var _catalog: ResourceCatalog = load("res://data/resource_catalog.tres")


class World:
	extends RefCounted
	var state: GameState
	var system: WorkerSystem
	var population: PopulationSystem
	var needs: VillageNeeds
	var meals: float = 1000.0


func _initialize() -> void:
	_test_priorities()
	_test_rules()
	_test_welcome_bed_and_food()
	_test_wish_line()
	_test_save()
	await _test_in_game()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _world() -> World:
	var world := World.new()
	world.state = GameState.new(MapData.new(30, 20))
	world.state.rules = load("res://data/game_rules.tres")
	world.system = WorkerSystem.new(world.state, PathfindingService.new(world.state, _terrain))
	var def := load("res://data/population.tres").duplicate() as PopulationDef
	def.newcomer_chance_per_day = 1.0
	def.birth_chance_per_day = 0.0
	world.population = PopulationSystem.new(def, world.state, world.system, _unit, func() -> float: return world.meals)
	world.needs = VillageNeeds.new()
	world.needs.setup(world.state, world.system, load("res://data/village_needs.tres"), _hunger, _catalog)
	world.needs.set_population(world.population)
	return world


func _test_priorities() -> void:
	var world := _world()
	var first := world.system.spawn_worker_at(_unit, Vector2i(2, 16))
	var second := world.system.spawn_worker_at(_unit, Vector2i(3, 16))
	world.state.execute(SetWorkPriorityCommand.new(first, WorkPriorities.Kind.HAUL, 3))
	_check(world.state.execute(SetVillagePriorityCommand.new(world.system, WorkPriorities.Kind.HAUL, 1)), "set for everyone")
	_check(first.priorities.level_of(WorkPriorities.Kind.HAUL) == 1 and second.priorities.level_of(WorkPriorities.Kind.HAUL) == 1,
			"all settlers have it, also over their own choice")
	var later := world.system.spawn_worker_at(_unit, Vector2i(4, 16))
	_check(later.priorities.level_of(WorkPriorities.Kind.HAUL) == 1, "newcomers start with it")
	_check(later.priorities.level_of(WorkPriorities.Kind.BUILD) == WorkPriorities.DEF.build, "other kinds stay default")
	_check(not world.state.execute(SetVillagePriorityCommand.new(world.system, WorkPriorities.Kind.HAUL, 9)), "bad level refused")


func _test_rules() -> void:
	var world := _world()
	var orders := world.state.village_orders
	var person := world.system.spawn_worker_at(_unit, Vector2i(2, 16))
	person.skills.passions.clear()
	_check(not orders.is_promising(person), "off takes nobody")
	orders.welcome = VillageOrders.Welcome.ANYONE
	_check(orders.is_promising(person), "anyone")
	orders.welcome = VillageOrders.Welcome.PASSION
	_check(not orders.is_promising(person), "no passion")
	var skill: SkillDef = _unit.skills.skills[0]
	person.skills.passions[skill.id] = load("res://data/passions/interested.tres")
	_check(orders.is_promising(person), "has a passion")
	orders.welcome = VillageOrders.Welcome.BURNING
	_check(not orders.is_promising(person), "interested is not burning")
	person.skills.passions[skill.id] = load("res://data/passions/burning.tres")
	_check(orders.is_promising(person), "burning passion")


func _test_welcome_bed_and_food() -> void:
	var world := _world()
	world.state.execute(SetAutoWelcomeCommand.new(VillageOrders.Welcome.ANYONE))
	world.state.add_building(_house, Vector2i(8, 4))
	world.population.on_new_day()
	_check(world.state.stranger == null and world.system.workers.size() == 1, "welcomed on arrival")
	world = _world()
	world.state.add_building(_house, Vector2i(8, 4))
	world.population.on_new_day()
	world.meals = 0.0
	_check(world.state.stranger != null, "off: they wait")
	world.state.execute(SetAutoWelcomeCommand.new(VillageOrders.Welcome.ANYONE))
	_check(world.state.stranger != null and world.population.welcome_blocker() == "food is low", "little food: they wait")
	_check(world.needs.lines().any(func(line: VillageNeeds.Line) -> bool: return line.text == "Stranger waits: food is low"),
			"the note says why")
	world.meals = 1000.0
	world.population.on_new_day()
	_check(world.state.stranger == null and world.system.workers.size() == 1, "welcomed when there is food again")
	world = _world()
	world.state.add_building(_house, Vector2i(8, 4))
	world.population.on_new_day()
	for i in 2:
		world.system.spawn_worker_at(_unit, Vector2i(2 + i, 16), Worker.Gender.MALE)
	world.system.settle_homeless()
	world.state.execute(SetAutoWelcomeCommand.new(VillageOrders.Welcome.ANYONE))
	_check(world.state.stranger != null and world.population.welcome_blocker() == "no free bed", "no bed: they wait")


func _test_wish_line() -> void:
	var world := _world()
	world.state.add_building(_storehouse, Vector2i(8, 4))
	var resource: ResourceDef = world.state.rules.life.wish_goods.keys()[0]
	world.state.life.wishes.append({"id": 1, "who": "Odette", "resource": String(resource.id), "amount": 2})
	world.needs.tick(10.0)
	var find := func() -> Array: return world.needs.all_lines().filter(
			func(line: VillageNeeds.Line) -> bool: return line.key == VillageNeeds.WISH_KEY)
	_check(find.call().is_empty(), "not affordable: no line")
	world.state.stockpile.add({resource: 2} as Dictionary[ResourceDef, int])
	world.needs.tick(10.0)
	_check(find.call().size() == 1 and find.call()[0].text == "Odette's wish can be granted" and find.call()[0].is_clickable(),
			"the reminder shows")
	world.state.execute(GrantWishCommand.new(0))
	_check(find.call().is_empty(), "gone once granted, without waiting")


func _test_save() -> void:
	var orders := VillageOrders.new()
	orders.welcome = VillageOrders.Welcome.BURNING
	orders.priorities[WorkPriorities.Kind.CLEAR] = 0
	var again := VillageOrders.new()
	again.read(JSON.parse_string(JSON.stringify(orders.to_dictionary())))
	_check(again.welcome == VillageOrders.Welcome.BURNING and again.priorities == orders.priorities, "round trip")
	var old := VillageOrders.new()
	old.read({})
	_check(old.welcome == VillageOrders.Welcome.OFF and old.priorities.is_empty(), "older saves: off, nothing set")


func _test_in_game() -> void:
	var main: Node = (load("res://scenes/Main.tscn") as PackedScene).instantiate()
	main.set("autosave_def", AutosaveDef.new())
	root.add_child(main)
	await process_frame
	await process_frame
	var state: GameState = main.game_state
	main.population.def = main.population.def.duplicate()
	main.population.def.newcomer_chance_per_day = 1.0
	main.population.def.meals_per_settler = 0.0
	main.population.def.birth_chance_per_day = 0.0
	# Three houses: the homeless founders fill two of them.
	for i in 3:
		var spot: Variant = state.find_building_spot(_house, Vector2i(int(state.map.width / 2.0), int(state.map.height / 2.0)))
		state.add_building(_house, spot as Vector2i)
	main.population.on_new_day()
	_check(state.stranger != null, "a stranger waits")
	if state.stranger != null:
		var before: int = main.worker_system.workers.size()
		main.popups.show_stranger()
		main.stranger_scroll.welcome_choice().chosen.emit(VillageOrders.Welcome.ANYONE)
		_check(state.stranger == null and main.worker_system.workers.size() == before + 1
				and not main.stranger_scroll.is_open(), "choosing on the parchment welcomes and closes it")
		main.step_frame(0)
		_check(not state.messages.entries.is_empty(), "the news is logged")
	_check(state.village_orders.to_dictionary()["welcome"] == "anyone", "the rule is set and saved by name")
	main.pause_watch.begin_frame()
	var settlers: int = main.worker_system.workers.size()
	main.population.on_new_day()
	_check(state.stranger == null and main.worker_system.workers.size() == settlers + 1
			and not main.pause_watch.wants_pause([&"stranger"] as Array[StringName]), "an automatic welcome does not pause")
	main._jobs_panel.open()
	await process_frame
	var haul: Button = main._jobs_panel._everyone_buttons[WorkPriorities.Kind.HAUL]
	haul.pressed.emit()
	_check(haul.text == "Haul 3" and main.worker_system.workers.all(func(worker: Worker) -> bool:
			return worker.priorities.level_of(WorkPriorities.Kind.HAUL) == 3), "the Everyone button sets all")
	main.queue_free()
	await process_frame


func _check(passed: bool, label: String) -> void:
	if not passed:
		_failures += 1
		printerr("FAILED: ", label)

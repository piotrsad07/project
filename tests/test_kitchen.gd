extends SceneTree
## Stage 8 kitchen: ale at the tavern, the dishes a skilled baker invents, and mushrooms under
## the trees after autumn rain.
## Run: bash .claude/scripts/godot_locked.sh --headless -s res://tests/test_kitchen.gd

var _failures: int = 0
var _terrain: TerrainCatalog = load("res://data/terrain_catalog.tres")
var _unit: UnitDef = load("res://data/units/worker.tres")
var _rules: GameRulesDef = load("res://data/game_rules.tres")
var _bakery: BuildingDef = load("res://data/buildings/bakery.tres")
var _hut: BuildingDef = load("res://data/buildings/forager_hut.tres")
var _tavern: BuildingDef = load("res://data/buildings/tavern.tres")
var _flour: ResourceDef = load("res://data/resources/flour.tres")
var _bread: ResourceDef = load("res://data/resources/bread.tres")
var _apple: ResourceDef = load("res://data/resources/apple.tres")
var _apple_pie: ResourceDef = load("res://data/resources/apple_pie.tres")
var _honey: ResourceDef = load("res://data/resources/honey.tres")
var _ale: ResourceDef = load("res://data/resources/ale.tres")
var _mushrooms: ResourceDef = load("res://data/resources/mushrooms.tres")


func _initialize() -> void:
	WorkerProfiles.neutral_stats = true   # random traits would change the numbers
	_test_ale_at_the_tavern()
	_test_dishes()
	_test_mushrooms()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


class World:
	var state: GameState
	var service: PathfindingService
	var system: WorkerSystem


func _make_world(map: MapData, goods: Dictionary[ResourceDef, int] = {}) -> World:
	var world := World.new()
	world.state = StateFactory.with_goods(map, goods)
	world.state.rules = _rules
	world.state.clock = GameClock.new(load("res://data/game_clock.tres"))
	world.service = PathfindingService.new(world.state, _terrain)
	world.system = WorkerSystem.new(world.state, world.service)
	return world


func _worker_at(world: World, building: PlacedBuilding, assign: bool = true) -> Worker:
	var worker := world.system.spawn_worker_at(_unit, building.entrance_cell())
	if assign:
		world.state.execute(AssignWorkerCommand.new(worker, building))
	return worker


func _test_ale_at_the_tavern() -> void:
	var world := _make_world(MapData.new(30, 20), {_ale: 1})
	world.system.set_routine_def(load("res://data/daily_routine.tres"))
	var tavern := world.state.add_building(_tavern, Vector2i(5, 5))
	var first := _worker_at(world, tavern, false)
	var second := _worker_at(world, tavern, false)
	world.system.routine.tavern_visited.emit(first, tavern)
	_check(world.state.stockpile.total(_ale) == 0, "an evening at the tavern drinks one ale")
	_check(first.moments.any(func(m: Dictionary) -> bool: return m["text"] == "A mug of ale"), "and is remembered")
	world.system.routine.tavern_visited.emit(second, tavern)
	_check(second.moments.is_empty(), "no ale, no mug")


func _test_dishes() -> void:
	var world := _make_world(MapData.new(30, 20))
	var bakery := world.state.add_building(_bakery, Vector2i(5, 5))
	var baker := _worker_at(world, bakery)
	bakery.storage.add_produced(_flour, 4)
	bakery.storage.add_produced(_apple, 2)
	_check(Dishes.known(world.state, bakery).is_empty(), "a new baker knows no dish")
	_check(Dishes.pick(world.state, bakery, 1) == null, "so bakes the plain loaf")
	var skill: SkillDef = load("res://data/skills/craftsmanship.tres")
	baker.skills.add_xp(skill, skill.xp_per_level * 5.0)
	_check(Dishes.known(world.state, bakery).size() == 1, "at level 5 the apple pie is invented")
	_check(world.state.messages.entries.any(func(e: MessageEntry) -> bool: return "apple pie" in e.text), "and told")
	for i in 400:
		baker.tile = bakery.entrance_cell()
		world.system.tick(0.1)
		if bakery.storage.get_amount(_apple_pie) > 0:
			break
	_check(bakery.storage.get_amount(_apple_pie) == 1, "with an apple inside the bakery bakes a pie")
	_check(bakery.storage.get_amount(_apple) == 1, "which uses the apple")
	_check(ResourceUses.users(_apple, _rules).has("Bakery"), "the bakery is listed as using apples")
	_check(_bakery.side_goods.has(_apple_pie) and not WorkOrders.outputs_of(_bakery).has(_apple_pie), "a dish does not count for the bread limit")
	_check(_bakery.storage.get(_honey, 0) > 0, "the bakery has room for honey")


func _test_mushrooms() -> void:
	var map := MapData.new(30, 20)
	map.set_tile(8, 8, MapData.Tile.TREE)
	var world := _make_world(map)
	var service := world.system.workplaces.mushrooms
	var cell := Vector2i(8, 8)
	var clock := world.state.clock
	var hours := float(clock.def.hours_per_day)
	var wet_day := -1
	var dry_day := -1
	for day in range(2, 400):
		clock.total_hours = (day - 1) * hours + 8.0
		if clock.season().id != &"autumn":
			continue
		if service.are_up() and wet_day < 0:
			wet_day = day
		elif not service.are_up() and dry_day < 0:
			dry_day = day
	_check(wet_day > 0 and dry_day > 0, "autumn has days with and without mushrooms")
	clock.total_hours = (dry_day - 1) * hours + 8.0
	_check(service.bush_at(cell) == null, "none on a dry day")
	clock.total_hours = (wet_day - 1) * hours + 8.0
	_check(service.bush_at(cell) != null, "mushrooms under the tree after rain")
	var hut := world.state.add_building(_hut, Vector2i(2, 2))
	var forager := _worker_at(world, hut)
	for i in 100:
		world.system.tick(0.1)
		if forager.task is PickBerriesTask:
			break
	_check(forager.task is PickBerriesTask and forager.task.label() == "Going to mushrooms", "the forager sets off for the mushrooms")
	if forager.state == Worker.State.TO_BUSH:
		forager.tile = forager.route[-1]
		forager.on_route_finished(world.system.board, world.service)
	for i in 100:
		world.system.tick(0.1)
		if forager.carried_resource == _mushrooms:
			break
	_check(forager.carried_resource == _mushrooms and forager.carried_amount == 3, "and carries 3 home")
	_check(service.bush_at(cell) == null, "a tree gives them once a day")
	_check(world.state.map.get_tile(cell.x, cell.y) == MapData.Tile.TREE, "the tree still stands")


func _check(ok: bool, what: String) -> void:
	if ok:
		print("  ok: ", what)
	else:
		_failures += 1
		print("  FAIL: ", what)

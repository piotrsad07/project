extends SceneTree
## Tools: a tool wears a day for each day in a tool job; a worn one slows work to 60% and is swapped
## for a new one from the storehouse; jobs without tools never wear; the save keeps the wear; the
## Blacksmith makes tools from wood and stone; the Village needs note warns.
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_tools.gd

var _failures: int = 0
var _def: ToolDef = load("res://data/tools.tres")
var _rules: GameRulesDef = load("res://data/game_rules.tres")
var _wood: ResourceDef = load("res://data/resources/wood.tres")
var _stone: ResourceDef = load("res://data/resources/stone.tres")
var _smithy: BuildingDef = load("res://data/buildings/smithy.tres")
var _unit: UnitDef = load("res://data/units/worker.tres")
var _terrain: TerrainCatalog = load("res://data/terrain_catalog.tres")


func _initialize() -> void:
	WorkerProfiles.neutral_stats = true
	_test_wear_and_penalty()
	_test_replace()
	_test_smithy()
	_test_hauled_in_small_loads()
	_test_save()
	_test_village_needs()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


class World:
	var state: GameState
	var system: WorkerSystem
	var smithy: PlacedBuilding
	var smith: Worker


## A finished smithy with its smith inside, and `goods` in a virtual warehouse.
func _world(goods: Dictionary[ResourceDef, int]) -> World:
	var world := World.new()
	world.state = StateFactory.with_goods(MapData.new(20, 20), goods)
	var rules := GameRulesDef.new()
	rules.tools = _def
	world.state.rules = rules
	world.system = WorkerSystem.new(world.state, PathfindingService.new(world.state, _terrain))
	world.smithy = world.state.add_building(_smithy, Vector2i(4, 4))
	world.system.spawn_worker_at(_unit, world.smithy.entrance_cell())
	world.smith = world.system.workers[0]
	world.state.assign_worker(world.smith, world.smithy)
	return world


func _test_wear_and_penalty() -> void:
	var world := _world({})
	var worker := world.smith
	_check(worker.tool_left == _def.work_days, "a new settler has a new tool")
	_check(is_equal_approx(worker.tool_work_multiplier(), 1.0), "a new tool has no penalty")
	var fresh := worker.work_speed_multiplier()
	ToolSystem.wear_day(world.system.workers)
	_check(worker.tool_left == _def.work_days - 1, "a day in a tool job wears it by one")
	for i in _def.work_days:
		ToolSystem.wear_day(world.system.workers)
	_check(worker.has_worn_tool() and WorkerText.tool_text(worker) == "Worn out", "it wears out")
	_check(worker.work_speed_multiplier() < fresh * 0.7, "a worn tool slows work")
	world.state.unassign_worker(worker)
	_check(not worker.uses_tool() and is_equal_approx(worker.tool_work_multiplier(), 1.0), "a hauler needs no tool")
	worker.tool_left = 2
	ToolSystem.wear_day(world.system.workers)
	_check(worker.tool_left == 2, "a hauler wears nothing")
	_check(_rules.tools == _def, "the game uses the tool rules")


func _test_replace() -> void:
	var tools := _def.resource
	var world := _world({})
	world.smith.tool_left = 0
	ToolSystem.replace_worn(world.system.workers, world.state.stockpile)
	_check(world.smith.has_worn_tool(), "no tools stored: stays worn")
	world.state.stockpile.add({tools: 2})
	world.system.tick(WorkerSystem.CLAIM_INTERVAL)
	_check(world.smith.tool_left > 0.0 and world.state.stockpile.total(tools) == 1, "one new tool is taken")


func _test_smithy() -> void:
	var world := _world({_wood: 3, _stone: 3})
	world.smithy.storage.add_produced(_wood, 2)
	world.smithy.storage.add_produced(_stone, 2)
	world.smith.state = Worker.State.AT_WORKPLACE
	for i in 700:
		world.system.tick(0.1)
	_check(world.smithy.storage.get_amount(_def.resource) == 2, "2 wood and 2 stone made 2 tools (%d)" % world.smithy.storage.get_amount(_def.resource))


func _test_hauled_in_small_loads() -> void:
	var world := _world({})
	world.state.add_building(load("res://data/buildings/storehouse.tres"), Vector2i(10, 4))
	world.smithy.storage.add_produced(_def.resource, 2)
	world.system.plan_jobs()
	_check(world.system.board.unrequested_goods(world.smithy, _def.resource) == 0, "2 tools are enough for a haul")


func _test_save() -> void:
	var world := _world({})
	world.smith.tool_left = 2
	var data := SaveWorkerSerializer.write_workers(world.system, world.state)
	_check(data[0]["tool_left"] == 2, "the save keeps the wear")


func _test_village_needs() -> void:
	var world := _world({})
	world.state.clock = GameClock.new(load("res://data/game_clock.tres"))
	world.smith.tool_left = 0
	var needs := VillageNeeds.new()
	needs.setup(world.state, world.system, load("res://data/village_needs.tres"), load("res://data/hunger.tres"), load("res://data/resource_catalog.tres"))
	_check(needs.lines().any(func(line: VillageNeeds.Line) -> bool: return line.key == "worn_tools"), "the note warns")


func _check(condition: bool, text: String) -> void:
	if not condition:
		_failures += 1
	print(("ok: " if condition else "FAIL: ") + text)

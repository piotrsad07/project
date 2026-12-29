extends SceneTree
## Quality tiers: the chances by crafter level, the same seed giving the same items, a smithy
## making them, goods kept for trade, limits, and old saves with "fine" goods.

var _failures: int = 0
var _tools: ToolDef = load("res://data/tools.tres")
var _catalog: ResourceCatalog = load("res://data/resource_catalog.tres")
var _smithy: BuildingDef = load("res://data/buildings/smithy.tres")
var _unit: UnitDef = load("res://data/units/worker.tres")
var _terrain: TerrainCatalog = load("res://data/terrain_catalog.tres")


func _initialize() -> void:
	WorkerProfiles.neutral_stats = true
	_test_chances()
	_test_smithy()
	_test_trade_and_limits()
	_test_saves()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _rolls(level: int, dice_seed: int, count: int) -> Array[ResourceDef]:
	var rng := RandomNumberGenerator.new()
	rng.seed = dice_seed
	var result: Array[ResourceDef] = []
	for i in count:
		result.append(QualityGoods.roll(_tools.resource, level, rng))
	return result


func _test_chances() -> void:
	var quality := QualityGoods.def()
	for level in quality.levels:
		var sum := 0.0
		for tier in quality.tiers:
			_check(tier.chances.size() == quality.levels.size(), "%s has a chance per level" % tier.id)
			sum += tier.chance_at(level, quality.levels)
		_check(sum <= 100.0, "level %d chances stay within 100" % level)
	var master := QualityGoods.tier(&"masterwork")
	_check(is_equal_approx(master.chance_at(150, quality.levels), 50.0), "50% masterwork at 150")
	_check(is_equal_approx(master.chance_at(115, quality.levels), 19.0), "chances slide between levels")
	_check(_rolls(0, 1, 100).all(func(good: ResourceDef) -> bool: return good == _tools.resource),
			"level 0 makes only plain")
	var top := _rolls(150, 1, 1000)
	var masters := top.count(QualityGoods.best_first(_tools.resource)[0])
	_check(masters > 440 and masters < 560 and not _tools.resource in top, "about half masterworks at 150")
	_check(_rolls(100, 7, 50) == _rolls(100, 7, 50), "the same seed makes the same items")


func _world() -> Array:
	var state := StateFactory.with_goods(MapData.new(20, 20), {})
	var rules := GameRulesDef.new()
	rules.tools = _tools
	state.rules = rules
	return [state, WorkerSystem.new(state, PathfindingService.new(state, _terrain))]


func _test_smithy() -> void:
	var world := _world()
	var state: GameState = world[0]
	var system: WorkerSystem = world[1]
	var smithy := state.add_building(_smithy, Vector2i(4, 4))
	system.spawn_worker_at(_unit, smithy.entrance_cell())
	var smith := system.workers[0]
	state.assign_worker(smith, smithy)
	smith.skills.xp[smith.current_skill().id] = 150 * smith.current_skill().xp_per_level
	smith.skills.passions[smith.current_skill().id] = load("res://data/passions/burning.tres")
	smith.tool_left = 100
	system.production.rng.seed = 3
	smithy.storage.add_produced(load("res://data/resources/wood.tres"), 5)
	smithy.storage.add_produced(load("res://data/resources/stone.tres"), 5)
	for i in 300:
		system.tick(0.5)
	var better := 0
	for good in QualityGoods.variants(_tools.resource):
		better += smithy.storage.available_to_take(good) + state.stockpile.total(good)
	_check(better > 0, "a master smith makes better tools")


func _test_trade_and_limits() -> void:
	var world := _world()
	var state: GameState = world[0]
	var system: WorkerSystem = world[1]
	var smithy := state.add_building(_smithy, Vector2i(4, 4))
	system.spawn_worker_at(_unit, smithy.entrance_cell())
	var smith := system.workers[0]
	state.assign_worker(smith, smithy)
	var best := QualityGoods.best_first(_tools.resource)[0]
	smithy.storage.add_produced(best, 2)
	smithy.storage.add_produced(_tools.resource, 1)
	state.orders.set_limit(_tools.resource, 3)
	_check(state.orders.is_limit_reached(_tools.resource), "the limit counts every quality")
	_check(state.execute(SetForTradeCommand.new(best, true)), "a quality can be kept for trade")
	_check(not state.orders.is_limit_reached(_tools.resource), "goods for trade don't count")
	_check(state.market.keep_of(best) == 0, "none of a trade good is kept back")
	smith.tool_left = 0
	ToolSystem.replace_worn(system.workers, state.stockpile, state.market)
	_check(smith.tool_quality == &"" and state.stockpile.total(best) == 2, "settlers leave trade goods alone")
	var command := SetForTradeCommand.new(best, false)
	var entry: Dictionary = JSON.parse_string(JSON.stringify(CommandCodec.encode(command, state, system)))
	var again := CommandCodec.decode(entry, state, system, {}) as SetForTradeCommand
	_check(again != null and again.resource == best, "a replay finds the quality again")


func _test_saves() -> void:
	var ctx := SaveContext.new()
	ctx.resource_catalog = _catalog
	var old := ctx.find_resource(&"fine_tools")
	_check(old != null and old.tier.id == &"superior", "old fine tools become superior")
	_check(ctx.find_resource(&"fine_clothes") != null, "old fine clothes are found")
	var market := MarketState.new()
	market.set_for_trade(old, true)
	var read := MarketState.new()
	read.read(JSON.parse_string(JSON.stringify(market.to_dictionary())), ctx.find_resource)
	_check(read.is_for_trade(old), "the trade choice is saved")
	var world := _world()
	var system: WorkerSystem = world[1]
	system.spawn_worker_at(_unit, Vector2i(2, 2))
	system.workers[0].take_new_tool(QualityGoods.tier(&"masterwork"))
	_check(SaveWorkerSerializer.write_workers(system, world[0])[0]["tool_quality"] == "masterwork",
			"the save keeps the quality of a tool")


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		print("FAILED: ", what)

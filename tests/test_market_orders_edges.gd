extends SceneTree
## Edge cases of standing market orders that test_market_orders does not cover: the food reserve,
## silver and room running out, orders competing, sales paying for purchases, a damaged save,
## recording a SetStandingOrderCommand and "Repeat last trade" after the stores shrank.
## Run from the project folder:
##   bash .claude/scripts/godot_locked.sh --headless -s res://tests/test_market_orders_edges.gd

var _failures: int = 0
var _main: Node
var _state: GameState
var _market: Market
var _catalog: ResourceCatalog
var _wood: ResourceDef
var _stone: ResourceDef
var _tools: ResourceDef
var _bread: ResourceDef
var _clay: ResourceDef
var _store: PlacedBuilding


func _initialize() -> void:
	WorkerProfiles.neutral_stats = true
	_catalog = load("res://data/resource_catalog.tres")
	_wood = _catalog.find(&"wood")
	_stone = _catalog.find(&"stone")
	_tools = _catalog.find(&"tools")
	_bread = _catalog.find(&"bread")
	_clay = _catalog.find(&"clay")
	_main = (load("res://scenes/Main.tscn") as PackedScene).instantiate()
	root.add_child(_main)
	await process_frame
	_main.set_process(false)
	_state = _main.game_state
	_state.market.trade_days = 99   # a known village: full prices
	_market = _main.market
	_state.ranks.read("village")
	var type: BuildingDef = load("res://data/buildings/storehouse.tres")
	var spot: Vector2i = _state.find_building_spot(type, Vector2i(int(_state.map.width / 2.0), int(_state.map.height / 2.0)))
	_store = _state.add_building(type, spot)
	_test_food_reserve()
	_test_merchant_silver()
	_test_no_room()
	_test_buyers_compete()
	_test_sales_pay_for_purchases()
	_test_never_brought()
	_test_damaged_save()
	_test_recording()
	await _test_repeat_after_shrink()
	_main.queue_free()
	await process_frame
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _test_food_reserve() -> void:
	_new_visit(3)
	for resource in _catalog.resources:
		if resource.food_value > 0.0:
			_stock(resource, 0)
	var reserve := _market._meals_reserve(_state)
	var per_bread := _market._meals_per_unit(_bread)
	var needed := int(ceil(reserve / per_bread - 0.0001))
	_check(needed > 0 and needed + 5 <= 100, "setup: the reserve is %d bread" % needed)
	_stock(_bread, needed + 5)
	_state.market.set_keep(_bread, 0)
	_order(_bread, MarketState.Order.SELL_SPARE)
	MarketOrders.run(_market, _state)
	_check(_state.market.report_sold.get(_bread, 0) == 5 and _state.stockpile.total(_bread) == needed,
			"only food above the reserve is sold: %s" % [_state.market.report_sold.get(_bread, 0)])
	_check(_short() == ["Not all spare bread sold: the village keeps its food."], "and the report says so: %s" % [_short()])
	_new_visit(6)
	MarketOrders.run(_market, _state)
	_check(_state.market.report_sold.is_empty() and _state.stockpile.total(_bread) == needed, "at the reserve nothing is sold")
	_check(_short() == ["Not all spare bread sold: the village keeps its food."], "and it still says why: %s" % [_short()])
	_order(_bread, MarketState.Order.NONE)


func _test_merchant_silver() -> void:
	_new_visit(9)
	_stock(_wood, 200)
	_stock(_stone, 100)
	_state.market.set_keep(_wood, 0)
	_state.market.set_keep(_stone, 0)
	# Ordered stone first: the goods list, not the order of pressing, decides (wood comes first).
	_order(_stone, MarketState.Order.SELL_SPARE)
	_order(_wood, MarketState.Order.SELL_SPARE)
	_set_silver(0)
	MarketOrders.run(_market, _state)
	_check(_state.market.report_sold.get(_wood, 0) == 160 and not _state.market.report_sold.has(_stone),
			"wood takes all the merchant's silver: %s" % MarketOrders.summary(_state.market.report_sold, {}, _state.treasury.silver))
	_check(_state.treasury.silver == 60 and _market.visitor_silver(_state) == 0, "the merchant has none left")
	_check(_short() == ["Not all spare wood sold: the merchant ran out of silver.",
			"Not all spare stone sold: the merchant ran out of silver."], "both are reported: %s" % [_short()])
	_new_visit(12)
	_order(_wood, MarketState.Order.NONE)
	_stock(_stone, 2)
	MarketOrders.run(_market, _state)
	_check(_state.market.report_sold.is_empty() and _short().is_empty() and _state.stockpile.total(_stone) == 2,
			"spare worth less than one silver is kept without a complaint")
	_order(_stone, MarketState.Order.NONE)


func _test_no_room() -> void:
	_new_visit(15)
	_set_silver(1000)
	_stock(_tools, 0)
	var room := 0
	for warehouse in _state.stockpile.warehouses():
		room += warehouse.storage.free_space(_tools)
	_stock(_tools, room - 2)
	_order(_tools, MarketState.Order.BUY_UP_TO, room + 4)
	MarketOrders.run(_market, _state)
	_check(_state.stockpile.total(_tools) == room and _state.treasury.silver == 980, "buys only what fits")
	_check(_short() == ["Bought 2 of 6 tools: no room in the storehouses."], "and says why: %s" % [_short()])
	_new_visit(18)
	MarketOrders.run(_market, _state)
	_check(_state.treasury.silver == 980 and _state.market.report_bought.is_empty(), "full stores: nothing bought or paid")
	_check(_short() == ["Bought 0 of 4 tools: no room in the storehouses."], "with the reason: %s" % [_short()])
	_order(_tools, MarketState.Order.NONE)
	_stock(_tools, 0)


func _test_buyers_compete() -> void:
	_new_visit(21)
	_set_silver(25)
	_stock(_stone, 0)
	_stock(_tools, 0)
	_order(_tools, MarketState.Order.BUY_UP_TO, 2)
	_order(_stone, MarketState.Order.BUY_UP_TO, 40)
	MarketOrders.run(_market, _state)
	_check(_state.stockpile.total(_stone) == 40 and _state.stockpile.total(_tools) == 0 and _state.treasury.silver == 0,
			"the good earlier in the list is bought first")
	_check(_short() == ["Bought 0 of 2 tools: not enough silver."], "the later one goes without: %s" % [_short()])
	_order(_tools, MarketState.Order.NONE)
	_order(_stone, MarketState.Order.NONE)


func _test_sales_pay_for_purchases() -> void:
	_new_visit(24)
	_set_silver(0)
	_stock(_wood, 0)
	_stock(_tools, 2)
	_state.market.set_keep(_tools, 0)
	# Wood comes before tools in the list, yet the tools are sold before wood is bought.
	_order(_wood, MarketState.Order.BUY_UP_TO, 19)
	_order(_tools, MarketState.Order.SELL_SPARE)
	var news := MarketOrders.run(_market, _state)
	_check(_state.stockpile.total(_tools) == 0 and _state.stockpile.total(_wood) == 19, "the sale pays for the purchase")
	_check(_state.treasury.silver == 0 and _state.market.report_silver == 0 and _short().is_empty(),
			"silver ends at %d" % _state.treasury.silver)
	_check(news == "Orders done, +0 silver. ", "the news: '%s'" % news)
	_order(_wood, MarketState.Order.NONE)
	_order(_tools, MarketState.Order.NONE)


func _test_never_brought() -> void:
	_new_visit(27)
	_set_silver(100)
	_stock(_clay, 0)
	_order(_clay, MarketState.Order.BUY_UP_TO, 10)
	var news := MarketOrders.run(_market, _state)
	_check(_state.treasury.silver == 100 and _state.stockpile.total(_clay) == 0, "nothing is bought or paid")
	_check(_short() == ["Bought 0 of 10 clay: the merchant brought none."], "and says why: %s" % [_short()])
	_check(news == "Orders traded nothing, some fell short. ", "the news: '%s'" % news)
	_set_time(28, 10)
	var day := _state.market.report_day
	_check(MarketOrders.run(_market, _state) == "" and _state.market.report_day == day, "no merchant, no run")
	_order(_clay, MarketState.Order.NONE)


func _test_damaged_save() -> void:
	_new_visit(30)
	var ctx: SaveContext = _main.saves.make_save_context()
	var data: Dictionary = {}
	_main.saves.save_paused_free(func(session: GameSession) -> bool:
		data.assign(SaveLoadService.to_dictionary(session, ctx))
		return true)
	var text := JSON.stringify(data)
	var wrong: Array = [
		["orders", "nonsense"],
		["orders", {"sell": "wood", "buy": {}}],
		["orders", {"sell": [5], "buy": {}}],
		["orders", {"sell": [], "buy": []}],
		["orders", {"sell": [], "buy": {"wood": "many"}}],
		["last_give", ["wood"]],
		["report", {"short": "wood"}],
	]
	for damage: Array in wrong:
		var parsed: Dictionary = JSON.parse_string(text)
		parsed["market"][damage[0]] = damage[1]
		_check(SaveLoadService.from_dictionary(parsed, ctx) == null, "a save with %s = %s is refused" % damage)
	var odd: Dictionary = JSON.parse_string(text)
	odd["market"]["orders"] = {"sell": ["unobtainium", "stone", "stone"], "buy": {"unobtainium": 5, "tools": -7, "stone": 9}}
	var loaded := SaveLoadService.from_dictionary(odd, ctx)
	_check(loaded != null, "unknown goods and bad amounts still load")
	if loaded == null:
		return
	var market_state := loaded.state.market
	_check(market_state.sell_orders.size() == 1 and market_state.order_of(_stone) == MarketState.Order.SELL_SPARE,
			"unknown goods are dropped, and a good in both lists is sold")
	_check(market_state.buy_orders.size() == 1 and market_state.order_of(_tools) == MarketState.Order.NONE, "a negative target is no order")


func _test_recording() -> void:
	var seen: Array[Dictionary] = []
	var record := func(command: Command) -> void:
		seen.append(CommandCodec.encode(command, _state, _main.worker_system))
	_state.command_accepted.connect(record)
	_order(_tools, MarketState.Order.BUY_UP_TO, 3)
	_order(_wood, MarketState.Order.SELL_SPARE)
	_check(not _state.execute(SetStandingOrderCommand.new(_wood, MarketState.Order.SELL_SPARE)), "the same order again is refused")
	_order(_tools, MarketState.Order.NONE)
	_state.command_accepted.disconnect(record)
	_check(seen.size() == 3 and not seen.has({}), "each accepted order is written down")
	var after := JSON.stringify(_state.market.to_dictionary()["orders"])
	_state.market.set_order(_wood, MarketState.Order.NONE, 0)
	var replayed := true
	for entry in seen:
		var parsed: Dictionary = JSON.parse_string(JSON.stringify(entry))
		var command := CommandCodec.decode(parsed, _state, _main.worker_system, _main.command_services())
		replayed = replayed and command is SetStandingOrderCommand and _state.execute(command)
	_check(replayed and JSON.stringify(_state.market.to_dictionary()["orders"]) == after, "replaying gives the same orders")
	_order(_wood, MarketState.Order.NONE)


func _test_repeat_after_shrink() -> void:
	_new_visit(33)
	_set_silver(100)
	_stock(_wood, 100)
	_stock(_stone, 60)
	_stock(_tools, 0)
	_state.market.set_keep(_wood, 0)
	_state.market.set_keep(_stone, 0)
	_check(_state.execute(TradeCommand.new(_market, {_wood: 40, _stone: 20}, {_tools: 3})), "setup: a trade by hand")
	_new_visit(36)
	_stock(_wood, 7)
	_stock(_stone, 0)
	_main.hud_banners.press(&"trade")
	await process_frame
	var panel: MarketPanel = _main.market_panel
	panel.repeat_last_trade()
	_check(panel.offer_of(_wood) == -7 and panel.offer_of(_stone) == 0 and panel.offer_of(_tools) == 3,
			"Repeat last trade gives only what is left: wood %d, stone %d" % [panel.offer_of(_wood), panel.offer_of(_stone)])
	_check(panel.trade() and _state.stockpile.total(_wood) == 0, "and the smaller trade can be made")
	_check(_state.market.last_give.get(_wood, 0) == 7 and not _state.market.last_give.has(_stone), "it becomes the last trade")
	panel.repeat_last_trade()
	_check(panel.offer_of(_wood) == 0 and panel.offer_of(_tools) == 1, "the merchant's stock limits the taking")
	panel.close()


func _new_visit(day: int) -> void:
	_set_time(day, 10)


func _set_time(day: int, hour: int) -> void:
	_state.clock.total_hours = (day - 1) * _state.clock.def.hours_per_day + hour


## Makes the stores hold exactly `amount` of a good.
func _stock(resource: ResourceDef, amount: int) -> void:
	var have := _state.stockpile.total(resource)
	if have > amount:
		_state.stockpile.spend({resource: have - amount} as Dictionary[ResourceDef, int])
	elif have < amount:
		_state.stockpile.add({resource: amount - have} as Dictionary[ResourceDef, int])
	if _state.stockpile.total(resource) != amount:
		_check(false, "setup: could not store %d %s" % [amount, resource.id])


func _set_silver(amount: int) -> void:
	_state.treasury.pay(_state.treasury.silver)
	_state.treasury.add(amount)


func _order(resource: ResourceDef, order: MarketState.Order, target: int = 0) -> void:
	_state.execute(SetStandingOrderCommand.new(resource, order, target))


func _short() -> Array:
	return Array(_state.market.report_short)


func _check(condition: bool, label: String) -> void:
	print(("PASS: " if condition else "FAIL: ") + label)
	if not condition:
		_failures += 1

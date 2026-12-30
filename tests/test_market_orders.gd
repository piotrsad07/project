extends SceneTree
## Checks standing market orders and "Repeat last trade": selling spare goods, buying up to an
## amount, running short of silver or goods, the news, the save and the Market scroll.
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_market_orders.gd

var _failures: int = 0
var _main: Node
var _state: GameState
var _market: Market
var _wood: ResourceDef
var _stone: ResourceDef
var _tools: ResourceDef
var _store: PlacedBuilding


func _initialize() -> void:
	WorkerProfiles.neutral_stats = true
	var catalog: ResourceCatalog = load("res://data/resource_catalog.tres")
	_wood = catalog.find(&"wood")
	_stone = catalog.find(&"stone")
	_tools = catalog.find(&"tools")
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
	_test_commands()
	_test_selling()
	_test_buying()
	_test_arrival()
	_test_save()
	await _test_scroll()
	_main.queue_free()
	await process_frame
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _test_commands() -> void:
	var order := MarketState.Order.BUY_UP_TO
	_check(not _state.execute(SetStandingOrderCommand.new(_tools, order, 0)), "a buy order needs an amount")
	_check(_state.execute(SetStandingOrderCommand.new(_tools, order, 2)) and _state.market.target_of(_tools) == 2, "a buy order is set")
	_check(_state.execute(SetStandingOrderCommand.new(_tools, MarketState.Order.NONE)) and not _state.market.has_orders(), "and removed")


func _test_selling() -> void:
	_new_visit(3)
	_fill(_wood, 300)
	_state.execute(SetStandingOrderCommand.new(_wood, MarketState.Order.SELL_SPARE))
	var spare := _market.sellable(_state, _wood)
	var silver := _state.treasury.silver
	MarketOrders.run(_market, _state)
	var sold: int = _state.market.report_sold.get(_wood, 0)
	# The merchant's 60 silver buy at most 160 wood (0.375 each).
	_check(sold == mini(spare, 160) and _state.treasury.silver - silver == _state.market.report_silver,
			"spare wood is sold as far as the merchant's silver goes: %d of %d" % [sold, spare])
	_check(_state.stockpile.total(_wood) >= _state.market.keep_of(_wood), "the keep amount stays")
	_check((spare > 160) == (not _state.market.report_short.is_empty()), "running out of silver is reported")
	_state.execute(SetStandingOrderCommand.new(_wood, MarketState.Order.NONE))


func _test_buying() -> void:
	_new_visit(6)
	_state.treasury.pay(_state.treasury.silver)
	_state.treasury.add(25)
	_state.execute(SetStandingOrderCommand.new(_tools, MarketState.Order.BUY_UP_TO, _state.stockpile.total(_tools) + 4))
	var before := _state.stockpile.total(_tools)
	MarketOrders.run(_market, _state)
	# A tool costs 10.
	_check(_state.stockpile.total(_tools) == before + 2 and _state.treasury.silver == 5, "buys what the silver pays for")
	_check(_state.market.report_short[0].contains("not enough silver"), "and says why: %s" % _state.market.report_short[0])
	_new_visit(9)
	_state.treasury.add(1000)
	_state.execute(SetStandingOrderCommand.new(_tools, MarketState.Order.BUY_UP_TO, _state.stockpile.total(_tools) + 20))
	MarketOrders.run(_market, _state)
	_check(_state.market.report_bought[_tools] == 4 and _state.market.report_short[0].contains("only 4"), "the merchant's stock is the limit")
	_state.execute(SetStandingOrderCommand.new(_tools, MarketState.Order.BUY_UP_TO, 1))
	_new_visit(12)
	MarketOrders.run(_market, _state)
	_check(_state.market.report_bought.is_empty() and _state.market.report_short.is_empty(), "nothing to buy when there is enough")


func _test_arrival() -> void:
	_new_visit(15)
	_state.execute(SetStandingOrderCommand.new(_tools, MarketState.Order.NONE))
	_state.execute(SetStandingOrderCommand.new(_stone, MarketState.Order.BUY_UP_TO, _state.stockpile.total(_stone) + 10))
	_set_time(15, _market.def.arrive_hour)
	var before := _state.stockpile.total(_stone)
	_state.clock.hour_changed.emit(_market.def.arrive_hour)
	_check(_state.stockpile.total(_stone) == before + 10 and _state.market.report_day == 15, "orders run when the merchant arrives")
	_check(_main._message_label.is_clickable(), "the news can be clicked, so the autosave doesn't cover it")
	_state.clock.hour_changed.emit(_market.def.arrive_hour + 1)
	_check(_state.stockpile.total(_stone) == before + 10, "and only then")


func _test_save() -> void:
	_new_visit(18)
	_fill(_wood, 100)
	_state.execute(TradeCommand.new(_market, {_wood: 10}, {}))
	_state.execute(SetStandingOrderCommand.new(_wood, MarketState.Order.SELL_SPARE))
	var ctx: SaveContext = _main.saves.make_save_context()
	var data: Dictionary = {}
	_main.saves.save_paused_free(func(session: GameSession) -> bool:
		data.assign(SaveLoadService.to_dictionary(session, ctx))
		return true)
	var parsed: Dictionary = JSON.parse_string(JSON.stringify(data))
	var loaded := SaveLoadService.from_dictionary(parsed, ctx)
	var saved := loaded.state.market
	_check(saved.order_of(_wood) == MarketState.Order.SELL_SPARE and saved.target_of(_stone) == _state.market.target_of(_stone), "orders are saved")
	_check(saved.last_give.get(_wood, 0) == 10 and saved.report_day == _state.market.report_day, "the last trade and report are saved")
	for key: String in ["orders", "last_give", "last_take", "report"]:
		parsed["market"].erase(key)
	var old := SaveLoadService.from_dictionary(parsed, ctx)
	_check(old != null and not old.state.market.has_orders() and old.state.market.report_day == 0, "an older save loads with no orders")


func _test_scroll() -> void:
	_new_visit(21)
	_main.hud_banners.press(&"trade")
	await process_frame
	var panel: MarketPanel = _main.market_panel
	panel.repeat_last_trade()
	_check(panel.offer_of(_wood) == -10, "Repeat last trade fills in the amounts")
	var silver := _state.treasury.silver
	_check(panel.trade() and _state.treasury.silver > silver, "and Trade makes it")
	panel.cycle_order(_tools)
	_check(_state.market.order_of(_tools) == MarketState.Order.SELL_SPARE, "the order button goes to sell spare")
	panel.cycle_order(_tools)
	panel.change_target(_tools, 1)
	_check(_state.market.target_of(_tools) == _tools.trade_lot * 2, "then buy up to, with − and +")
	panel.cycle_order(_tools)
	_check(_state.market.order_of(_tools) == MarketState.Order.NONE, "and back to none")
	await _test_real_buttons(panel)
	panel.close()


## Presses the buttons themselves, as a click does: calling the methods would not show
## a button that is wired up wrong.
func _test_real_buttons(panel: MarketPanel) -> void:
	var before := _state.market.keep_of(_wood)
	await _press(panel, "+")
	_check(_state.market.keep_of(_wood) == before + _market.def.keep_step, "the + button raises Keep")
	await _press(panel, "−")
	_check(_state.market.keep_of(_wood) == before, "and − lowers it")


## Presses the first button with this text (the first good's Keep) and lets the deferred call run.
func _press(panel: MarketPanel, text: String) -> void:
	for button: Button in panel.content().find_children("*", "Button", true, false):
		if button.text == text:
			button.pressed.emit()
			break
	await process_frame


## A fresh merchant on `day`, at 10:00.
func _new_visit(day: int) -> void:
	_set_time(day, 10)


func _fill(resource: ResourceDef, amount: int) -> void:
	_store.storage.deposit(resource, amount)


func _set_time(day: int, hour: int) -> void:
	_state.clock.total_hours = (day - 1) * _state.clock.def.hours_per_day + hour


func _check(condition: bool, label: String) -> void:
	print(("PASS: " if condition else "FAIL: ") + label)
	if not condition:
		_failures += 1

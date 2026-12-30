extends SceneTree
## Checks market day and silver: when the merchant comes, prices, what is protected, trading,
## the treasury and keep amounts in the save, and the Trade banner and scroll in Main.
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_market.gd

var _failures: int = 0
var _main: Node
var _state: GameState
var _market: Market
var _wood: ResourceDef
var _stone: ResourceDef
var _berries: ResourceDef
var _tools: ResourceDef
var _store: PlacedBuilding


func _initialize() -> void:
	WorkerProfiles.neutral_stats = true
	var catalog: ResourceCatalog = load("res://data/resource_catalog.tres")
	_wood = catalog.find(&"wood")
	_stone = catalog.find(&"stone")
	_berries = catalog.find(&"berries")
	_tools = catalog.find(&"tools")
	_main = (load("res://scenes/Main.tscn") as PackedScene).instantiate()
	root.add_child(_main)
	await process_frame
	_main.set_process(false)
	_state = _main.game_state
	_state.market.trade_days = 99   # a known village: full prices
	_market = _main.market
	_test_locked_until_village()
	_add_storehouse()
	_test_market_days()
	_test_protection()
	_test_trading()
	_test_save()
	await _test_scroll()
	_main.queue_free()
	await process_frame
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _test_locked_until_village() -> void:
	var banner: BaseButton = _main.hud_banners.banner(&"trade")
	_check(banner.disabled and banner.tooltip_text.begins_with(Market.NEEDS_RANK) and banner.tooltip_text.contains("settlers"), "a Hamlet: Trade says it needs a Village")
	_state.ranks.read("village")
	_check(banner.disabled and banner.tooltip_text == Market.NEEDS_STOREHOUSE, "a Village without a storehouse needs one")
	_set_time(3, 10)
	_check(not _market.is_open(_state), "no merchant without a storehouse")


func _add_storehouse() -> void:
	var type: BuildingDef = load("res://data/buildings/storehouse.tres")
	var spot: Vector2i = _state.find_building_spot(type, Vector2i(int(_state.map.width / 2.0), int(_state.map.height / 2.0)))
	_store = _state.add_building(type, spot)
	_check(not _main.hud_banners.banner(&"trade").disabled, "a storehouse opens the Trade banner")


func _test_market_days() -> void:
	_set_time(1, 10)
	_check(not _market.is_open(_state) and _market.next_market_day(_state.clock) == 3, "day 1: next market is day 3")
	_set_time(3, 5)
	_check(not _market.is_open(_state) and _market.next_market_day(_state.clock) == 3, "before 6:00 the merchant isn't here")
	_set_time(3, 6)
	_check(_market.is_open(_state), "day 3 at 6:00 the merchant is here")
	_set_time(3, 20)
	_check(not _market.is_open(_state) and _market.next_market_day(_state.clock) == 6, "at 20:00 they have left")
	_set_time(3, 10)
	_state.clock.seasons.start_in(&"winter")
	_check(_market.is_open(_state) and _market.next_market_day(_state.clock) == 3, "a winter start doesn't move market days")
	_state.clock.seasons.start_in(&"spring")


func _test_protection() -> void:
	_fill({_wood: 120})
	_check(_market.sellable(_state, _wood) == 120 + _pile(_wood) - 100, "only wood above 100 can be sold")
	_check(not _state.execute(TradeCommand.new(_market, {_wood: _market.sellable(_state, _wood) + 1}, {})), "can't sell into the keep amount")
	_check(_state.execute(SetKeepAmountCommand.new(_wood, 110)) and _state.market.keep_of(_wood) == 110, "the keep amount can be changed")
	_check(not _state.execute(SetKeepAmountCommand.new(_wood, -1)), "no negative keep amount")
	_state.execute(SetKeepAmountCommand.new(_wood, 100))
	# Food: keep nothing per good, the village's days of meals still stay.
	_state.execute(SetKeepAmountCommand.new(_berries, 0))
	var food_sold: Dictionary[ResourceDef, int] = {}
	for resource in (load("res://data/resource_catalog.tres") as ResourceCatalog).resources:
		if resource.food_value > 0.0 and _state.stockpile.total(resource) > 0:
			_state.execute(SetKeepAmountCommand.new(resource, 0))
			food_sold[resource] = _state.stockpile.total(resource)
	_check(_market.trade_problem(_state, food_sold, {}).begins_with("Keeping 3 days of food"), "all the food can't be sold")
	var unvalued := ResourceDef.new()
	_check(not Market.can_trade(unvalued) and _market.sellable(_state, unvalued) == 0, "a good with no silver value can't be traded")
	_check(not _state.execute(TradeCommand.new(_market, {unvalued: 1}, {})), "and a trade with it is refused")


func _test_trading() -> void:
	_fill({_wood: 100})
	var wood_before := _state.stockpile.total(_wood)
	var stone_before := _state.stockpile.total(_stone)
	_check(not _state.execute(TradeCommand.new(_market, {}, {_tools: 1})), "no silver, nothing to pay with")
	# 40 wood are worth 20, the merchant pays 15.
	_check(_state.execute(TradeCommand.new(_market, {_wood: 40}, {})), "wood is sold")
	_check(_state.treasury.silver == 15 and _state.stockpile.total(_wood) == wood_before - 40, "15 silver for 40 wood")
	_check(_market.visitor_silver(_state) == _market.def.visitor_silver - 15, "the merchant's silver goes down")
	# 1 tool is worth 8, costs 10. 10 wood pay 3 of it.
	_check(_state.execute(TradeCommand.new(_market, {_wood: 10}, {_tools: 1})), "barter with silver as change")
	_check(_state.treasury.silver == 8 and _state.stockpile.total(_tools) == 1, "7 silver paid: %d left" % _state.treasury.silver)
	_check(_market.visitor_goods(_state)[_tools] == 3, "the merchant has one tool less")
	_check(not _state.execute(TradeCommand.new(_market, {}, {_tools: 4})), "can't buy more than they brought")
	_check(not _state.execute(TradeCommand.new(_market, {_stone: 1}, {_stone: 1})), "can't give and take the same good")
	_check(_state.stockpile.total(_stone) == stone_before, "refused trades change nothing")
	_set_time(6, 10)
	_check(_market.visitor_silver(_state) == _market.def.visitor_silver and _market.visitor_goods(_state)[_tools] == 4, "the next visit starts full")
	_set_time(3, 10)


func _test_save() -> void:
	var ctx: SaveContext = _main.saves.make_save_context()
	var data: Dictionary = {}
	_main.saves.save_paused_free(func(session: GameSession) -> bool:
		data.assign(SaveLoadService.to_dictionary(session, ctx))
		return true)
	var parsed: Dictionary = JSON.parse_string(JSON.stringify(data))
	var loaded := SaveLoadService.from_dictionary(parsed, ctx)
	_check(loaded != null and loaded.state.treasury.silver == 8, "silver is saved")
	_check(loaded.state.market.keep_of(_berries) == 0 and loaded.state.market.visit_day == 3, "keep amounts and the visit are saved")
	_check(loaded.state.market.stock.get(_tools, -1) == 3, "what the merchant has left is saved")
	parsed.erase("treasury")
	parsed.erase("market")
	var old := SaveLoadService.from_dictionary(parsed, ctx)
	_check(old != null and old.state.treasury.silver == 0 and old.state.market.keep_of(_berries) == _berries.keep_default, "an older save loads with no silver")


func _test_scroll() -> void:
	_main.hud_banners.press(&"trade")
	await process_frame
	var panel: MarketPanel = _main.market_panel
	_check(panel.is_open() and _state.clock.paused, "the Trade banner opens the scroll and pauses")
	_fill({_wood: 100})
	panel.change_offer(_wood, -1)
	_check(panel.offer_of(_wood) == -10 and not panel.trade_button().disabled, "− offers 10 wood")
	var silver := _state.treasury.silver
	_check(panel.trade() and _state.treasury.silver > silver and panel.offer_of(_wood) == 0, "the Trade button trades")
	panel.close()


## What the starting pile holds.
func _pile(resource: ResourceDef) -> int:
	return _state.stockpile.total(resource) - _store.storage.available_to_take(resource)


func _fill(goods: Dictionary) -> void:
	for resource: ResourceDef in goods:
		_store.storage.deposit(resource, goods[resource])


func _set_time(day: int, hour: int) -> void:
	_state.clock.total_hours = (day - 1) * _state.clock.def.hours_per_day + hour


func _check(condition: bool, label: String) -> void:
	print(("PASS: " if condition else "FAIL: ") + label)
	if not condition:
		_failures += 1

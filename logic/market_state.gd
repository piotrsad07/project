class_name MarketState
extends RefCounted
## What market day has to remember between visits and in the save: the player's "keep at
## least" amounts, and what the merchant of the current visit has left. GameState owns one.

signal changed

## What a good's standing order does when the merchant arrives.
enum Order { NONE, SELL_SPARE, BUY_UP_TO }

## Good -> amount never sold. Goods not listed use ResourceDef.keep_default.
var keep: Dictionary[ResourceDef, int] = {}
## Goods kept for the merchant (a set): settlers never take them and none are kept back.
var for_trade: Dictionary[ResourceDef, bool] = {}
## The day `purse` and `stock` belong to (0 = nobody has traded yet).
var visit_day: int = 0
## Market days the village has traded on (its name with the traders).
var trade_days: int = 0
## Haggling on `haggle_day`: how much better (below 0: worse) the prices are, tries and failures.
var haggle_day: int = 0
var haggle: float = 0.0
var haggle_tries: int = 0
var haggle_failures: int = 0
## Silver the merchant still has.
var purse: int = 0
## Good -> amount the merchant still has to sell.
var stock: Dictionary[ResourceDef, int] = {}
## Standing orders: goods to sell down to the keep amount...
var sell_orders: Dictionary[ResourceDef, bool] = {}
## ...and goods to buy, with the amount the stores should hold.
var buy_orders: Dictionary[ResourceDef, int] = {}
## The last trade the player made by hand (for "Repeat last trade").
var last_give: Dictionary[ResourceDef, int] = {}
var last_take: Dictionary[ResourceDef, int] = {}
## What standing orders did the last time they ran (day 0 = never).
var report_day: int = 0
var report_sold: Dictionary[ResourceDef, int] = {}
var report_bought: Dictionary[ResourceDef, int] = {}
## Silver the village got (below 0: paid).
var report_silver: int = 0
## One sentence for each order that could not be filled.
var report_short: PackedStringArray = []


func keep_of(resource: ResourceDef) -> int:
	return 0 if for_trade.has(resource) else keep.get(resource, resource.keep_default)


func is_for_trade(resource: ResourceDef) -> bool:
	return for_trade.has(resource)


## Use execute(SetForTradeCommand) in play.
func set_for_trade(resource: ResourceDef, on: bool) -> void:
	if on:
		for_trade[resource] = true
	else:
		for_trade.erase(resource)
	changed.emit()


## Use execute(SetKeepAmountCommand) in play.
func set_keep(resource: ResourceDef, amount: int) -> void:
	keep[resource] = amount
	changed.emit()


func order_of(resource: ResourceDef) -> Order:
	if sell_orders.has(resource):
		return Order.SELL_SPARE
	return Order.BUY_UP_TO if buy_orders.has(resource) else Order.NONE


## The amount a "buy up to" order aims for (0 = no such order).
func target_of(resource: ResourceDef) -> int:
	return buy_orders.get(resource, 0)


func has_orders() -> bool:
	return not sell_orders.is_empty() or not buy_orders.is_empty()


## Use execute(SetStandingOrderCommand) in play.
func set_order(resource: ResourceDef, order: Order, target: int) -> void:
	sell_orders.erase(resource)
	buy_orders.erase(resource)
	if order == Order.SELL_SPARE:
		sell_orders[resource] = true
	elif order == Order.BUY_UP_TO:
		buy_orders[resource] = target
	changed.emit()


func remember_trade(give: Dictionary[ResourceDef, int], take: Dictionary[ResourceDef, int]) -> void:
	last_give = give.duplicate()
	last_take = take.duplicate()


func set_report(day: int, sold: Dictionary[ResourceDef, int], bought: Dictionary[ResourceDef, int],
		silver: int, short: PackedStringArray) -> void:
	report_day = day
	report_sold = sold.duplicate()
	report_bought = bought.duplicate()
	report_silver = silver
	report_short = short.duplicate()
	changed.emit()


## For the save file.
func to_dictionary() -> Dictionary:
	var sells := sell_orders.keys().map(func(resource: ResourceDef) -> String: return String(resource.id))
	var trade := for_trade.keys().map(func(resource: ResourceDef) -> String: return String(resource.id))
	return {"trade_days": trade_days, "haggling": [haggle_day, haggle, haggle_tries, haggle_failures],
			"for_trade": trade, "keep": _written(keep), "visit_day": visit_day, "purse": purse, "stock": _written(stock),
			"orders": {"sell": sells, "buy": _written(buy_orders)},
			"last_give": _written(last_give), "last_take": _written(last_take),
			"report": {"day": report_day, "sold": _written(report_sold), "bought": _written(report_bought),
					"silver": report_silver, "short": Array(report_short)}}


func read(data: Variant, find: Callable) -> void:
	var saved: Dictionary = data if data is Dictionary else {}
	trade_days = maxi(int(saved.get("trade_days", 0)), 0)
	var haggling: Array = saved.get("haggling", [0, 0.0, 0, 0])
	haggle_day = int(haggling[0])
	haggle = float(haggling[1])
	haggle_tries = int(haggling[2])
	haggle_failures = int(haggling[3])
	visit_day = int(saved.get("visit_day", 0))
	purse = maxi(int(saved.get("purse", 0)), 0)
	keep = _parsed(saved.get("keep", {}), find)
	stock = _parsed(saved.get("stock", {}), find)
	for_trade = {}
	for id: Variant in saved.get("for_trade", []):
		var resource: ResourceDef = find.call(StringName(str(id)))
		if resource != null:
			for_trade[resource] = true
	# Saves from before standing orders have none of the rest.
	_read_orders(saved.get("orders", {}), find)
	last_give = _parsed(saved.get("last_give", {}), find)
	last_take = _parsed(saved.get("last_take", {}), find)
	_read_report(saved.get("report", {}), find)
	changed.emit()


func _read_orders(saved: Dictionary, find: Callable) -> void:
	buy_orders = _parsed(saved.get("buy", {}), find)
	for resource: ResourceDef in buy_orders.keys():
		if buy_orders[resource] == 0:
			buy_orders.erase(resource)
	sell_orders = {}
	for id: Variant in saved.get("sell", []):
		var resource: ResourceDef = find.call(StringName(str(id)))
		if resource != null:
			sell_orders[resource] = true


func _read_report(saved: Dictionary, find: Callable) -> void:
	report_day = int(saved.get("day", 0))
	report_sold = _parsed(saved.get("sold", {}), find)
	report_bought = _parsed(saved.get("bought", {}), find)
	report_silver = int(saved.get("silver", 0))
	report_short = PackedStringArray(saved.get("short", []))


static func _written(amounts: Dictionary[ResourceDef, int]) -> Dictionary:
	var result := {}
	for resource in amounts:
		result[String(resource.id)] = amounts[resource]
	return result


## Goods the game no longer knows are left out.
static func _parsed(data: Dictionary, find: Callable) -> Dictionary[ResourceDef, int]:
	var result: Dictionary[ResourceDef, int] = {}
	for id in data:
		var resource: ResourceDef = find.call(StringName(str(id)))
		if resource != null:
			result[resource] = maxi(int(data[id]), 0)
	return result

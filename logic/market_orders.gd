class_name MarketOrders
extends RefCounted
## Carries out the standing orders once, as the merchant arrives: first all sales (so their
## silver can pay), then all purchases, each in the order of the goods list. An order does as
## much as it can; it never goes into debt. No nodes.


## Runs the orders and writes the report. Returns a sentence for the news ("" = no orders).
static func run(market: Market, state: GameState) -> String:
	if not state.market.has_orders() or not market.is_open(state):
		return ""
	var short := PackedStringArray()
	var silver_before := state.treasury.silver
	var sold := _sales(market, state, short)
	if not sold.is_empty():
		market.trade(state, sold, {})
	var bought := _purchases(market, state, short)
	if not bought.is_empty():
		market.trade(state, {}, bought)
	var silver := state.treasury.silver - silver_before
	state.market.set_report(state.clock.day(), sold, bought, silver, short)
	return news_line(sold.is_empty() and bought.is_empty(), silver, not short.is_empty())


## Kept short: the news is one line. The goods are listed in the Market scroll.
static func news_line(nothing: bool, silver: int, fell_short: bool) -> String:
	var done := "Orders traded nothing" if nothing else "Orders done, %+d silver" % silver
	return done + (", some fell short. " if fell_short else ". ")


static func summary(sold: Dictionary[ResourceDef, int], bought: Dictionary[ResourceDef, int], silver: int) -> String:
	if sold.is_empty() and bought.is_empty():
		return "Nothing was traded."
	var parts := PackedStringArray()
	if not sold.is_empty():
		parts.append("sold %s" % _listed(sold))
	if not bought.is_empty():
		parts.append("bought %s" % _listed(bought))
	parts.append("%+d silver" % silver)
	var text := "%s." % ", ".join(parts)
	return text.left(1).to_upper() + text.substr(1)


static func _listed(goods: Dictionary[ResourceDef, int]) -> String:
	var parts := PackedStringArray()
	for resource in goods:
		parts.append("%d %s" % [goods[resource], resource.display_name.to_lower()])
	return ", ".join(parts)


static func _sales(market: Market, state: GameState, short: PackedStringArray) -> Dictionary[ResourceDef, int]:
	var give: Dictionary[ResourceDef, int] = {}
	for resource in market.catalog.resources:
		if state.market.order_of(resource) != MarketState.Order.SELL_SPARE:
			continue
		var spare := market.sellable(state, resource)
		var amount := _most_sellable(market, state, give, resource, spare)
		if amount < spare:
			_note_unsold(market, state, give, resource, amount, spare, short)
		if amount > 0:
			give[resource] = amount
	return give


## The most of `resource` that can join `give`, without handing over units that add no silver.
static func _most_sellable(market: Market, state: GameState, give: Dictionary[ResourceDef, int],
		resource: ResourceDef, spare: int) -> int:
	var amount := spare
	var offer := give.duplicate()
	while amount > 0:
		offer[resource] = amount
		if market.sale_value(state, offer) <= market.visitor_silver(state) and market.give_problem(state, offer).is_empty():
			break
		amount -= 1
	while amount > 0:
		offer[resource] = amount - 1
		if market.sale_value(state, offer) < _value_with(market, state, give, resource, amount):
			break
		amount -= 1
	return amount


static func _value_with(market: Market, state: GameState, goods: Dictionary[ResourceDef, int], resource: ResourceDef, amount: int) -> int:
	var all := goods.duplicate()
	all[resource] = amount
	return market.sale_value(state, all)


## Says what stopped the next unit that would have earned more silver (if any unit would).
static func _note_unsold(market: Market, state: GameState, give: Dictionary[ResourceDef, int],
		resource: ResourceDef, amount: int, spare: int, short: PackedStringArray) -> void:
	var earned := _value_with(market, state, give, resource, amount)
	var next := amount + 1
	while next <= spare and _value_with(market, state, give, resource, next) == earned:
		next += 1
	# Less than one silver's worth left over is nothing to report.
	if next > spare:
		return
	var offer := give.duplicate()
	offer[resource] = next
	var reason := "the merchant ran out of silver" if market.give_problem(state, offer).is_empty() \
			else "the village keeps its food"
	short.append("Not all spare %s sold: %s." % [resource.display_name.to_lower(), reason])


static func _purchases(market: Market, state: GameState, short: PackedStringArray) -> Dictionary[ResourceDef, int]:
	var take: Dictionary[ResourceDef, int] = {}
	for resource in market.catalog.resources:
		if state.market.order_of(resource) != MarketState.Order.BUY_UP_TO:
			continue
		var wanted := state.market.target_of(resource) - state.stockpile.total(resource)
		if wanted <= 0:
			continue
		var offered: int = market.visitor_goods(state).get(resource, 0)
		var amount := mini(wanted, offered)
		var reason := "the merchant had only %d" % offered if offered > 0 else "the merchant brought none"
		var offer := take.duplicate()
		while amount > 0:
			offer[resource] = amount
			if market.purchase_value(state, offer) > state.treasury.silver:
				reason = "not enough silver"
			elif not state.stockpile.can_store(offer):
				reason = "no room in the storehouses"
			else:
				break
			amount -= 1
		if amount < wanted:
			short.append("Bought %d of %d %s: %s." % [amount, wanted, resource.display_name.to_lower(), reason])
		if amount > 0:
			take[resource] = amount
	return take

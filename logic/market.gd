class_name Market
extends RefCounted
## The rules of market day (numbers: MarketDef): when the merchant is here, what may be sold,
## what it is worth and whether a trade is allowed. Trade with TradeCommand. No nodes.

const NEEDS_STOREHOUSE := "Needs a storehouse"
const NEEDS_RANK := "Needs a Village"

var def: MarketDef
var catalog: ResourceCatalog
var _hunger: HungerDef
var _system: WorkerSystem
var _foods: Array[ResourceDef] = []


func _init(market_def: MarketDef, hunger_def: HungerDef, goods: ResourceCatalog, system: WorkerSystem) -> void:
	def = market_def
	_hunger = hunger_def
	_system = system
	catalog = goods
	for resource in catalog.resources:
		if resource.food_value > 0.0:
			_foods.append(resource)


## The one place that says whether the village has a market at all: "" or why not.
func locked_reason(state: GameState) -> String:
	if def == null:
		return "No market"
	if not state.ranks.has_reached(def.opens_at_rank):
		return NEEDS_RANK
	if state.stockpile.warehouses().is_empty():
		return NEEDS_STOREHOUSE
	return ""


## True while the merchant stands in the village.
func is_open(state: GameState) -> bool:
	if not locked_reason(state).is_empty() or state.clock.day() % def.every_days != 0 \
			or state.region.skipped_day == state.clock.day() or state.nature.travellers_closed:
		return false
	return state.clock.hour() >= def.arrive_hour and state.clock.hour() < def.leave_hour


## Today if the merchant is still to come or here, otherwise the next market day.
func next_market_day(clock: GameClock) -> int:
	var today := clock.day()
	if today % def.every_days == 0 and clock.hour() < def.leave_hour:
		return today
	return (int(today / float(def.every_days)) + 1) * def.every_days


static func can_trade(resource: ResourceDef) -> bool:
	return resource != null and resource.silver_value > 0.0


## Silver the merchant has left (a new visit starts full).
func visitor_silver(state: GameState) -> int:
	if state.market.visit_day == state.clock.day():
		return state.market.purse
	var numbers := state.rules.visitors if state.rules != null else null
	var extra := numbers.road_silver if numbers != null and state.visitors.road_open else 0
	return def.visitor_silver + extra


## Goods the merchant has left to sell.
func visitor_goods(state: GameState) -> Dictionary[ResourceDef, int]:
	var source := state.market.stock if state.market.visit_day == state.clock.day() else def.visitor_goods
	return source.duplicate()


## What the stores hold above the "keep at least" amount (food is checked as a whole too).
func sellable(state: GameState, resource: ResourceDef) -> int:
	if not can_trade(resource):
		return 0
	return spare_above_keep(state, resource)


## What the stores hold above both "keep at least" and the Stores scroll's reserve.
static func spare_above_keep(state: GameState, resource: ResourceDef) -> int:
	var keep := maxi(state.market.keep_of(resource), state.reserves.of(resource))
	return maxi(state.stockpile.total(resource) - keep, 0)


## About what the merchant would pay for all spare goods.
static func spare_value(state: GameState, goods: ResourceCatalog) -> int:
	var sum := 0.0
	for resource in goods.resources:
		if can_trade(resource):
			sum += resource.silver_value * sale_factor(state, resource) * spare_above_keep(state, resource)
	return int(floor(sum * sell_share(state.rules.market, state) + 0.0001))


## True once the traders know the village's name.
static func known(numbers: MarketDef, state: GameState) -> bool:
	return state.market.trade_days >= numbers.known_after_trades or not state.legacy.known_for.is_empty()


## The share of a good's worth the merchant pays: name, today's haggling and the lord's toll.
static func neighbour_favour(state: GameState) -> float:
	var liking := 0
	for place in state.region.living():
		if not place.hamlet:
			liking += signi(place.opinion)
	return liking * (load("res://data/region.tres") as RegionDef).price_per_village


static func sell_share(numbers: MarketDef, state: GameState) -> float:
	var base := numbers.sell_share if known(numbers, state) else numbers.stranger_sell_share
	# Never more than the merchant asks, or goods sold and bought back would mint silver.
	return minf(base * (1.0 + haggle_of(state)) * (1.0 - state.region.toll) * (1.0 + neighbour_favour(state)),
			buy_share(numbers, state))


## The share of a good's worth the merchant asks.
static func buy_share(numbers: MarketDef, state: GameState) -> float:
	var base := numbers.buy_share if known(numbers, state) else numbers.stranger_buy_share
	return base * (1.0 - haggle_of(state)) * (1.0 + state.region.toll) * (1.0 - neighbour_favour(state))


static func haggle_of(state: GameState) -> float:
	return state.market.haggle if state.market.haggle_day == state.clock.day() else 0.0


## price_factor, less if a neighbour has started making the good too (selling only).
static func sale_factor(state: GameState, resource: ResourceDef) -> float:
	var region := state.region
	var rival := region.place(region.built.get(String(resource.id), 0))
	var cut: float = (load("res://data/region.tres") as RegionDef).rival_price if rival != null and rival.alive() else 1.0
	return price_factor(state, resource) * cut


## Why the merchant can't be haggled with now, or "".
func haggle_problem(state: GameState) -> String:
	if not is_open(state):
		return "The merchant isn't here"
	if state.market.haggle_day == state.clock.day() and state.market.haggle_failures >= def.haggle_fails:
		return "The merchant won't haggle any more today"
	return ""


## One try at a better price. Use execute(HaggleCommand). The same map, day and try always
## end the same way, so loading a save doesn't change the answer.
func haggle(state: GameState) -> void:
	var memory := state.market
	if memory.haggle_day != state.clock.day():
		memory.haggle_day = state.clock.day()
		memory.haggle = 0.0
		memory.haggle_tries = 0
		memory.haggle_failures = 0
	memory.haggle_tries += 1
	var dice := RandomNumberGenerator.new()
	var map_seed := state.map_settings.map_seed if state.map_settings != null else 0
	dice.seed = hash("haggle:%d:%d:%d" % [map_seed, memory.haggle_day, memory.haggle_tries])
	var won := dice.randf() < def.haggle_chance
	var step := dice.randf_range(def.haggle_step_min, def.haggle_step_max)
	if won:
		memory.haggle = minf(memory.haggle + step, def.haggle_best)
	else:
		memory.haggle -= step
		memory.haggle_failures += 1
	memory.changed.emit()


## The one price rule: what happens in the world multiplies a good's normal price (war now;
## a town's shortage), within the limits of WorldEventsDef.
static func price_factor(state: GameState, resource: ResourceDef) -> float:
	var events: WorldEventsDef = load("res://data/world_events.tres")
	var factor := 1.0
	if not state.region.war.is_empty() and events.war_goods.has(resource.id):
		factor *= events.war_price
	if state.region.places.any(func(item: RegionPlace) -> bool: return item.alive() and item.short_of == resource.id):
		factor *= (load("res://data/region.tres") as RegionDef).shortage_price
	return clampf(factor, events.price_min, events.price_max)


## Silver the merchant pays for these goods, rounded down.
func sale_value(state: GameState, goods: Dictionary[ResourceDef, int]) -> int:
	return int(floor(_value(state, goods, true) * sell_share(def, state) + 0.0001))


## Silver the merchant asks for these goods, rounded up.
func purchase_value(state: GameState, goods: Dictionary[ResourceDef, int]) -> int:
	return int(ceil(_value(state, goods, false) * buy_share(def, state) - 0.0001))


## Silver the village gets (below 0: pays) for giving `give` and taking `take`.
func balance(state: GameState, give: Dictionary[ResourceDef, int], take: Dictionary[ResourceDef, int]) -> int:
	return sale_value(state, give) - purchase_value(state, take)


## Why this trade isn't possible, or "" if it is.
func trade_problem(state: GameState, give: Dictionary[ResourceDef, int], take: Dictionary[ResourceDef, int]) -> String:
	if not is_open(state):
		return "The merchant isn't here"
	if give.is_empty() and take.is_empty():
		return "Nothing chosen"
	var goods_problem := give_problem(state, give)
	if goods_problem.is_empty():
		goods_problem = _take_problem(state, give, take)
	if not goods_problem.is_empty():
		return goods_problem
	var silver := balance(state, give, take)
	if silver > visitor_silver(state):
		return "The merchant has only %d silver" % visitor_silver(state)
	if silver < 0 and not state.treasury.can_pay(-silver):
		return "Needs %d more silver" % (-silver - state.treasury.silver)
	return ""


## Carries out a trade without checking. Use execute(TradeCommand).
func trade(state: GameState, give: Dictionary[ResourceDef, int], take: Dictionary[ResourceDef, int]) -> void:
	var silver := balance(state, give, take)
	var purse := visitor_silver(state) - silver
	var left := visitor_goods(state)
	for resource in take:
		left[resource] -= take[resource]
	if state.market.visit_day != state.clock.day():
		state.market.trade_days += 1
	state.market.visit_day = state.clock.day()
	state.market.purse = purse
	state.market.stock = left
	state.stockpile.spend(give)
	state.stockpile.add(take)
	if silver >= 0:
		state.treasury.add(silver)
	else:
		state.treasury.pay(-silver)
	state.market.changed.emit()


func _value(state: GameState, goods: Dictionary[ResourceDef, int], selling: bool) -> float:
	var total := 0.0
	for resource in goods:
		var factor := sale_factor(state, resource) if selling else price_factor(state, resource)
		total += resource.silver_value * factor * goods[resource]
	return total


## Why these goods can't be given away, or "".
func give_problem(state: GameState, give: Dictionary[ResourceDef, int]) -> String:
	var meals_given := 0.0
	for resource in give:
		if not can_trade(resource) or give[resource] <= 0:
			return "That can't be traded"
		if give[resource] > sellable(state, resource):
			return "You want to keep your %s" % resource.display_name.to_lower()
		meals_given += give[resource] * _meals_per_unit(resource)
	if meals_given > 0.0 and _meals_stored(state) - meals_given < _meals_reserve(state) - 0.0001:
		return "Keeping %s days of food for the village" % str(def.food_reserve_days).trim_suffix(".0")
	return ""


func _take_problem(state: GameState, give: Dictionary[ResourceDef, int], take: Dictionary[ResourceDef, int]) -> String:
	var offered := visitor_goods(state)
	for resource in take:
		if not can_trade(resource) or take[resource] <= 0 or give.has(resource):
			return "That can't be traded"
		if take[resource] > offered.get(resource, 0):
			return "The merchant hasn't that much %s" % resource.display_name.to_lower()
	if not state.stockpile.can_store(take):
		return "No room in the storehouses"
	return ""


func _meals_per_unit(resource: ResourceDef) -> float:
	return resource.food_value * _hunger.hunger_per_food_value / _hunger.max_hunger


func _meals_stored(state: GameState) -> float:
	var total := 0.0
	for food in _foods:
		total += SettlementSummary.meals_from(state.stockpile, food, _hunger)
	return total


## The meals the village eats in `food_reserve_days`.
func _meals_reserve(state: GameState) -> float:
	var per_day: float = _system.workers.size() * _hunger.loss_per_game_hour * state.clock.def.hours_per_day / _hunger.max_hunger
	return per_day * def.food_reserve_days

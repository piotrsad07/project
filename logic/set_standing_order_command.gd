class_name SetStandingOrderCommand
extends Command
## "When the merchant comes, sell this good's spare amount / buy it up to this many."

var resource: ResourceDef
var order: int
var target: int


func _init(good: ResourceDef, wanted_order: int, buy_up_to: int = 0) -> void:
	resource = good
	order = wanted_order
	target = buy_up_to


func is_valid(state: GameState) -> bool:
	if not Market.can_trade(resource) or order not in MarketState.Order.values():
		return false
	if order == MarketState.Order.BUY_UP_TO and target <= 0:
		return false
	var kept := target if order == MarketState.Order.BUY_UP_TO else 0
	return state.market.order_of(resource) != order or state.market.target_of(resource) != kept


func apply(state: GameState) -> void:
	state.market.set_order(resource, order as MarketState.Order, target)

class_name TradeCommand
extends Command
## "Give these goods to the merchant and take those." Silver covers the difference.

var give: Dictionary[ResourceDef, int]
var take: Dictionary[ResourceDef, int]
var _market: Market


func _init(market: Market, goods_given: Dictionary[ResourceDef, int], goods_taken: Dictionary[ResourceDef, int]) -> void:
	_market = market
	give = goods_given
	take = goods_taken


func is_valid(state: GameState) -> bool:
	return _market.trade_problem(state, give, take).is_empty()


func apply(state: GameState) -> void:
	var worth := _market.sale_value(state, give) + _market.purchase_value(state, take)
	_market.trade(state, give, take)
	RegionSystem.reward_trade(state, _market.def.every_days, worth)
	state.market.remember_trade(give, take)

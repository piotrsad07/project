class_name SetForTradeCommand
extends Command
## "Settlers may take this good" or "keep it for the merchant".

var resource: ResourceDef
var for_trade: bool


func _init(good: ResourceDef, keep_for_trade: bool) -> void:
	resource = good
	for_trade = keep_for_trade


func is_valid(state: GameState) -> bool:
	return Market.can_trade(resource) and state.market.is_for_trade(resource) != for_trade


func apply(state: GameState) -> void:
	state.market.set_for_trade(resource, for_trade)

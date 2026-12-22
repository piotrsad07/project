class_name SetKeepAmountCommand
extends Command
## "Never sell this good below this many."

var resource: ResourceDef
var amount: int


func _init(good: ResourceDef, keep_at_least: int) -> void:
	resource = good
	amount = keep_at_least


func is_valid(state: GameState) -> bool:
	return Market.can_trade(resource) and amount >= 0 and state.market.keep_of(resource) != amount


func apply(state: GameState) -> void:
	state.market.set_keep(resource, amount)

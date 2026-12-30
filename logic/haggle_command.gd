class_name HaggleCommand
extends Command
## "Haggle with the merchant for a better price."

var _market: Market


func _init(market: Market) -> void:
	_market = market


func is_valid(state: GameState) -> bool:
	return _market.haggle_problem(state).is_empty()


func apply(state: GameState) -> void:
	_market.haggle(state)

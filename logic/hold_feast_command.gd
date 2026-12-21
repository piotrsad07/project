class_name HoldFeastCommand
extends Command
## "Hold the harvest feast." Valid in the feast season, once a year, with enough food stored.

var _feast: FeastService


func _init(feast: FeastService) -> void:
	_feast = feast


func is_valid(state: GameState) -> bool:
	return _feast.can_hold(state)


func apply(state: GameState) -> void:
	_feast.hold(state)

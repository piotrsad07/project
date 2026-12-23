class_name SetReserveCommand
extends Command
## "Keep this many of this good back from workshops and from selling." 0 = keep none back.

var resource: ResourceDef
var amount: int


func _init(good: ResourceDef, keep_back: int) -> void:
	resource = good
	amount = keep_back


func is_valid(state: GameState) -> bool:
	return resource != null and amount >= 0 and state.reserves.of(resource) != amount


func apply(state: GameState) -> void:
	state.reserves.set_amount(resource, amount)

class_name SetAutoWelcomeCommand
extends Command
## "Choose which strangers are welcomed without asking." One who waits now and passes is
## let in at once, if there is a bed and food.

var welcome: int


func _init(rule: int) -> void:
	welcome = rule


func is_valid(_state: GameState) -> bool:
	return welcome >= 0 and welcome < VillageOrders.WELCOME_KEYS.size()


func apply(state: GameState) -> void:
	state.village_orders.welcome = welcome as VillageOrders.Welcome
	state.welcome_rule_changed.emit()

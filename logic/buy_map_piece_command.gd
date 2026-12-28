class_name BuyMapPieceCommand
extends Command
## "Buy the merchant's map piece." The last piece shows where a cache lies: a ruin to search.


func is_valid(state: GameState) -> bool:
	var numbers := state.rules.visitors if state.rules != null else null
	var market := state.rules.market if state.rules != null else null
	return numbers != null and market != null and state.visitors.offer_day == state.clock.day() \
			and state.clock.hour() >= market.arrive_hour and state.clock.hour() < market.leave_hour \
			and state.treasury.can_pay(numbers.piece_silver)


func apply(state: GameState) -> void:
	var numbers := state.rules.visitors
	state.treasury.pay(numbers.piece_silver)
	state.visitors.offer_day = 0
	state.visitors.pieces += 1
	if state.visitors.pieces >= numbers.pieces_needed and VisitorSystem.place_cache(state):
		state.visitors.pieces = 0
		var line := "The map is whole: it marks a ruin far from the village"
		state.chronicle.add(&"map", line)
		state.messages.add(&"people", line)
	state.visitors.changed.emit()

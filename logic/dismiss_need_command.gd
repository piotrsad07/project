class_name DismissNeedCommand
extends Command
## "Hide this Village need for a while." A fire can't be hidden.

var key: String
var hours: float


func _init(line_key: String, hide_hours: float) -> void:
	key = line_key
	hours = hide_hours


func is_valid(state: GameState) -> bool:
	return key != "" and not key.begins_with(VillageNeeds.FIRE_KEY) and hours > 0.0 \
			and state.dismissed_needs.get(key, 0.0) <= state.clock.total_hours


func apply(state: GameState) -> void:
	state.dismissed_needs[key] = state.clock.total_hours + hours
	state.need_dismissed.emit()

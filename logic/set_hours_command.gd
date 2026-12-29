class_name SetHoursCommand
extends Command
## "Work these hours here": a length (-1 short, 0 normal, 1 long) and a shift (-1 early,
## 0 normal, 1 late) for one finished workplace. The two combine (DailyRoutineDef.hours_for).

var building: PlacedBuilding
var length: int
var shift: int


func _init(workplace: PlacedBuilding, hours_length: int, hours_shift: int) -> void:
	building = workplace
	length = hours_length
	shift = hours_shift


func is_valid(state: GameState) -> bool:
	if building == null or not state.buildings.has(building) or building.is_under_construction():
		return false
	if building.type.worker_slots <= 0 or absi(length) > 1 or absi(shift) > 1:
		return false
	return length != building.hours_length or shift != building.hours_shift


func apply(_state: GameState) -> void:
	building.hours_length = length
	building.hours_shift = shift

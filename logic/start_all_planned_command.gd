class_name StartAllPlannedCommand
extends Command
## "Start every planned building that can start", in the order they were placed. Those that
## can't (not enough goods, someone on the spot) stay planned.

## How many apply() started.
var started: int = 0


func is_valid(state: GameState) -> bool:
	return state.buildings.any(func(b: PlacedBuilding) -> bool: return b.is_planned() and state.start_problem(b) == "")


func apply(state: GameState) -> void:
	for building in state.buildings.duplicate():
		if building.is_planned() and state.start_problem(building) == "":
			state.start_site(building)
			started += 1


## "Started 2 buildings, 1 still planned (Needs 10 wood more)". Call it after execute().
func summary(state: GameState) -> String:
	var left := state.buildings.filter(func(b: PlacedBuilding) -> bool: return b.is_planned())
	var text := "Started %d %s" % [started, "building" if started == 1 else "buildings"]
	if not left.is_empty():
		text += ", %d still planned (%s)" % [left.size(), state.start_problem(left[0])]
	return text

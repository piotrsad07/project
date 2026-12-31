class_name PlaceWallLineCommand
extends Command
## "Build this wall along these tiles." Each tile is its own construction site, turned so its
## door (where the builders stand) is beside the line, not on it. Tiles that can't take it are
## skipped. All or nothing on cost, unless only planned.

var building_type: BuildingDef
var cells: Array[Vector2i]
var planned: bool


func _init(type: BuildingDef, line: Array[Vector2i], as_plan: bool = false) -> void:
	building_type = type
	cells = line
	planned = as_plan


func is_valid(state: GameState) -> bool:
	var free := 0
	for i in cells.size():
		if rotation_for(state, i) >= 0:
			free += 1
	if free == 0:
		return false
	var cost: Dictionary[ResourceDef, int] = {}
	for resource in building_type.cost:
		cost[resource] = building_type.cost[resource] * free
	return planned or state.stockpile.can_afford(cost)


func apply(state: GameState) -> void:
	for i in cells.size():
		var turn := rotation_for(state, i)
		if turn >= 0:
			var site := state.add_construction_site(building_type, cells[i], turn, planned)
			state.history.record_site(site)


## The turn for the piece on cells[index] (-1 = it can't go there). Across a west-east line the
## wall faces south (0), across a north-south line west (90).
func rotation_for(state: GameState, index: int) -> int:
	var cell := cells[index]
	var upright := false
	for other in [index - 1, index + 1]:
		if other >= 0 and other < cells.size() and cells[other].x == cell.x:
			upright = true
	for turn: int in ([90, 270, 0, 180] if upright else [0, 180, 90, 270]):
		var door := PlacedBuilding.new(building_type, cell, turn).entrance_cell()
		if not cells.has(door) and state.can_place(building_type, cell, turn):
			return turn
	return -1

class_name FreeTimeState
extends RefCounted
## What free time leaves behind (kept by GameState, saved): the kitchen gardens behind the
## houses, the day of the last story and the children who caught a passion from one.
##
## A garden is one tile that blocks nothing. It belongs to the house at a grid position, and it
## is gone as soon as the house is, or something is built, laid or grown on its tile.

signal gardens_changed

## How a garden looks, after the gardener's strongest passion.
const FLOWERS := &"flowers"
const VEGETABLES := &"vegetables"
const HERBS := &"herbs"

## Keyed by the house's grid_position. Values: {"cell": Vector2i, "style": StringName,
## "tended": int, "tended_day": int, "harvest_year": int}.
var gardens: Dictionary[Vector2i, Dictionary] = {}
var last_story_day: int = 0
## settler_id of the children who have caught their one passion from a story.
var inspired: Array[int] = []

var _state: WeakRef


func _init(state: GameState) -> void:
	_state = weakref(state)
	state.building_placed.connect(func(_b: PlacedBuilding) -> void: prune())
	state.building_removed.connect(func(_b: PlacedBuilding) -> void: prune())
	state.building_moved.connect(func(_b: PlacedBuilding, _old: Array[Vector2i]) -> void: prune())
	state.road_placed.connect(func(_c: Vector2i, _r: RoadDef) -> void: prune())
	state.tile_changed.connect(func(_c: Vector2i) -> void: prune())


## The garden of this house, or {} if it has none.
func garden_of(house: PlacedBuilding) -> Dictionary:
	return gardens.get(house.grid_position, {}) if house != null else {}


## The tile where this house's garden is or would be: behind the house (opposite the door), else
## beside it. Null if there is no free tile.
func spot_for(house: PlacedBuilding) -> Variant:
	var garden := garden_of(house)
	if not garden.is_empty():
		return garden["cell"]
	var cells := house.cells()
	var door := house.entrance_cell()
	var front := Vector2i.ZERO
	for direction: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
		if cells.has(door - direction):
			front = direction
	if front == Vector2i.ZERO:
		return null
	for direction: Vector2i in [-front, Vector2i(front.y, -front.x), Vector2i(-front.y, front.x)]:
		for cell in cells:
			var next := cell + direction
			if not cells.has(next) and _is_free(next):
				return next
	return null


## Counts one visit to the house's garden (once a day at most). Makes the garden on the first.
func tend(house: PlacedBuilding, day: int, style: StringName) -> void:
	var garden := garden_of(house)
	if garden.is_empty():
		var cell: Variant = spot_for(house)
		if cell == null:
			return
		garden = {"cell": cell, "style": style, "tended": 0, "tended_day": 0, "harvest_year": 0}
		gardens[house.grid_position] = garden
		gardens_changed.emit()
	if garden["tended_day"] != day:
		garden["tended_day"] = day
		garden["tended"] += 1


## Removes the gardens whose house is gone or whose tile is taken.
func prune() -> void:
	var state: GameState = _state.get_ref()
	if state == null or gardens.is_empty():
		return
	var houses: Dictionary[Vector2i, bool] = {}
	var doors: Dictionary[Vector2i, bool] = {}
	for building in state.buildings:
		doors[building.entrance_cell()] = true
		if building.type.is_house() and not building.is_under_construction():
			houses[building.grid_position] = true
	var gone := gardens.keys().filter(func(key: Vector2i) -> bool:
		var cell: Vector2i = gardens[key]["cell"]
		return not houses.has(key) or doors.has(cell) or not state.is_tile_buildable(cell))
	for key: Vector2i in gone:
		gardens.erase(key)
	if not gone.is_empty():
		gardens_changed.emit()


func to_dictionary() -> Dictionary:
	var list: Array = []
	for key in gardens:
		var garden: Dictionary = gardens[key]
		var cell: Vector2i = garden["cell"]
		list.append([key.x, key.y, cell.x, cell.y, String(garden["style"]), garden["tended"],
				garden["tended_day"], garden["harvest_year"]])
	return {"gardens": list, "last_story_day": last_story_day, "inspired": inspired.duplicate()}


## Loads what to_dictionary wrote (older saves have nothing). Bad entries are skipped.
func read(data: Dictionary) -> void:
	gardens.clear()
	inspired.clear()
	last_story_day = int(data.get("last_story_day", 0))
	for id in data.get("inspired", []):
		inspired.append(int(id))
	for entry in data.get("gardens", []):
		if entry is Array and entry.size() == 8:
			gardens[Vector2i(int(entry[0]), int(entry[1]))] = {
				"cell": Vector2i(int(entry[2]), int(entry[3])), "style": StringName(str(entry[4])),
				"tended": int(entry[5]), "tended_day": int(entry[6]), "harvest_year": int(entry[7])}
	gardens_changed.emit()


func _is_free(cell: Vector2i) -> bool:
	var state: GameState = _state.get_ref()
	if not state.is_tile_buildable(cell) or state.is_entrance_tile(cell):
		return false
	return not gardens.values().any(func(garden: Dictionary) -> bool: return garden["cell"] == cell)

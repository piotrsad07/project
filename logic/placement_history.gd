class_name PlacementHistory
extends RefCounted
## Remembers the last thing the player put on the map, so it can be taken back with everything
## refunded (UndoPlacementCommand). One step only: a new placement replaces the old one.
## Covers a building or plan, a move order, a road drag and a field drag.
## Nothing here is saved: after loading there is nothing to undo.

## Sent when a new placement is remembered or the last one is used up.
signal changed

enum Kind { NONE, SITE, ROAD, FIELDS }

var kind: Kind = Kind.NONE

var _site: PlacedBuilding
var _road: RoadDef
var _farm: PlacedBuilding
## The building placed just before an offered road, remembered again once that road is undone.
var _earlier: PlacedBuilding
var _cells: Array[Vector2i] = []
## Road tiles the last road step paved over: cell -> the road that was there.
var _paved: Dictionary = {}


## A construction site, plan or move site.
func record_site(site: PlacedBuilding) -> void:
	_clear()
	kind = Kind.SITE
	_site = site
	changed.emit()


## `paved` holds the roads this step was laid over, so undo puts them back.
func record_road(road: RoadDef, cells: Array[Vector2i], paved: Dictionary = {}) -> void:
	_clear()
	_paved = paved
	kind = Kind.ROAD
	_road = road
	_cells = cells.duplicate()
	changed.emit()


## A step that can't be undone happened, so an older one can't be either.
func forget() -> void:
	_clear()
	changed.emit()


## The building the last step placed, or null if the last step was something else.
func placed_site() -> PlacedBuilding:
	return _site if kind == Kind.SITE else null


## Keeps the building step behind the road just recorded (see PlaceOfferedRoadCommand):
## undoing the road brings it back, so a second undo takes the building.
func keep_earlier_site(site: PlacedBuilding) -> void:
	_earlier = site


func record_fields(farm: PlacedBuilding, cells: Array[Vector2i]) -> void:
	_clear()
	kind = Kind.FIELDS
	_farm = farm
	_cells = cells.duplicate()
	changed.emit()


## True if something of the last placement is still there to take back. A building that has
## been finished is not: that is what Demolish is for.
func is_available(state: GameState) -> bool:
	match kind:
		Kind.SITE:
			return state.buildings.has(_site) and _site.is_under_construction()
		Kind.ROAD:
			return not _road_cells(state).is_empty() or _earlier_is_open(state)
		Kind.FIELDS:
			return not _field_cells(state).is_empty()
	return false


## Why the last placement can't be undone right now ("" if it can).
func problem(state: GameState) -> String:
	if not is_available(state):
		return "Nothing to undo"
	if kind == Kind.ROAD:
		for cell in _road_cells(state):
			if not state.can_remove_road(cell):
				return "Someone is standing on the bridge"
	return ""


## Takes it back without checking. Use execute(UndoPlacementCommand) instead.
func undo(state: GameState) -> void:
	# The offered road was already removed by hand: go straight to the building behind it.
	if kind == Kind.ROAD and _road_cells(state).is_empty() and _earlier_is_open(state):
		kind = Kind.SITE
		_site = _earlier
		_earlier = null
	match kind:
		Kind.SITE:
			# Demolishing a site already gives back all of its materials.
			DemolishBuildingCommand.new(_site.grid_position).apply(state)
		Kind.ROAD:
			_undo_road(state)
		Kind.FIELDS:
			state.fields.remove_cells(_field_cells(state))
	var earlier := _earlier
	_clear()
	if earlier != null:
		kind = Kind.SITE
		_site = earlier
	changed.emit()


## True if the building behind an offered road can still be taken back.
func _earlier_is_open(state: GameState) -> bool:
	return _earlier != null and state.buildings.has(_earlier) and _earlier.is_under_construction()


func _undo_road(state: GameState) -> void:
	var cells := _road_cells(state)
	for cell in cells:
		state.remove_road(cell)
		if _paved.has(cell):
			state.add_road(_paved[cell], cell)
	var cost := RoadLine.total_cost(_road, cells.size())
	for resource in cost:
		state.ledger.take_back(DailyLedger.USED, resource, cost[resource])
	var leftover := state.stockpile.add(cost)
	if leftover.is_empty() or state.rules.pile_type == null:
		return
	var spot: Variant = state.find_building_spot(state.rules.pile_type, cells[0])
	if spot != null:
		state.add_pile(state.rules.pile_type, spot as Vector2i, 0, leftover)


## The tiles that still carry the road that was laid.
func _road_cells(state: GameState) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for cell in _cells:
		if state.road_at(cell) == _road:
			result.append(cell)
	return result


## The tiles that are still fields of that farm.
func _field_cells(state: GameState) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for cell in _cells:
		if state.fields.owner_of(cell) == _farm:
			result.append(cell)
	return result


func _clear() -> void:
	kind = Kind.NONE
	_site = null
	_road = null
	_farm = null
	_earlier = null
	_cells = []
	_paved = {}

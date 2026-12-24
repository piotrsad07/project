class_name SacredGrove
extends RefCounted
## The village's sacred grove: which tiles are its trees, how long it has stood at peace and
## whether one was ever felled. GameState keeps one (GameState.grove); saves store it.
## Woodcutters never take its trees (TreeService); only clearing does, and felling one ends the
## reward for good. Numbers: GroveDef (GameRulesDef.grove). No nodes.

## Sent when the grove's trees change (planted, felled or loaded), so views redraw them.
signal changed
## A grove tree was felled for the first time.
signal felled
## The grove has now stood at peace long enough to give its full reward.
signal matured

enum Mood { NONE, PEACE, DISTURBED, FELLED }

## The grove's trees around its middle tile. Gaps between them keep every tile reachable.
const SHAPE: Array[Vector2i] = [
	Vector2i(0, 0), Vector2i(-2, -1), Vector2i(-1, -2), Vector2i(1, -2), Vector2i(2, -1),
	Vector2i(2, 1), Vector2i(1, 2), Vector2i(-1, 2), Vector2i(-2, 1),
]
## The shape fits in a square this many tiles from the middle.
const HALF_SIZE := 2

## Days it has stood at peace.
var days_at_peace: int = 0
## The day the first grove tree was felled (-1 = never).
var felled_day: int = -1
## Weak, because GameState holds this.
var _state_ref: WeakRef
var _cells: Dictionary[Vector2i, bool] = {}


func _init(state: GameState) -> void:
	_state_ref = weakref(state)
	state.tile_changed.connect(_on_tile_changed)


func def() -> GroveDef:
	var rules := _state().rules
	return rules.grove if rules != null else null


func has(cell: Vector2i) -> bool:
	return _cells.has(cell)


func cells() -> Array[Vector2i]:
	return _cells.keys()


## True if the village has (or had) a grove.
func exists() -> bool:
	return not _cells.is_empty() or felled_day >= 0


## True while no grove tree was ever felled.
func is_sacred() -> bool:
	return exists() and felled_day < 0


func is_mature() -> bool:
	return def() != null and is_sacred() and days_at_peace >= def().mature_days


## Makes these tiles the grove (they should hold trees). Without checks.
func plant(tree_cells: Array[Vector2i]) -> void:
	_cells.clear()
	for cell in tree_cells:
		_cells[cell] = true
	changed.emit()


## True if something the village built lies within the quiet ring of a grove tree.
## Piles of goods don't count: nobody chooses where those fall.
func is_disturbed() -> bool:
	if def() == null:
		return false
	var reach := def().quiet_radius
	for tree in _cells:
		for y in range(tree.y - reach, tree.y + reach + 1):
			for x in range(tree.x - reach, tree.x + reach + 1):
				if _is_disturbing(Vector2i(x, y)):
					return true
	return false


## Every tile of the quiet ring around the grove's trees, while the grove is sacred.
func quiet_cells() -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	if def() == null or not is_sacred():
		return result
	var map_rect := _state().map.rect()
	var found: Dictionary[Vector2i, bool] = {}
	var reach := def().quiet_radius
	for tree in _cells:
		for y in range(tree.y - reach, tree.y + reach + 1):
			for x in range(tree.x - reach, tree.x + reach + 1):
				if map_rect.has_point(Vector2i(x, y)):
					found[Vector2i(x, y)] = true
	result.assign(found.keys())
	return result


## True if building on any of these tiles would disturb the sacred grove.
func would_disturb(footprint: Array[Vector2i]) -> bool:
	if def() == null or not is_sacred():
		return false
	var reach := def().quiet_radius
	for cell in footprint:
		for tree in _cells:
			if maxi(absi(cell.x - tree.x), absi(cell.y - tree.y)) <= reach:
				return true
	return false


func mood() -> Mood:
	if not exists():
		return Mood.NONE
	if felled_day >= 0:
		return Mood.FELLED
	return Mood.DISTURBED if is_disturbed() else Mood.PEACE


## The reason this gives every settler right now (null = none).
func happiness_reason() -> HappinessReason:
	var grove := def()
	if grove == null:
		return null
	match mood():
		Mood.PEACE:
			var points := grove.mature_points if is_mature() else grove.peace_points
			return HappinessReason.new("The sacred grove stands", points)
		Mood.FELLED:
			if _state().clock.day() < felled_day + grove.felled_days:
				return HappinessReason.new("The sacred grove was felled", grove.felled_points)
	return null


## True on the days a mature grove at peace gives the sick an extra day of healing.
func heals_extra_today() -> bool:
	return is_mature() and not is_disturbed() and _state().clock.day() % def().extra_heal_every_days == 0


## Call when a new game day starts.
func on_new_day() -> void:
	if mood() != Mood.PEACE:
		return
	var was_mature := is_mature()
	days_at_peace += 1
	if is_mature() and not was_mature:
		matured.emit()


## {} when there is no grove, else {"cells": [[x, y], ...], "days_at_peace": n, "felled_day": n}.
func to_dictionary() -> Dictionary:
	if not exists():
		return {}
	return {
		"cells": cells().map(func(cell: Vector2i) -> Array: return [cell.x, cell.y]),
		"days_at_peace": days_at_peace,
		"felled_day": felled_day,
	}


## Saves from before the grove have nothing here and load without one.
func read(data: Dictionary) -> void:
	days_at_peace = int(data.get("days_at_peace", 0))
	felled_day = int(data.get("felled_day", -1))
	var loaded: Array[Vector2i] = []
	for entry in data.get("cells", []):
		var cell := Vector2i(int(entry[0]), int(entry[1]))
		if _state().is_on_map(cell) and _state().map.get_tile(cell.x, cell.y) == MapData.Tile.TREE:
			loaded.append(cell)
	plant(loaded)


func _state() -> GameState:
	return _state_ref.get_ref() as GameState


func _is_disturbing(cell: Vector2i) -> bool:
	var state := _state()
	if not state.is_on_map(cell):
		return false
	if state.road_at(cell) != null or state.fields.is_field(cell):
		return true
	var building := state.building_at(cell)
	return building != null and not building.type.is_pile


func _on_tile_changed(cell: Vector2i) -> void:
	if not _cells.has(cell) or _state().map.get_tile(cell.x, cell.y) == MapData.Tile.TREE:
		return
	_cells.erase(cell)
	if felled_day < 0:
		felled_day = _state().clock.day()
		felled.emit()
	changed.emit()

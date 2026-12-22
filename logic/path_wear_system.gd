class_name PathWearSystem
extends RefCounted
## Wears grass into paths where workers walk a lot. Rules only: no nodes, no drawing.
## Every tile has a footstep count. A step adds 1, time takes some away (decay). When a
## count crosses a stage threshold (see PathWearDef) the tile's walking speed, and so its
## pathfinding weight, changes through the PathfindingService, and `stage_changed` is sent.
## Only open grass wears: roads, buildings, trees, stone and water never do.

## Sent when a tile moves to another stage (stage 0 = plain grass again).
signal stage_changed(cell: Vector2i, old_stage: int, new_stage: int)

var _def: PathWearDef
var _state: GameState
var _service: PathfindingService
## Footsteps per worn tile. A tile with no steps is not stored.
var _counts: Dictionary[Vector2i, float] = {}
## The stage each stored tile is at.
var _stages: Dictionary[Vector2i, int] = {}


func _init(state: GameState, service: PathfindingService, wear_def: PathWearDef) -> void:
	_state = state
	_service = service
	_def = wear_def
	state.building_placed.connect(_on_building_placed)
	state.building_moved.connect(func(building: PlacedBuilding, _old_cells: Array[Vector2i]) -> void:
		_on_building_placed(building))
	state.road_placed.connect(_on_road_placed)


## A unit stepped onto this tile: adds one footstep (open grass only).
## Returns true if this step wore the tile into its next stage.
func record_step(cell: Vector2i) -> bool:
	if not _state.is_tile_buildable(cell):
		return false
	var before := stage_at(cell)
	_counts[cell] = _counts.get(cell, 0.0) + 1.0
	_update_stage(cell)
	return stage_at(cell) > before


## Time passes: every count loses `decay_per_second` x delta, and empty tiles are forgotten.
func tick(delta: float) -> void:
	var loss := _def.decay_per_second * delta
	for cell in _counts.keys():
		var left: float = _counts[cell] - loss
		if left <= 0.0:
			_counts.erase(cell)
		else:
			_counts[cell] = left
		_update_stage(cell)


## Footsteps counted on a tile (0 if none).
func count_at(cell: Vector2i) -> float:
	return _counts.get(cell, 0.0)


## Stage of a tile: 0 = plain grass, 1 = trampled, and so on (see the PathWearDef).
func stage_at(cell: Vector2i) -> int:
	return _stages.get(cell, 0)


## Every tile that currently has footsteps counted, as cell -> count (a copy).
func counts() -> Dictionary[Vector2i, float]:
	return _counts.duplicate()


## Restores saved footstep counts ([x, y, count] entries) and refreshes each tile's stage.
func import_counts(entries: Array) -> void:
	for entry in entries:
		var cell := Vector2i(int(entry[0]), int(entry[1]))
		var amount := float(entry[2])
		if amount <= 0.0:
			continue
		_counts[cell] = amount
		_update_stage(cell)


## The definition this system uses.
func definition() -> PathWearDef:
	return _def


## Works out a tile's stage from its count and, if it changed, updates the speed and tells everyone.
func _update_stage(cell: Vector2i) -> void:
	var old_stage := stage_at(cell)
	var new_stage := _def.stage_for(_counts.get(cell, 0.0))
	if new_stage == old_stage:
		return
	if new_stage == 0:
		_stages.erase(cell)
	else:
		_stages[cell] = new_stage
	_service.set_wear_speed(cell, _def.speed_multiplier_of(new_stage))
	stage_changed.emit(cell, old_stage, new_stage)


## A road or building takes over a tile: its wear is gone.
func _forget(cell: Vector2i) -> void:
	_counts.erase(cell)
	_update_stage(cell)


func _on_building_placed(building: PlacedBuilding) -> void:
	for cell in building.cells():
		_forget(cell)


func _on_road_placed(cell: Vector2i, _road: RoadDef) -> void:
	_forget(cell)

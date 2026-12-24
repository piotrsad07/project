class_name MasterView
extends Node3D
## The wandering master standing by the door of the house that took them in.

const COLOR := Color(0.85, 0.66, 0.25)
## Tiles to the side of the door, so a stranger at the same door stays visible.
const SIDE := Vector2(0.3, 0.0)

var _stories: LifeStories
var _map_view: MapView
var _model: UnitModel


func setup(stories: LifeStories, map_view: MapView) -> void:
	_stories = stories
	_map_view = map_view
	stories.master.changed.connect(refresh)
	refresh()


## True while the master is drawn.
func is_shown() -> bool:
	return _model != null


func refresh() -> void:
	if _model != null:
		remove_child(_model)
		_model.queue_free()
		_model = null
	if _stories.master.house == null:
		return
	_model = UnitModel.create(COLOR, _map_view.settings.tile_size)
	add_child(_model)
	_follow_door()


## A moved house takes the master with it.
func _process(_delta: float) -> void:
	if _model != null and _stories.master.house != null:
		_follow_door()


func _follow_door() -> void:
	var cell := _stories.master.house.entrance_cell()
	_model.position = _map_view.tile_units_to_world(Worker.tile_centre(cell) + SIDE)

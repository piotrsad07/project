class_name PauseWatch
extends RefCounted
## Decides whether the game should pause after a frame: the player's goal was reached, or news
## of a ticked kind came in. It only answers; Main runs PauseGameCommand. No nodes.

var _state: GameState
var _system: WorkerSystem
var _news: Array[MessageEntry] = []
var _places: Array[PlacedBuilding] = []
var _goal_reached := false


func _init(state: GameState, system: WorkerSystem) -> void:
	_state = state
	_system = system
	state.messages.added.connect(func(entry: MessageEntry, _who: Worker, where: PlacedBuilding) -> void:
		_news.append(entry)
		_places.append(where))


## Forgets what happened between frames (the player's own actions don't pause).
func begin_frame() -> void:
	_news.clear()
	_places.clear()
	_goal_reached = false


## Call after each slice of game time.
func check_goal() -> void:
	var goal := _state.pause_goal
	if goal.kind == PauseGoal.NONE or not goal.is_reached(_state, _system.workers.size()):
		return
	var text := "Goal reached: %s. The game is paused." % goal.describe(_state)
	goal.clear()
	_goal_reached = true
	_state.messages.add(&"goal", text)


## True if the frame's goal or news call for a pause. `ticked` are the kinds the player chose.
func wants_pause(ticked: Array[StringName]) -> bool:
	if _goal_reached:
		return true
	for i in _news.size():
		# Read now, not when it came: an old age death gets its kind just after it is logged.
		var kind := _news[i].kind
		if not kind in ticked:
			continue
		# Only a fire that is burning, not "the fire is out". A stranger who was already let in
		# (or left) needs no pause.
		if kind == &"fire" and (_places[i] == null or not _places[i].is_burning()):
			continue
		if kind == &"stranger" and _state.stranger == null:
			continue
		return true
	return false

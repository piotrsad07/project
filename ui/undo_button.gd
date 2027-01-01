class_name UndoButton
extends Button
## "Undo (Ctrl+Z)", shown near the bottom of the screen for a few real seconds after the player
## puts something on the map (GameRulesDef.undo_seconds). Ctrl+Z only works while it shows.

## Sent with a short sentence about what happened (shown as a message).
signal message(text: String)

var _state: GameState
var _left := 0.0


func _init() -> void:
	name = "UndoButton"
	focus_mode = Control.FOCUS_NONE
	visible = false
	set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	offset_top = -112.0
	offset_bottom = -76.0
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	pressed.connect(undo)


func setup(state: GameState) -> void:
	_state = state
	state.history.changed.connect(_on_history_changed)


## Takes back the last placement while the offer is open. False if there was nothing to undo.
func undo() -> bool:
	if not visible:
		return false
	var problem := _state.history.problem(_state)
	if _state.execute(UndoPlacementCommand.new()):
		message.emit("Undone")
	else:
		message.emit(problem)
	return true


## Real seconds left on the offer.
func seconds_left() -> float:
	return _left if visible else 0.0


func _on_history_changed() -> void:
	_left = _state.rules.undo_seconds if _state.history.kind != PlacementHistory.Kind.NONE else 0.0
	_refresh()


func _process(delta: float) -> void:
	if not visible:
		return
	_left -= delta
	_refresh()


func _refresh() -> void:
	visible = _left > 0.0 and _state.history.is_available(_state)
	text = "Undo (%s)  %d s" % [KeyBindings.label(&"undo_placement"), ceili(_left)]

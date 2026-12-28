class_name ConfirmDialog
extends ConfirmationDialog
## The yes/no question window. `ask(text, action)` shows it and runs `action` only on OK
## (Cancel, Esc and the close button do nothing). After `setup(state)` the game also stands still
## while it is open, and the player's own pause and speed come back when it closes.

const WIDTH := 420

var _state: GameState
var _hold := ClockHold.new()
var _action: Callable


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	title = "Are you sure?"
	dialog_autowrap = true
	min_size = Vector2i(WIDTH, 0)
	confirmed.connect(_on_confirmed)
	visibility_changed.connect(_on_visibility_changed)


## The game to hold still while asking. Not needed where it already stands still (the Esc menu).
func setup(state: GameState) -> void:
	_state = state


func ask(text: String, action: Callable, heading: String = "Are you sure?") -> void:
	_action = action
	title = heading
	dialog_text = text
	if _state != null:
		_hold.hold(_state)
	reset_size()
	popup_centered()


## Closes it without doing anything and lets the game go on.
func dismiss() -> void:
	hide()
	_release()


func _on_confirmed() -> void:
	_release()   # first, so the action (a save, say) sees the player's own pause
	if _action.is_valid():
		_action.call()


func _on_visibility_changed() -> void:
	if not visible:
		_release()


func _release() -> void:
	if _state != null:
		_hold.release(_state)

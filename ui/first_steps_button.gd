class_name FirstStepsButton
extends Button
## "First steps 2 of 4" at the foot of the Village needs note. It opens the scroll again.

## Real seconds between two checks.
const CHECK_SECONDS := 0.5

## Returns the text to show, or "" to hide the button.
var _text_of: Callable
var _wait := 0.0


func _init() -> void:
	name = "FirstStepsButton"
	focus_mode = Control.FOCUS_NONE
	visible = false


func setup(text_of: Callable) -> void:
	_text_of = text_of
	refresh()


func _process(delta: float) -> void:
	_wait -= delta
	if _wait <= 0.0:
		refresh()


func refresh() -> void:
	_wait = CHECK_SECONDS
	if not _text_of.is_valid():
		return
	var shown: String = _text_of.call()
	text = shown
	visible = not shown.is_empty()

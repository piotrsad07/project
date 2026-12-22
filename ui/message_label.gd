class_name MessageLabel
extends Label
## Short message near the bottom of the screen that fades out by itself. News that is about
## a settler or a building can be clicked (select_building) to jump there; it stays longer.

## Seconds the message stays fully visible before fading.
@export var show_seconds: float = 2.0
## Seconds the fade-out takes.
@export var fade_seconds: float = 1.0
## Seconds a clickable message stays fully visible.
@export var clickable_seconds: float = 6.0

var _tween: Tween
var _on_click: Callable


func _ready() -> void:
	modulate.a = 0.0


## Shows a message. With `on_click` it can be clicked while it is on screen.
func show_message(message: String, on_click: Callable = Callable()) -> void:
	text = message
	modulate.a = 1.0
	_set_click(on_click)
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_interval(clickable_seconds if on_click.is_valid() else show_seconds)
	_tween.tween_property(self, "modulate:a", 0.0, fade_seconds)
	_tween.tween_callback(_set_click.bind(Callable()))


func is_clickable() -> bool:
	return _on_click.is_valid()


## Same as clicking the message. Returns false if it can't be clicked.
func click() -> bool:
	if not _on_click.is_valid():
		return false
	var action := _on_click
	if _tween != null:
		_tween.kill()
	modulate.a = 0.0
	_set_click(Callable())
	action.call()
	return true


func _gui_input(event: InputEvent) -> void:
	if event.is_action_pressed("select_building") and click():
		accept_event()


## A faded or plain message lets the mouse through to the world.
func _set_click(on_click: Callable) -> void:
	_on_click = on_click
	var clickable := on_click.is_valid()
	mouse_filter = Control.MOUSE_FILTER_STOP if clickable else Control.MOUSE_FILTER_IGNORE
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if clickable else Control.CURSOR_ARROW
	tooltip_text = "Click to go there" if clickable else ""

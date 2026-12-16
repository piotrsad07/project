class_name MessageLabel
extends Label
## Short message near the bottom of the screen that fades out by itself.

## Seconds the message stays fully visible before fading.
@export var show_seconds: float = 2.0
## Seconds the fade-out takes.
@export var fade_seconds: float = 1.0

var _tween: Tween


func _ready() -> void:
	modulate.a = 0.0


func show_message(message: String) -> void:
	text = message
	modulate.a = 1.0
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_interval(show_seconds)
	_tween.tween_property(self, "modulate:a", 0.0, fade_seconds)

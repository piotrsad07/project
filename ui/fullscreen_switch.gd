class_name FullscreenSwitch
extends CheckBox
## The "Fullscreen" box of the Settings page. It remembers the choice (ViewSettings). The game
## applies it at start (see apply_saved); a test that builds the game screen keeps its window.

var _settings: ViewSettings


func _init(settings_path: String = ResourcePins.DEFAULT_PATH) -> void:
	_settings = ViewSettings.new(settings_path)
	name = "Fullscreen"
	text = "Fullscreen"
	size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_settings.load_or_default()
	set_pressed_no_signal(_settings.fullscreen)
	toggled.connect(_on_toggled)


## Puts the window the way the player last chose.
static func apply_saved(window: Window) -> void:
	var settings := ViewSettings.new()
	settings.load_or_default()
	_apply(window, settings.fullscreen)


static func _apply(window: Window, on: bool) -> void:
	if Engine.is_embedded_in_editor():   # the editor's own game view can't be resized
		return
	window.mode = Window.MODE_FULLSCREEN if on else Window.MODE_WINDOWED


func _on_toggled(on: bool) -> void:
	_settings.load_or_default()   # keep what was changed elsewhere since
	_settings.set_fullscreen(on)
	_apply(get_window(), on)

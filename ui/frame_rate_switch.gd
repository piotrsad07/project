class_name FrameRateSwitch
extends CheckBox
## The "Show frame rate" box in the Esc menu. It remembers the choice (ViewSettings) and owns
## the counter, which shows while the box is ticked, also with the menu closed.

var counter: FrameRateCounter
var _settings := ViewSettings.new()


func _init(settings_path: String = ResourcePins.DEFAULT_PATH) -> void:
	_settings = ViewSettings.new(settings_path)
	name = "FrameRate"
	text = "Show frame rate"
	size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	counter = FrameRateCounter.new()
	add_child(counter)
	_settings.load_or_default()
	set_pressed_no_signal(_settings.show_frame_rate)
	counter.set_shown(_settings.show_frame_rate)
	toggled.connect(_on_toggled)


func _on_toggled(on: bool) -> void:
	_settings.load_or_default()   # keep what was changed elsewhere since
	_settings.set_show_frame_rate(on)
	counter.set_shown(on)

class_name VolumeSlider
extends HBoxContainer
## One volume slider of the Settings page. It sets the loudness of one audio bus (see
## default_bus_layout.tres) and remembers it (ViewSettings).

var slider: HSlider
var _bus: StringName
var _title: String
var _label: Label
var _settings: ViewSettings


func _init(bus: StringName, title: String, settings_path: String = ResourcePins.DEFAULT_PATH) -> void:
	_bus = bus
	_title = title
	_settings = ViewSettings.new(settings_path)
	name = "Volume" + String(bus)
	size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_label = Label.new()
	_label.custom_minimum_size = Vector2(150, 0)
	add_child(_label)
	slider = HSlider.new()
	slider.max_value = 100.0
	slider.step = 5.0
	slider.custom_minimum_size = Vector2(220, 0)
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	add_child(slider)
	_settings.load_or_default()
	slider.set_value_no_signal(_settings.volumes[_bus] * 100.0)
	_show_value()
	_apply()
	slider.value_changed.connect(_on_value_changed)


func _on_value_changed(_value: float) -> void:
	_settings.load_or_default()   # keep what was changed elsewhere since
	_settings.set_volume(_bus, slider.value / 100.0)
	_show_value()
	_apply()


func _apply() -> void:
	var index := AudioServer.get_bus_index(_bus)
	AudioServer.set_bus_volume_db(index, linear_to_db(slider.value / 100.0))
	AudioServer.set_bus_mute(index, slider.value <= 0.0)


func _show_value() -> void:
	_label.text = "%s %d%%" % [_title, int(slider.value)]

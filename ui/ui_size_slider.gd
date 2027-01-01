class_name UiSizeSlider
extends HBoxContainer
## The "UI size" slider in the Esc menu. It scales the whole UI and text and remembers the
## choice (ViewSettings). The size is applied when the mouse lets go, so the slider doesn't
## move away under the mouse while it is dragged.

var slider: HSlider
var _label: Label
var _settings: ViewSettings
var _dragging := false


func _init(settings_path: String = ResourcePins.DEFAULT_PATH) -> void:
	_settings = ViewSettings.new(settings_path)
	name = "UiSize"
	size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_label = Label.new()
	_label.custom_minimum_size = Vector2(150, 0)   # lines up with the volume sliders
	add_child(_label)
	slider = HSlider.new()
	slider.min_value = ViewSettings.MIN_UI_SIZE * 100.0
	slider.max_value = ViewSettings.MAX_UI_SIZE * 100.0
	slider.step = 5.0
	slider.custom_minimum_size = Vector2(220, 0)
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	add_child(slider)
	_settings.load_or_default()
	slider.set_value_no_signal(_settings.ui_size * 100.0)
	_show_value()
	slider.value_changed.connect(_on_value_changed)
	slider.drag_started.connect(func() -> void: _dragging = true)
	slider.drag_ended.connect(_on_drag_ended)


func _ready() -> void:
	_apply()


func _on_value_changed(_value: float) -> void:
	_show_value()
	if not _dragging:
		_choose()


func _on_drag_ended(_changed: bool) -> void:
	_dragging = false
	_choose()


func _choose() -> void:
	_settings.load_or_default()   # keep what was changed elsewhere since
	_settings.set_ui_size(slider.value / 100.0)
	_apply()


func _apply() -> void:
	get_window().content_scale_factor = slider.value / 100.0


func _show_value() -> void:
	_label.text = "UI size %d%%" % int(slider.value)

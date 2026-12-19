class_name ClockPanel
extends PanelContainer
## Top middle, under the resource bar: "Day 1, 06:00", a pause button and one button per speed
## step (1x to 5x, the active one is pressed in). Buttons run commands; the panel never
## changes the clock itself.

var _state: GameState
var _speed_buttons: Dictionary[int, Button] = {}

@onready var _time_label: Label = $Margin/Row/TimeLabel
@onready var _pause_button: Button = $Margin/Row/PauseButton
@onready var _row: HBoxContainer = $Margin/Row


func setup(state: GameState) -> void:
	_state = state
	_pause_button.pressed.connect(_on_pause_pressed)
	for step in state.clock.def.speed_steps:
		_add_speed_button(step)
	state.clock.speed_changed.connect(_on_clock_changed)
	state.clock.paused_changed.connect(_on_clock_changed)
	_refresh_buttons()
	refresh_time()


func _process(_delta: float) -> void:
	if _state != null:
		refresh_time()


## Shows the current day and time (cheap: the text is only set when it changes).
func refresh_time() -> void:
	var text := _state.clock.describe_with_season()
	if _time_label.text != text:
		_time_label.text = text


func _add_speed_button(step: int) -> void:
	var button := Button.new()
	button.text = "%dx" % step
	button.focus_mode = Control.FOCUS_NONE
	button.toggle_mode = true
	button.pressed.connect(_on_speed_pressed.bind(step))
	_row.add_child(button)
	_speed_buttons[step] = button


func _on_speed_pressed(step: int) -> void:
	_state.execute(SetGameSpeedCommand.new(step))
	_refresh_buttons()


func _on_pause_pressed() -> void:
	_state.execute(TogglePauseCommand.new())
	_refresh_buttons()


func _on_clock_changed(_value: Variant) -> void:
	_refresh_buttons()


func _refresh_buttons() -> void:
	_pause_button.set_pressed_no_signal(_state.clock.paused)
	for step in _speed_buttons:
		_speed_buttons[step].set_pressed_no_signal(step == _state.clock.speed)

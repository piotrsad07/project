class_name ClockPanel
extends VBoxContainer
## Top right: a sundial whose sun follows the game hour, a ribbon with the season, day and time
## ("Paused" and red while paused), a pause button and one button per speed step (1x to 5x, the
## active one is pressed in). Buttons run commands; the panel never changes the clock itself.

const PAUSED_TEXT := "Paused"

var _state: GameState
var _speed_buttons: Dictionary[int, Button] = {}

@onready var _dial: SundialFace = $Sundial
@onready var _ribbon: RibbonLabel = $Ribbon
@onready var _pause_button: Button = $Buttons/PauseButton
@onready var _row: HBoxContainer = $Buttons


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


## Updates the sun and the ribbon text (cheap: only changed values redraw).
func refresh_time() -> void:
	var clock := _state.clock
	var hour_now := float(clock.hour()) + float(clock.minute()) / 60.0
	_dial.set_time(hour_now, clock.def.sunrise_hour, clock.def.sunset_hour)
	_ribbon.paused = clock.paused
	_ribbon.text = PAUSED_TEXT if clock.paused else _time_text(clock)


## The season and time, with today's weather after it unless it is fine.
func _time_text(clock: GameClock) -> String:
	var weather := WeatherService.today(_state.rules.weather, clock)
	if WeatherService.is_flood_day(_state.rules.weather, clock, clock.day()):
		return "%s, Flood" % clock.describe_with_season()
	if weather == null or weather.particle_color.a <= 0.0:
		return clock.describe_with_season()
	return "%s, %s" % [clock.describe_with_season(), weather.display_name]


## What the ribbon shows right now.
func ribbon_text() -> String:
	return _ribbon.text


func is_ribbon_paused() -> bool:
	return _ribbon.paused


## Where the sun is drawn, in the dial's coordinates.
func sun_position() -> Vector2:
	return _dial.sun_position()


## Radians: PI at sunrise, PI / 2 at the middle of the day, 0 at sunset.
static func sun_angle(hour_of_day: float, sunrise_hour: float, sunset_hour: float) -> float:
	return SundialFace.sun_angle(hour_of_day, sunrise_hour, sunset_hour)


func _add_speed_button(step: int) -> void:
	var button := Button.new()
	button.text = "%dx" % step
	button.focus_mode = Control.FOCUS_NONE
	button.toggle_mode = true
	button.theme_type_variation = &"SpeedButton"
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
	refresh_time()


func _refresh_buttons() -> void:
	_pause_button.set_pressed_no_signal(_state.clock.paused)
	for step in _speed_buttons:
		_speed_buttons[step].set_pressed_no_signal(step == _state.clock.speed)


## While a parchment scroll is open the game is held paused for the player: the pause and speed
## buttons are switched off so nothing can upset the pause and speed the scroll gives back.
func set_locked(locked: bool) -> void:
	_pause_button.disabled = locked
	for step in _speed_buttons:
		_speed_buttons[step].disabled = locked


func is_locked() -> bool:
	return _pause_button.disabled

class_name ClockPanel
extends VBoxContainer
## Top right: a sundial whose sun follows the game hour, a ribbon with the season, day and time
## ("Paused" and red while paused), a pause button, one button per speed step (1x to 5x, the
## active one is pressed in), a Time button (the Time scroll) and short lines about what is coming.
## Buttons run commands; the panel never changes the clock itself.

signal time_pressed

const PAUSED_TEXT := "Paused"
const NOTE_WIDTH := 214.0
## Extra room left of the Time button.
const TIME_GAP := 4

var _state: GameState
var _speed_buttons: Dictionary[float, Button] = {}
var _forward_button: Button
var _system: WorkerSystem
var _market: Market
var _feast: FeastService
var _notes: Label
var _night_factor := 1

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
	_add_forward_button()
	_add_time_button()
	for button in _row.find_children("*", "Button", true, false):
		button.add_child(KeyFace.new())
	_notes = Label.new()
	_notes.theme_type_variation = &"SundialNote"
	_notes.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_notes.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_notes.custom_minimum_size.x = NOTE_WIDTH
	_notes.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	add_child(_notes)
	_refresh_buttons()
	refresh_time()


## What the lines about the market day and the feast are worked out from.
func set_calendar(system: WorkerSystem, market: Market, feast: FeastService) -> void:
	_system = system
	_market = market
	_feast = feast
	refresh_time()


## How many times faster the night is running right now (1 = not).
func set_night_factor(factor: int) -> void:
	_night_factor = factor


## The lines under the buttons.
func note_text() -> String:
	return _notes.text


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
	_refresh_notes()


func _refresh_notes() -> void:
	var lines: PackedStringArray = []
	for line in [CalendarLines.season_line(_state.clock),
			CalendarLines.events_line(_state, _market, _feast)]:
		if not line.is_empty():
			lines.append(line)
	if _night_factor > 1 and not _state.clock.paused:
		lines.append("Everyone sleeps: %d times faster" % _night_factor)
	var text := "\n".join(lines)
	if _notes.text != text:
		_notes.text = text


func _add_forward_button() -> void:
	_forward_button = Button.new()
	_forward_button.name = "ForwardButton"
	_forward_button.text = "+1h"
	_forward_button.tooltip_text = "Play one hour, then stay paused (;)"
	_forward_button.focus_mode = Control.FOCUS_NONE
	_forward_button.theme_type_variation = &"SpeedButton"
	_forward_button.pressed.connect(func() -> void: _state.execute(ForwardHourCommand.new()))
	_row.add_child(_forward_button)


func _add_time_button() -> void:
	var button := Button.new()
	button.name = "TimeButton"
	button.text = "Time"
	button.tooltip_text = "Pause at a goal or on news, faster nights"
	button.focus_mode = Control.FOCUS_NONE
	button.theme_type_variation = &"SpeedButton"
	button.pressed.connect(func() -> void: time_pressed.emit())
	var gap := MarginContainer.new()
	gap.add_theme_constant_override("margin_left", TIME_GAP)
	gap.add_child(button)
	_row.add_child(gap)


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


func _add_speed_button(step: float) -> void:
	var button := Button.new()
	button.text = "%sx" % (str(step) if step < 1.0 else str(int(step)))
	button.focus_mode = Control.FOCUS_NONE
	button.toggle_mode = true
	button.theme_type_variation = &"SpeedButton"
	button.pressed.connect(_on_speed_pressed.bind(step))
	_row.add_child(button)
	_speed_buttons[step] = button


func _on_speed_pressed(step: float) -> void:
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
	_forward_button.disabled = not _state.clock.paused or is_locked()
	for step in _speed_buttons:
		_speed_buttons[step].set_pressed_no_signal(step == _state.clock.speed)


## While a parchment scroll is open the game is held paused for the player: the pause and speed
## buttons are switched off so nothing can upset the pause and speed the scroll gives back.
func set_locked(locked: bool) -> void:
	_pause_button.disabled = locked
	for step in _speed_buttons:
		_speed_buttons[step].disabled = locked
	_refresh_buttons()


func is_locked() -> bool:
	return _pause_button.disabled

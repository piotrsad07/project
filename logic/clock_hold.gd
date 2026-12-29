class_name ClockHold
extends RefCounted
## Pauses the game while a parchment scroll is open and gives the player back exactly the pause
## and speed they had. It changes the clock only through the player's own commands
## (`TogglePauseCommand`, `SetGameSpeedCommand`), so the sundial and its signals stay in step.

var _holding: bool = false
var _saved_paused: bool = false
var _saved_speed: float = 1.0


## True between `hold` and `release`.
func is_holding() -> bool:
	return _holding


## Remembers the player's pause and speed, then pauses the game if it is running.
## A second call while already holding does nothing.
func hold(state: GameState) -> void:
	if _holding:
		return
	_holding = true
	_saved_paused = state.clock.paused
	_saved_speed = state.clock.speed
	state.clock.stop_forward()   # nothing may play behind a scroll
	if not state.clock.paused:
		state.execute(TogglePauseCommand.new())


## Puts the remembered speed and pause back. Does nothing when not holding.
func release(state: GameState) -> void:
	if not _holding:
		return
	_holding = false
	if state.clock.speed != _saved_speed:
		state.execute(SetGameSpeedCommand.new(_saved_speed))
	if state.clock.paused != _saved_paused:
		state.execute(TogglePauseCommand.new())

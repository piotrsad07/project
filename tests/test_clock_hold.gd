extends SceneTree
## ClockHold: a scroll pauses the game and gives back the player's own pause and speed exactly,
## only through TogglePauseCommand and SetGameSpeedCommand (the clock signals fire as usual).
## Run: ..\..\Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_clock_hold.gd

var _failures: int = 0
var _def: GameClockDef


func _initialize() -> void:
	_def = load("res://data/game_clock.tres")
	_test_running_game()
	_test_already_paused()
	_test_double_hold_and_stray_release()
	_test_speed_changed_while_held()
	_test_signals()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _check(condition: bool, message: String) -> void:
	print("%s: %s" % ["PASS" if condition else "FAIL", message])
	if not condition:
		_failures += 1


func _make_state() -> GameState:
	var state := GameState.new(MapData.new(10, 10))
	state.clock = GameClock.new(_def)
	return state


func _test_running_game() -> void:
	var state := _make_state()
	var hold := ClockHold.new()
	state.execute(SetGameSpeedCommand.new(3))
	_check(not hold.is_holding(), "a new hold is not holding")
	hold.hold(state)
	_check(hold.is_holding() and state.clock.paused, "holding a running game pauses it")
	_check(state.clock.speed == 3, "the speed is left as it was")
	hold.release(state)
	_check(not hold.is_holding() and not state.clock.paused and state.clock.speed == 3, "release: running again at 3x")


func _test_already_paused() -> void:
	var state := _make_state()
	var hold := ClockHold.new()
	state.execute(SetGameSpeedCommand.new(2))
	state.execute(TogglePauseCommand.new())
	hold.hold(state)
	_check(state.clock.paused and state.clock.speed == 2, "holding a paused game keeps it paused at 2x")
	hold.release(state)
	_check(state.clock.paused and state.clock.speed == 2, "release keeps the player's pause at 2x")


func _test_double_hold_and_stray_release() -> void:
	var state := _make_state()
	var hold := ClockHold.new()
	hold.release(state)
	_check(not state.clock.paused and state.clock.speed == 1, "release without hold does nothing")
	hold.hold(state)
	state.execute(TogglePauseCommand.new())  # Something resumes the game behind the hold's back.
	hold.hold(state)
	_check(not state.clock.paused, "a second hold does nothing (it does not pause again)")
	hold.release(state)
	_check(not state.clock.paused and not hold.is_holding(), "release still gives back 'running'")
	hold.release(state)
	_check(not state.clock.paused, "a second release does nothing")


func _test_speed_changed_while_held() -> void:
	var state := _make_state()
	var hold := ClockHold.new()
	state.execute(SetGameSpeedCommand.new(4))
	hold.hold(state)
	state.execute(SetGameSpeedCommand.new(1))
	hold.release(state)
	_check(state.clock.speed == 4 and not state.clock.paused, "the remembered speed (4x) is restored")


func _test_signals() -> void:
	var state := _make_state()
	var hold := ClockHold.new()
	var pauses: Array[bool] = []
	state.clock.paused_changed.connect(func(now_paused: bool) -> void: pauses.append(now_paused))
	hold.hold(state)
	hold.release(state)
	_check(pauses == ([true, false] as Array[bool]), "paused_changed fires on hold and on release (%s)" % [pauses])

extends SceneTree
## The game clock: time passes, days roll over, signals, pause, speed steps, the two commands, and
## that the simulation gives the same result at 5x as at 1x (a worker walks to the same spot).
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_game_clock.gd

var _failures: int = 0
var _def: GameClockDef = load("res://data/game_clock.tres")
var _unit: UnitDef = load("res://data/units/worker.tres")
var _storehouse: BuildingDef = load("res://data/buildings/storehouse.tres")
var _terrain: TerrainCatalog = load("res://data/terrain_catalog.tres")


func _initialize() -> void:
	WorkerProfiles.neutral_stats = true   # random traits would change the numbers
	_test_start_and_advance()
	_test_day_rollover_and_signals()
	_test_pause()
	_test_speed()
	_test_commands()
	_test_sim_steps()
	_test_same_walk_at_every_speed()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _test_start_and_advance() -> void:
	var clock := GameClock.new(_def)
	_check(clock.describe() == "Day 1, 06:00", "the game starts on day 1 at 06:00 (%s)" % clock.describe())
	var game_delta := clock.advance(5.0)
	_check(is_equal_approx(game_delta, 5.0), "at 1x, 5 real seconds are 5 game seconds")
	_check(clock.hour() == 6 and clock.minute() == 30, "5 s is half a game hour (%s)" % clock.describe())
	clock.advance(5.0)
	_check(clock.describe() == "Day 1, 07:00", "10 s is one game hour (%s)" % clock.describe())


func _test_day_rollover_and_signals() -> void:
	var clock := GameClock.new(_def)
	var hours: Array[int] = []
	var days: Array[int] = []
	clock.hour_changed.connect(func(hour: int) -> void: hours.append(hour))
	clock.day_changed.connect(func(day: int) -> void: days.append(day))
	clock.advance(170.0)
	_check(hours.size() == 17 and hours[0] == 7 and hours[-1] == 23, "17 hour signals up to 23:00")
	_check(days.is_empty() and clock.day() == 1, "still day 1 at 23:00")
	clock.advance(10.0)
	_check(days == [2] and clock.day() == 2 and clock.hour() == 0, "midnight starts day 2 (%s)" % clock.describe())
	_check(hours[-1] == 0, "and the last hour signal is hour 0")
	clock.advance(250.0)
	_check(clock.day() == 3 and clock.hour() == 1, "a long step can cross a whole day (%s)" % clock.describe())
	_check(days == [2, 3], "each new day gives one signal")


func _test_pause() -> void:
	var clock := GameClock.new(_def)
	var pauses: Array[bool] = []
	clock.paused_changed.connect(func(value: bool) -> void: pauses.append(value))
	clock.set_paused(true)
	clock.set_paused(true)
	_check(pauses == [true], "pausing twice sends one signal")
	var before := clock.total_hours
	_check(clock.advance(3.0) == 0.0, "while paused no game time is handed out")
	_check(clock.total_hours == before, "and the clock stands still")
	clock.set_paused(false)
	_check(pauses == [true, false], "resuming sends a signal")
	_check(clock.advance(1.0) > 0.0, "time passes again after resuming")


func _test_speed() -> void:
	var clock := GameClock.new(_def)
	var speeds: Array[float] = []
	clock.speed_changed.connect(func(step: float) -> void: speeds.append(step))
	_check(clock.set_speed(5) and clock.speed == 5, "speed 5x is allowed")
	_check(is_equal_approx(clock.advance(2.0), 10.0), "at 5x, 2 real seconds are 10 game seconds")
	_check(clock.hour() == 7, "and the clock runs five times as fast (%s)" % clock.describe())
	_check(not clock.set_speed(6) and clock.speed == 5, "6x is refused")
	_check(not clock.set_speed(0), "0x is refused (that is what pause is for)")
	clock.set_speed(5)
	_check(speeds.size() == 1 and speeds[0] == 5.0, "choosing the same step again sends no signal")
	_check(clock.neighbour_step(1) == 5 and clock.neighbour_step(-1) == 4, "neighbour steps stop at the ends")
	clock.set_speed(1)
	_check(clock.neighbour_step(-1) == 0.5 and clock.neighbour_step(1) == 2, "and work from 1x, down to half speed")


func _test_commands() -> void:
	var state := GameState.new(MapData.new(10, 10))
	state.clock = GameClock.new(_def)
	_check(state.execute(SetGameSpeedCommand.new(3)) and state.clock.speed == 3, "SetGameSpeedCommand sets 3x")
	_check(not state.execute(SetGameSpeedCommand.new(9)) and state.clock.speed == 3, "a step that is not allowed is refused")
	_check(not state.execute(SetGameSpeedCommand.new(0)) and state.clock.speed == 3, "0 is refused")
	_check(state.execute(TogglePauseCommand.new()) and state.clock.paused, "TogglePauseCommand pauses")
	_check(state.execute(TogglePauseCommand.new()) and not state.clock.paused, "and resumes")
	var custom := GameClockDef.new()
	custom.speed_steps = [1.0, 10.0] as Array[float]
	state.clock = GameClock.new(custom)
	_check(state.execute(SetGameSpeedCommand.new(10)), "the allowed steps come from the data, not the code")


func _test_sim_steps() -> void:
	var clock := GameClock.new(_def)
	var steps := clock.sim_steps(0.12)
	_check(steps.size() == 2 and is_equal_approx(steps[0], _def.max_step_seconds), "0.12 s becomes two slices of 0.05 s")
	steps = clock.sim_steps(0.04)
	_check(steps.size() == 1, "the 0.02 s left over joins the next 0.04 s (one more slice)")
	_check(clock.sim_steps(0.0).is_empty(), "no game time, no slices")


## The same game time at 1x and at 5x (real frames five times fewer) must end on the same spot.
func _test_same_walk_at_every_speed() -> void:
	var slow := _walk(1, 0.1, 30)
	var fast := _walk(5, 0.02, 30)
	_check(slow.length() > 0.0, "(setup) the worker walked")
	_check(slow.distance_to(fast) < 0.001, "5x ends at the same spot as 1x (%s and %s)" % [slow, fast])
	var frame_60_slow := _walk(1, 1.0 / 60.0, 180)
	var frame_60_fast := _walk(5, 1.0 / 60.0, 36)
	var one_slice := _unit.move_speed * _def.max_step_seconds
	_check(frame_60_slow.distance_to(frame_60_fast) <= one_slice + 0.001,
			"at 60 frames a second the two differ by at most one slice of walking (%.3f tiles)" % frame_60_slow.distance_to(frame_60_fast))


## Walks one worker for `frames` real frames at `speed`, like Main does. Returns where it ends (tile units).
func _walk(speed: int, frame_seconds: float, frames: int) -> Vector2:
	var state := GameState.new(MapData.new(40, 10))
	state.clock = GameClock.new(_def)
	state.clock.set_speed(speed)
	var service := PathfindingService.new(state, _terrain)
	var system := WorkerSystem.new(state, service)
	var store := state.add_building(_storehouse, Vector2i(35, 2))
	var worker := system.spawn_worker_at(_unit, Vector2i(1, 5))
	WorkerWalk.plan_route_to(worker, store, service)
	var start := worker.walker.position
	for i in range(frames):
		for step in state.clock.sim_steps(state.clock.advance(frame_seconds)):
			system.tick(step)
			system.move_workers(step)
	return worker.walker.position - start


func _check(condition: bool, label: String) -> void:
	print(("PASS: " if condition else "FAIL: ") + label)
	if not condition:
		_failures += 1

extends SceneTree
## Checks smooth movement along world-space waypoints (UnitMover).
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_unit_mover.gd

var _failures: int = 0
var _movers: Array[UnitMover] = []


func _initialize() -> void:
	_test_reaches_the_end_once()
	_test_travel_time_matches_speed()
	_test_faster_where_factor_is_higher()
	_test_big_step_does_not_overshoot()
	_test_leftover_time_goes_into_next_leg()
	_test_movement_is_smooth()
	_test_does_not_move_on_solid_ground()
	_test_empty_route_does_nothing()
	for mover in _movers:
		mover.free()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _make_mover(speed: float = 2.0, factor: Callable = Callable()) -> UnitMover:
	var mover := UnitMover.new()
	mover.base_speed = speed
	mover.speed_factor = factor
	_movers.append(mover)
	return mover


func _route(points: Array) -> Array[Vector3]:
	var result: Array[Vector3] = []
	result.assign(points)
	return result


## Walks in 10 ms steps until the unit stops. Returns the seconds it took.
func _time_to_finish(mover: UnitMover) -> float:
	var seconds := 0.0
	while mover.is_moving() and seconds < 100.0:
		mover.advance(0.01)
		seconds += 0.01
	return seconds


func _test_reaches_the_end_once() -> void:
	var mover := _make_mover()
	var finished: Array[int] = [0]
	mover.finished.connect(func() -> void: finished[0] += 1)
	mover.follow(_route([Vector3(4, 0, 0), Vector3(4, 0, 4)]))
	_time_to_finish(mover)
	mover.advance(1.0)
	_check(mover.position.is_equal_approx(Vector3(4, 0, 4)), "the unit ends on the last waypoint")
	_check(finished[0] == 1 and not mover.is_moving(), "finished is sent exactly once")


func _test_travel_time_matches_speed() -> void:
	var mover := _make_mover(2.0)
	mover.follow(_route([Vector3(10, 0, 0)]))
	var seconds := _time_to_finish(mover)
	_check(absf(seconds - 5.0) < 0.05, "10 m at 2 m/s takes about 5 s (%.2f)" % seconds)


## Factor 2 for x below 5, factor 1 after: 5 m at 4 m/s + 5 m at 2 m/s = 3.75 s.
func _test_faster_where_factor_is_higher() -> void:
	var mover := _make_mover(2.0, func(at: Vector3) -> float: return 2.0 if at.x < 5.0 else 1.0)
	mover.follow(_route([Vector3(10, 0, 0)]))
	var seconds := _time_to_finish(mover)
	_check(absf(seconds - 3.75) < 0.05, "faster on the first half, slower on the second (%.2f s)" % seconds)
	var slow := _make_mover(2.0, func(_at: Vector3) -> float: return 1.0)
	var fast := _make_mover(2.0, func(_at: Vector3) -> float: return 2.0)
	slow.follow(_route([Vector3(10, 0, 0)]))
	fast.follow(_route([Vector3(10, 0, 0)]))
	var ratio := _time_to_finish(slow) / _time_to_finish(fast)
	_check(absf(ratio - 2.0) < 0.05, "twice the factor takes half the time (ratio %.2f)" % ratio)


func _test_big_step_does_not_overshoot() -> void:
	var mover := _make_mover(2.0)
	mover.follow(_route([Vector3(3, 0, 0), Vector3(3, 0, 3)]))
	mover.advance(1000.0)
	_check(mover.position.is_equal_approx(Vector3(3, 0, 3)), "one huge time step stops exactly on the end")


func _test_leftover_time_goes_into_next_leg() -> void:
	var mover := _make_mover(1.0)
	mover.follow(_route([Vector3(1, 0, 0), Vector3(1, 0, 1)]))
	mover.advance(1.5)
	_check(mover.position.is_equal_approx(Vector3(1, 0, 0.5)), "the extra 0.5 s after the first waypoint is spent on the next leg")


## Frame by frame, each step is no longer than speed x time, and the unit is
## between waypoints (not snapping from tile centre to tile centre).
func _test_movement_is_smooth() -> void:
	var mover := _make_mover(2.0)
	mover.follow(_route([Vector3(3, 0, 0), Vector3(3, 0, 3)]))
	var longest := 0.0
	var off_waypoint_frames := 0
	var frame_time := 1.0 / 60.0
	while mover.is_moving():
		var before := mover.position
		mover.advance(frame_time)
		longest = maxf(longest, before.distance_to(mover.position))
		if not mover.position.is_equal_approx(Vector3(3, 0, 0)) and not mover.position.is_equal_approx(Vector3(3, 0, 3)):
			off_waypoint_frames += 1
	_check(longest <= 2.0 * frame_time + 0.0001, "no frame moves further than speed x frame time (%.4f)" % longest)
	_check(off_waypoint_frames > 10, "the unit is seen between waypoints in many frames (%d)" % off_waypoint_frames)


func _test_does_not_move_on_solid_ground() -> void:
	var mover := _make_mover(2.0, func(_at: Vector3) -> float: return 0.0)
	mover.follow(_route([Vector3(5, 0, 0)]))
	mover.advance(10.0)
	_check(mover.position == Vector3.ZERO and mover.is_moving(), "speed factor 0 means it stands still")


func _test_empty_route_does_nothing() -> void:
	var mover := _make_mover()
	mover.follow(_route([]))
	mover.advance(1.0)
	_check(not mover.is_moving() and mover.position == Vector3.ZERO, "an empty route does nothing")


func _check(condition: bool, label: String) -> void:
	print(("PASS: " if condition else "FAIL: ") + label)
	if not condition:
		_failures += 1

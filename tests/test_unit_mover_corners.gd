extends SceneTree
## Checks corner rounding in UnitMover (geometry only, no grid).
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_unit_mover_corners.gd

var _failures: int = 0
var _movers: Array[UnitMover] = []


func _initialize() -> void:
	_test_corner_is_rounded()
	_test_corner_is_exact_when_the_check_says_no()
	_test_last_waypoint_is_exact()
	_test_radius_is_capped_by_short_legs()
	_test_turning_is_gradual()
	_test_rounding_saves_time_and_keeps_speed()
	_test_almost_straight_is_left_alone()
	_test_upcoming_waypoints_while_rounding()
	_test_no_rounding_without_a_check_or_radius()
	for mover in _movers:
		mover.free()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _make_mover(radius: float, check_result: bool = true) -> UnitMover:
	var mover := UnitMover.new()
	mover.base_speed = 2.0
	mover.corner_radius = radius
	mover.corner_check = func(_from: Vector3, _to: Vector3) -> bool: return check_result
	_movers.append(mover)
	return mover


func _route(points: Array) -> Array[Vector3]:
	var result: Array[Vector3] = []
	result.assign(points)
	return result


## An L: 5 m east, then 5 m south (z grows to the south).
func _l_route() -> Array[Vector3]:
	return _route([Vector3(5, 0, 0), Vector3(5, 0, 5)])


## Walks the route in small steps. Returns how close it came to `corner`, the seconds taken,
## the longest single step, and the largest change of heading in one step.
func _walk(mover: UnitMover, corner: Vector3, dt: float = 0.005) -> Dictionary:
	var closest := INF
	var seconds := 0.0
	var longest_step := 0.0
	var biggest_turn := 0.0
	var inside_box := true
	var last_heading := Vector3.ZERO
	while mover.is_moving() and seconds < 100.0:
		var before := mover.position
		mover.advance(dt)
		seconds += dt
		closest = minf(closest, mover.position.distance_to(corner))
		longest_step = maxf(longest_step, before.distance_to(mover.position))
		if last_heading != Vector3.ZERO and mover.heading != Vector3.ZERO:
			biggest_turn = maxf(biggest_turn, last_heading.angle_to(mover.heading))
		last_heading = mover.heading
		if mover.position.x > 5.0001 or mover.position.z < -0.0001:
			inside_box = false
	return {"closest": closest, "seconds": seconds, "longest_step": longest_step,
		"biggest_turn": biggest_turn, "inside_box": inside_box}


func _test_corner_is_rounded() -> void:
	var mover := _make_mover(1.0)
	mover.follow(_l_route())
	var walked := _walk(mover, Vector3(5, 0, 0))
	# The middle of the curve is 0.25 * radius * sqrt(2) = 0.35 m from the corner.
	_check(absf((walked["closest"] as float) - 0.354) < 0.03, "the unit cuts the corner (came within %.2f m, expected 0.35)" % walked["closest"])
	_check(walked["inside_box"] as bool, "the curve stays on the inside of the corner")
	_check(mover.position.is_equal_approx(Vector3(5, 0, 5)) and not mover.is_moving(), "and it still ends exactly on the last waypoint")


func _test_corner_is_exact_when_the_check_says_no() -> void:
	var mover := _make_mover(1.0, false)
	mover.follow(_l_route())
	var walked := _walk(mover, Vector3(5, 0, 0))
	_check((walked["closest"] as float) < 0.02, "when the check says no, the unit goes through the corner exactly (%.3f m)" % walked["closest"])
	_check(mover.position.is_equal_approx(Vector3(5, 0, 5)), "and still ends on the last waypoint")


func _test_last_waypoint_is_exact() -> void:
	var mover := _make_mover(1.0)
	mover.follow(_route([Vector3(4, 0, 0), Vector3(4, 0, 3), Vector3(1, 0, 3)]))
	_walk(mover, Vector3(99, 0, 99))
	_check(mover.position.is_equal_approx(Vector3(1, 0, 3)), "a route with two corners ends exactly on its last waypoint")


## Legs of 1 m: a radius of 5 m is cut down to half a leg, so the curve stays in the 1 m box.
func _test_radius_is_capped_by_short_legs() -> void:
	var mover := _make_mover(5.0)
	mover.follow(_route([Vector3(1, 0, 0), Vector3(1, 0, 1)]))
	var inside := true
	while mover.is_moving():
		mover.advance(0.005)
		if mover.position.x < -0.001 or mover.position.x > 1.001 or mover.position.z < -0.001 or mover.position.z > 1.001:
			inside = false
	_check(inside, "a huge radius is cut down to half a leg: the unit never leaves the 1 m box")
	_check(mover.position.is_equal_approx(Vector3(1, 0, 1)), "and it ends on the last waypoint")


## At 60 frames a second, the direction changes in small steps with a curve, and in one jump without.
func _test_turning_is_gradual() -> void:
	var rounded := _make_mover(1.0)
	rounded.follow(_l_route())
	var with_curve := _walk(rounded, Vector3(5, 0, 0), 1.0 / 60.0)
	var sharp := _make_mover(1.0, false)
	sharp.follow(_l_route())
	var without_curve := _walk(sharp, Vector3(5, 0, 0), 1.0 / 60.0)
	_check((with_curve["biggest_turn"] as float) < 0.15, "rounded: the heading never changes by more than 0.15 rad in a frame (%.3f)" % with_curve["biggest_turn"])
	_check((without_curve["biggest_turn"] as float) > 1.0, "not rounded: the heading jumps about 90 degrees in one frame (%.2f)" % without_curve["biggest_turn"])
	_check((with_curve["longest_step"] as float) <= 2.0 / 60.0 * 1.005, "no frame moves further than speed x frame time (%.5f)" % with_curve["longest_step"])


func _test_rounding_saves_time_and_keeps_speed() -> void:
	var rounded := _make_mover(1.0)
	rounded.follow(_l_route())
	var sharp := _make_mover(1.0, false)
	sharp.follow(_l_route())
	var rounded_time := (_walk(rounded, Vector3(5, 0, 0)) as Dictionary)["seconds"] as float
	var sharp_time := (_walk(sharp, Vector3(5, 0, 0)) as Dictionary)["seconds"] as float
	_check(rounded_time < sharp_time, "cutting the corner makes the trip a little shorter (%.2f s < %.2f s)" % [rounded_time, sharp_time])
	_check(sharp_time > 4.99 and sharp_time < 5.02, "the sharp route is 10 m at 2 m/s = 5 s (%.2f)" % sharp_time)
	var fast := _make_mover(1.0)
	fast.speed_factor = func(_at: Vector3) -> float: return 2.0
	fast.follow(_l_route())
	var fast_time := (_walk(fast, Vector3(5, 0, 0)) as Dictionary)["seconds"] as float
	_check(absf(fast_time * 2.0 - rounded_time) < 0.05, "the speed factor still applies on curves (twice the factor, half the time)")


func _test_almost_straight_is_left_alone() -> void:
	var mover := _make_mover(1.0)
	mover.follow(_route([Vector3(5, 0, 0), Vector3(10, 0, 0.1)]))
	var walked := _walk(mover, Vector3(5, 0, 0))
	_check((walked["closest"] as float) < 0.02, "a bend of about 1 degree is not rounded")


func _test_upcoming_waypoints_while_rounding() -> void:
	var mover := _make_mover(1.0)
	mover.follow(_l_route())
	mover.advance(1.0)   # 2 m: still on the first straight part
	_check(mover.upcoming_waypoints().size() == 2, "before the corner both waypoints are still ahead")
	mover.advance(2.0)   # 6 m in: through the curve (it runs from 4 m to about 5.6 m)
	_check(mover.upcoming_waypoints() == _route([Vector3(5, 0, 5)]), "after the curve only the last waypoint is ahead")


func _test_no_rounding_without_a_check_or_radius() -> void:
	var no_check := UnitMover.new()
	no_check.base_speed = 2.0
	no_check.corner_radius = 1.0
	_movers.append(no_check)
	no_check.follow(_l_route())
	_check((_walk(no_check, Vector3(5, 0, 0))["closest"] as float) < 0.02, "a radius without a check rounds nothing")
	var no_radius := _make_mover(0.0)
	no_radius.follow(_l_route())
	_check((_walk(no_radius, Vector3(5, 0, 0))["closest"] as float) < 0.02, "a radius of 0 rounds nothing")


func _check(condition: bool, label: String) -> void:
	print(("PASS: " if condition else "FAIL: ") + label)
	if not condition:
		_failures += 1

extends SceneTree
## Checks how units turn: the model must rotate gradually toward its heading, never snap.
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_facing.gd

const FRAME := 1.0 / 60.0

var _failures: int = 0
var _nodes: Array[Node] = []


func _initialize() -> void:
	_test_yaw_matches_direction()
	_test_turn_does_not_snap()
	_test_turn_converges_without_overshoot()
	_test_turn_takes_the_short_way()
	_test_turn_speed_is_frame_rate_independent()
	_test_mover_turns_its_model_gradually()
	_test_model_has_a_visible_front()
	for node in _nodes:
		node.free()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _test_yaw_matches_direction() -> void:
	for direction in [Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(-1, 0, 0), Vector3(1, 0, -1).normalized()]:
		var looking := Basis(Vector3.UP, Facing.yaw_for(direction)) * Vector3.FORWARD
		_check(looking.is_equal_approx(direction), "a model with yaw_for(%s) looks that way" % direction)


func _test_turn_does_not_snap() -> void:
	var target := PI / 2.0
	var after_one_frame := Facing.turn_toward(0.0, target, 8.0, FRAME)
	_check(after_one_frame > 0.0 and after_one_frame < target * 0.25, "one frame turns only part of a quarter turn (%.3f of %.3f rad)" % [after_one_frame, target])
	var yaw := 0.0
	for i in 6:
		yaw = Facing.turn_toward(yaw, target, 8.0, FRAME)
	_check(yaw < target * 0.6, "a tenth of a second later it is still barely halfway (%.2f of %.2f rad)" % [yaw, target])
	for i in 14:
		yaw = Facing.turn_toward(yaw, target, 8.0, FRAME)
	_check(yaw > target * 0.85 and yaw < target, "after a third of a second it is nearly there, but not exactly (%.2f)" % yaw)


func _test_turn_converges_without_overshoot() -> void:
	var yaw := 0.0
	var target := 2.0
	var highest := 0.0
	var previous := yaw
	var always_forward := true
	for i in 240:
		yaw = Facing.turn_toward(yaw, target, 8.0, FRAME)
		highest = maxf(highest, yaw)
		if yaw < previous:
			always_forward = false
		previous = yaw
	_check(absf(yaw - target) < 0.001, "after 4 seconds it has arrived (%.4f)" % yaw)
	_check(highest <= target + 0.00001 and always_forward, "it never overshoots or turns back")
	_check(Facing.turn_toward(0.5, 0.5, 8.0, FRAME) == 0.5, "already facing the right way: no movement")
	_check(Facing.turn_toward(0.0, 1.0, 0.0, FRAME) == 0.0, "turn speed 0 does not turn at all")


func _test_turn_takes_the_short_way() -> void:
	var yaw := Facing.turn_toward(3.0, -3.0, 8.0, FRAME)
	_check(yaw > 3.0, "from 3.0 to -3.0 rad it goes through 180 degrees (short way), not back through 0 (%.3f)" % yaw)
	var other := Facing.turn_toward(-3.0, 3.0, 8.0, FRAME)
	_check(other < -3.0, "and the same the other way round (%.3f)" % other)


## Half a second at 30 frames a second and at 120 frames a second ends at the same angle.
func _test_turn_speed_is_frame_rate_independent() -> void:
	var slow := 0.0
	for i in 15:
		slow = Facing.turn_toward(slow, 1.5, 8.0, 1.0 / 30.0)
	var fast := 0.0
	for i in 60:
		fast = Facing.turn_toward(fast, 1.5, 8.0, 1.0 / 120.0)
	_check(absf(slow - fast) < 0.001, "30 fps and 120 fps agree (%.4f vs %.4f)" % [slow, fast])


## A unit that walks east, then south: its heading flips 90 degrees at once, its model must not.
func _test_mover_turns_its_model_gradually() -> void:
	var mover := UnitMover.new()
	var model := Node3D.new()
	mover.model = model
	mover.add_child(model)
	mover.base_speed = 2.0
	mover.turn_speed = 8.0
	_nodes.append(mover)
	mover.follow([Vector3(2, 0, 0), Vector3(2, 0, 4)] as Array[Vector3])
	var east_yaw := Facing.yaw_for(Vector3.RIGHT)
	var south_yaw := Facing.yaw_for(Vector3.BACK)
	for i in 50:   # 1.67 m east: still on the first leg
		mover.advance(FRAME)
	_check(absf(angle_difference(model.rotation.y, east_yaw)) < 0.05, "while walking east the model faces east")
	var frames := 0
	var yaw_before := model.rotation.y
	while mover.heading.dot(Vector3.BACK) < 0.5 and frames < 100:   # until the unit heads south
		yaw_before = model.rotation.y
		mover.advance(FRAME)
		frames += 1
	var change := absf(angle_difference(model.rotation.y, yaw_before))
	_check(mover.heading.dot(Vector3.BACK) > 0.5, "the unit's heading flipped to south")
	_check(change > 0.0 and change < 0.4, "in that frame the model turned only a little (%.3f rad of 1.571)" % change)
	_check(absf(angle_difference(model.rotation.y, south_yaw)) > 0.5, "and is still far from south")
	for i in 120:
		mover.advance(FRAME)
	_check(mover.is_moving() == false or absf(angle_difference(model.rotation.y, south_yaw)) < 0.05, "a second later it faces south")
	_check(mover.rotation == Vector3.ZERO, "the mover node itself never rotates, only its model")


func _test_model_has_a_visible_front() -> void:
	var model := UnitModel.create(Color.RED, 1.5)
	_nodes.append(model)
	var nose: MeshInstance3D = model.get_node("Nose")
	_check(model.get_node_or_null("Body") != null, "the model has a body")
	_check(nose.position.z < 0.0, "and a nose on its front (-Z), so the facing can be seen")


func _check(condition: bool, label: String) -> void:
	print(("PASS: " if condition else "FAIL: ") + label)
	if not condition:
		_failures += 1

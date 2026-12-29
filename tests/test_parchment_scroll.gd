extends SceneTree
## ParchmentScroll: hidden at start, unroll animation, seal / roll-up / Esc close it, no
## ScrollContainer, the wheel moves the whole sheet (rods move), offset clamps and resets.
## Run: ..\..\Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_parchment_scroll.gd

var _failures: int = 0
var _opened: int = 0
var _closed: int = 0


func _initialize() -> void:
	_run()


func _check(condition: bool, message: String) -> void:
	print("%s: %s" % ["PASS" if condition else "FAIL", message])
	if not condition:
		_failures += 1


func _action(action: StringName) -> InputEventAction:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	return event


func _count_opened() -> void:
	_opened += 1


func _count_closed() -> void:
	_closed += 1


func _has_scroll_container(node: Node) -> bool:
	if node is ScrollContainer:
		return true
	for child in node.get_children():
		if _has_scroll_container(child):
			return true
	return false


func _run() -> void:
	var scroll: ParchmentScroll = (load("res://ui/ParchmentScroll.tscn") as PackedScene).instantiate()
	scroll.title = "Jobs"
	scroll.subtitle = "Who works where"
	root.add_child(scroll)
	scroll.opened.connect(_count_opened)
	scroll.closed.connect(_count_closed)
	await process_frame
	await process_frame
	var sheet: Control = scroll.get_node("Sheet")
	var top_rod: Control = scroll.get_node("Sheet/TopRod")

	_check(not scroll.is_open() and not scroll.visible, "starts hidden")
	_check(not _has_scroll_container(scroll), "no ScrollContainer under the scroll")
	_check((scroll.get_node("%TitleLabel") as Label).text == "Jobs", "title shown")
	_check((scroll.get_node("%SubtitleLabel") as Label).text == "Who works where", "subtitle shown")

	scroll.open()
	scroll.open()
	_check(scroll.is_open() and scroll.visible, "open() shows it")
	_check(_opened == 1, "opened emitted once")
	_check((scroll.get_node("%Unroll") as UnrollBox).share < 0.5, "sheet starts rolled up")
	for i in 40:
		await process_frame
	await create_timer(0.4).timeout
	await process_frame
	_check(is_equal_approx((scroll.get_node("%Unroll") as UnrollBox).share, 1.0), "sheet fully unrolled after the animation")
	_check(scroll.content() != null, "content() exists")

	scroll.seal_button().pressed.emit()
	_check(not scroll.is_open() and _closed == 1, "seal closes and emits closed")
	scroll.open()
	scroll.roll_up_button().pressed.emit()
	_check(not scroll.is_open() and _closed == 2, "roll-up button closes")
	scroll.open()
	scroll._unhandled_input(_action(&"scroll_close"))
	_check(not scroll.is_open() and _closed == 3, "Esc action closes")
	scroll.close()
	_check(_closed == 3, "close() when closed is a no-op")

	scroll.open()
	scroll.finish_animation()
	await process_frame
	_check(scroll.max_scroll() == 0.0, "little content: max_scroll is 0")
	scroll.scroll_by(100.0)
	_check(scroll.scroll_offset() == 0.0, "no scrolling without extra content")

	for i in 40:
		var label := Label.new()
		label.text = "Row %d" % i
		label.custom_minimum_size = Vector2(0, 30)
		scroll.content().add_child(label)
	await process_frame
	await process_frame
	_check(sheet.size.y > scroll.size.y, "long content makes the sheet taller than the clip")
	_check(scroll.max_scroll() > 0.0, "max_scroll is positive")
	var before_y := top_rod.global_position.y
	scroll._gui_input(_action(&"scroll_sheet_down"))
	_check(scroll.scroll_offset() == ParchmentScroll.WHEEL_STEP, "wheel down raises the offset by WHEEL_STEP")
	_check(is_equal_approx(top_rod.global_position.y, before_y - ParchmentScroll.WHEEL_STEP), "top rod moves up")
	scroll.scroll_by(100000.0)
	_check(is_equal_approx(scroll.scroll_offset(), scroll.max_scroll()), "offset clamps at max_scroll")
	scroll._gui_input(_action(&"scroll_sheet_up"))
	_check(is_equal_approx(scroll.scroll_offset(), scroll.max_scroll() - ParchmentScroll.WHEEL_STEP), "wheel up lowers the offset")
	scroll.scroll_by(-100000.0)
	_check(scroll.scroll_offset() == 0.0, "offset clamps at 0")

	scroll.scroll_by(150.0)
	scroll.close()
	scroll.open()
	_check(scroll.scroll_offset() == 150.0, "it reopens where it was left")
	scroll.remember_scroll = false
	scroll.close()
	scroll.open()
	_check(scroll.scroll_offset() == 0.0, "a one-off scroll opens at the top")

	scroll.queue_free()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)

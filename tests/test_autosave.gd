extends SceneTree
## Autosave in the real Main scene: it saves at the morning hour, keeps only the last few, the
## newest is number 1, and a Main that is not the running scene never autosaves.
## Test files are called "test_auto_*".
## Run: ..\..\Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_autosave.gd

const PREFIX := "test_auto"

var _failures: int = 0


func _initialize() -> void:
	_cleanup()
	await _test_morning_save_and_rotation()
	await _test_not_the_running_scene()
	_cleanup()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _check(condition: bool, message: String) -> void:
	print("%s: %s" % ["PASS" if condition else "FAIL", message])
	if not condition:
		_failures += 1


func _make_main(as_running_scene: bool) -> Node:
	var main: Node = (load("res://scenes/Main.tscn") as PackedScene).instantiate()
	var def := (load("res://data/autosave.tres") as AutosaveDef).duplicate() as AutosaveDef
	def.slot_prefix = PREFIX
	main.autosave_def = def
	if as_running_scene:
		root.add_child(main)
		current_scene = main
		# A scene started by the game is already current in _ready; a test sets it afterwards.
		main.autosave_enabled = true
	else:
		root.add_child(main)
	await process_frame
	return main


## Moves the clock to just before `hour` on the next day and runs frames until it has passed
## (headless frames can be very short, so one is not always enough).
func _pass_hour(main: Node, hour: int) -> void:
	var clock: GameClock = main.game_state.clock
	var target := float(clock.day() * clock.def.hours_per_day + hour)
	clock.total_hours = target - 0.001
	while clock.total_hours < target:
		await process_frame
	await process_frame


func _saved_when(number: int) -> String:
	for entry in SaveSlots.list():
		if entry["slot"] == "%s_%d" % [PREFIX, number]:
			return entry["when"]
	return ""


func _test_morning_save_and_rotation() -> void:
	var main := await _make_main(true)
	await _pass_hour(main, main.autosave_def.hour - 2)
	_check(_saved_when(1).is_empty(), "no autosave before the morning")
	for day in 4:
		await _pass_hour(main, main.autosave_def.hour)
	var clock: GameClock = main.game_state.clock
	var today := clock.day()
	_check(_saved_when(1).begins_with("Day %d, 06:" % today), "number 1 is this morning's save (%s)" % _saved_when(1))
	_check(_saved_when(2).begins_with("Day %d, 06:" % (today - 1)), "number 2 is the day before (%s)" % _saved_when(2))
	_check(_saved_when(3).begins_with("Day %d, 06:" % (today - 2)), "number 3 is two days before (%s)" % _saved_when(3))
	_check(not SaveSlots.exists(PREFIX + "_4"), "only three are kept")
	_check(SaveLoadService.load_slot(main.saves.make_save_context(), PREFIX + "_1") != null, "an autosave loads")
	main.queue_free()
	current_scene = null
	await process_frame


func _test_not_the_running_scene() -> void:
	_cleanup()
	var main := await _make_main(false)
	await _pass_hour(main, main.autosave_def.hour)
	_check(not SaveSlots.exists(PREFIX + "_1"), "a Main added by a test writes no autosave")
	main.queue_free()
	await process_frame


func _cleanup() -> void:
	for entry in SaveSlots.list():
		if String(entry["slot"]).begins_with(PREFIX):
			SaveSlots.delete(entry["slot"])

extends SceneTree
## The sundial's coming days, the Time scroll, the pause goal, the pause boxes, faster nights and
## that a hurried night ends like a normal one. No window needed. Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_time_controls.gd

const SETTINGS_PATH := "user://test_time_controls.cfg"

var _failures: int = 0


func _initialize() -> void:
	WorkerProfiles.neutral_stats = true
	DirAccess.remove_absolute(SETTINGS_PATH)
	_test_calendar()
	await _test_scroll_and_goals()
	await _test_pause_boxes()
	await _test_fast_night()
	DirAccess.remove_absolute(SETTINGS_PATH)
	print("test_time_controls: %s" % ("PASS" if _failures == 0 else "FAIL (%d)" % _failures))
	quit(1 if _failures > 0 else 0)


func _test_calendar() -> void:
	var def: GameClockDef = load("res://data/game_clock.tres")
	var clock := GameClock.new(def)
	var spring := clock.season()
	_check(CalendarLines.season_line(clock) == "%d days left of spring" % (spring.length_days - 1),
			"day 1 counts the days after today (%s)" % CalendarLines.season_line(clock))
	clock.total_hours += (spring.length_days - 1) * 24.0
	_check(CalendarLines.season_line(clock) == "Last day of spring", "the last day says so")
	var seasons := clock.seasons
	_check(seasons.days_until(&"summer", 6.0) == spring.length_days, "days until summer")
	_check(seasons.days_until(&"spring", 6.0) == def.season_catalog.days_per_year(), "today's season is a year away")
	_check(seasons.days_until(&"nothing", 6.0) == -1, "an unknown season is -1")


func _new_main() -> Node:
	var main: Node = (load("res://scenes/Main.tscn") as PackedScene).instantiate()
	main.autosave_enabled = false
	main.pause_settings = PauseSettings.new(SETTINGS_PATH)
	root.add_child(main)
	await process_frame
	main.set_process(false)
	return main


func _run(main: Node, seconds: float) -> void:
	for i in int(seconds * 10.0):
		main.step_frame(100000)


func _test_scroll_and_goals() -> void:
	var main := await _new_main()
	var state: GameState = main.game_state
	var panel: ClockPanel = main.get_node("UI/ClockPanel")
	_check(panel.note_text().contains("left of spring"), "the sundial shows the days left (%s)" % panel.note_text())
	_check(panel.note_text().contains("east in"), "and when the feast comes")

	var scroll: TimeScroll = main.time_scroll
	panel.time_pressed.emit()
	_check(scroll.is_open() and state.clock.paused, "the Time button opens the scroll and pauses")
	scroll.choose_kind(PauseGoal.SETTLERS)
	scroll.step_amount(-100)
	_check(scroll.goal_problem() != "", "a goal that is already reached can't be set")
	scroll.step_amount(100)
	scroll.set_goal()
	_check(state.pause_goal.kind == PauseGoal.SETTLERS, "the goal is set")
	var saved := state.pause_goal.to_dictionary()
	var read_back := PauseGoal.new()
	read_back.read(saved, func(_id: StringName) -> ResourceDef: return null)
	_check(read_back.kind == PauseGoal.SETTLERS and read_back.amount == state.pause_goal.amount, "and survives a save")
	read_back.read({}, func(_id: StringName) -> ResourceDef: return null)
	_check(read_back.kind == PauseGoal.NONE, "an older save has no goal")
	scroll.close()
	_check(not state.clock.paused, "closing gives the game back")

	var goal_amount: int = main.worker_system.workers.size()
	state.execute(SetPauseGoalCommand.new(PauseGoal.SETTLERS, null, &"", goal_amount))
	_run(main, 0.2)
	_check(state.clock.paused and state.pause_goal.kind == PauseGoal.NONE, "reaching the goal pauses once and clears it")
	_check(state.messages.entries[-1].kind == &"goal", "and writes it in the messages")
	main.queue_free()
	await process_frame


func _test_pause_boxes() -> void:
	var main := await _new_main()
	var state: GameState = main.game_state
	_run(main, 0.2)
	main.pause_settings.set_event(&"research", true)
	var reloaded := PauseSettings.new(SETTINGS_PATH)
	reloaded.load_or_default()
	var ticked: Array[StringName] = [&"research"]
	_check(reloaded.events == ticked, "the ticks are remembered")
	state.clock.day_changed.connect(func(_day: int) -> void: state.messages.add(&"research", "Research done: test"))
	_run(main, 10.0 * 19.0)
	_check(state.clock.paused and state.clock.day() == 2 and state.clock.hour() == 0, "ticked news pauses at once (%s)" % state.clock.describe())
	state.execute(TogglePauseCommand.new())
	state.messages.add(&"research", "Between frames")
	_run(main, 0.2)
	_check(not state.clock.paused, "news from the player's own action doesn't pause")
	main.pause_settings.set_event(&"research", false)
	for kind: StringName in state.clock.def.pause_events:
		_check(state.messages.def.kinds.has(kind), "%s is a kind of news" % kind)
	main.queue_free()
	await process_frame


## Two villages with the same dice: one hurries its nights, one doesn't.
func _test_fast_night() -> void:
	var normal := await _night(1)
	var fast := await _night(3)
	_check(fast.frames < normal.frames, "faster nights need fewer frames (%d < %d)" % [fast.frames, normal.frames])
	_check(fast.result == normal.result, "and end the same\n%s\n%s" % [normal.result, fast.result])


## Runs to 07:00 of day 2 and describes the village.
func _night(multiplier: int) -> Dictionary:
	preload("res://scripts/main.gd").pending_dice_seed = 7
	var main := await _new_main()
	var state: GameState = main.game_state
	var system: WorkerSystem = main.worker_system
	var frames := 0
	var hurried := 0
	var target := 31.0 * state.clock.def.seconds_per_game_hour
	var played := 6.0 * state.clock.def.seconds_per_game_hour
	# Frames of exactly one slice, so both villages are looked at after the same slices.
	while played < target - 0.001:
		var factor := NightSpeed.factor(state, system, multiplier > 1)
		if factor > 1:
			hurried += 1
		main.step_frame(50000 * factor)
		played += 0.05 * factor
		frames += 1
	if multiplier > 1:
		_check(hurried > 0, "everyone got to bed and the night hurried (%d frames)" % hurried)
	var people: PackedStringArray = []
	for worker in system.workers:
		people.append("%s %s %s %.3f" % [worker.display_name, worker.tile, worker.state, worker.hunger])
	var result := "%.3f | %s | %s" % [state.clock.total_hours, "; ".join(people), state.messages.entries.size()]
	main.queue_free()
	await process_frame
	return {"frames": frames, "result": result}


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
	print("%s %s" % ["ok  " if ok else "FAIL", what])

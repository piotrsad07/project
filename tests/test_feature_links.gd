extends SceneTree
## The links between features: feasts, friendships, letters, cold homes and the tavern reach the
## chronicle and the friendship scores.
## Run: bash .claude/scripts/godot_locked.sh --headless -s res://tests/test_feature_links.gd

var _failures := 0


func _initialize() -> void:
	var main: Node = load("res://scenes/Main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	var state: GameState = main.game_state
	var workers: Array[Worker] = main.worker_system.workers
	var first := workers[0]
	var second := workers[1]

	state.feast_held.emit(workers.duplicate())
	_check(_count(state, &"feast") == 1, "a feast is written down")
	_check(main.social.bond_of(first, second) != null, "feast guests grow closer")

	main.social.add_affinity(first, second, 100.0)
	_check(_count(state, &"bond") >= 1, "a new friendship is written down")

	var choice := LetterChoiceDef.new()
	choice.story = "The village answered a letter."
	var nobody: Array[Worker] = []
	state.letter_answered.emit(LetterDef.new(), choice, nobody)
	_check(_count(state, &"letter") == 1, "an answered letter is written down")

	main.warmth_system.homes_went_cold.emit(1)
	main.warmth_system.homes_went_cold.emit(1)
	_check(_count(state, &"cold") == 1, "cold homes are written down once, not every time")

	main.worker_system.routine.tavern_visited.emit(first, null)
	main.worker_system.routine.tavern_visited.emit(second, null)
	_check(_count(state, &"tavern") == 1, "only the first tavern evening is written down")

	# Day and night: with a routine nobody is frozen at night; "Long days" keeps them working.
	var routine: DailyRoutine = main.worker_system.routine
	while routine.phase() != DailyRoutine.Phase.NIGHT:
		state.clock.total_hours += 1.0
	main.worker_system.tick(0.1)
	_check(routine.is_off_duty() and first.environment_multiplier > 0.0, "nights belong to the daily routine")
	state.life.charter.append(&"long_days")
	main.worker_system.tick(0.1)
	_check(not routine.is_off_duty() and first.environment_multiplier < 1.0, "long days: work on at night, slower")

	print("PASS" if _failures == 0 else "FAIL (%d)" % _failures)
	quit(_failures)


func _count(state: GameState, kind: StringName) -> int:
	return state.chronicle.entries.filter(func(e: ChronicleEntry) -> bool: return e.kind == kind).size()


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		printerr("FAIL: ", what)

extends SceneTree
## Checks SwapJobsCommand: two settlers trade workplaces, a job passes to a free settler, and the
## cases that are refused (same place, nobody employed, a child).
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_swap_jobs.gd

var _failures: int = 0


func _initialize() -> void:
	WorkerProfiles.neutral_stats = true
	var main: Node = (load("res://scenes/Main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await process_frame
	main.set_process(false)
	var state: GameState = main.game_state
	var system: WorkerSystem = main.worker_system
	var centre := Vector2i(int(state.map.width / 2.0), int(state.map.height / 2.0))
	var cutter_def: BuildingDef = load("res://data/buildings/woodcutter.tres")
	var cutter := state.add_building(cutter_def, state.find_building_spot(cutter_def, centre + Vector2i(6, 0)))
	var other_cutter := state.add_building(cutter_def, state.find_building_spot(cutter_def, centre + Vector2i(-6, 0)))
	var a := system.workers[0]
	var b := system.workers[1]
	var c := system.workers[2]

	_check(not state.execute(SwapJobsCommand.new(a, b)), "two free settlers can't swap")
	state.execute(AssignWorkerCommand.new(a, cutter))
	state.execute(AssignWorkerCommand.new(b, other_cutter))
	_check(state.execute(SwapJobsCommand.new(a, b)), "two employed settlers can swap")
	_check(state.workplace_of(a) == other_cutter and state.workplace_of(b) == cutter, "they traded places")
	_check(a.workplace == other_cutter and b.workplace == cutter, "the settlers know their new workplaces")

	# Both places of a workplace full: a swap still works.
	state.execute(AssignWorkerCommand.new(c, cutter))
	_check(state.execute(SwapJobsCommand.new(a, b)), "swapping into a full workplace works")
	_check(state.assigned_workers(cutter).size() == 2 and state.assigned_workers(other_cutter).size() == 1, "the worker counts stay")
	_check(not state.execute(SwapJobsCommand.new(a, c)), "the same workplace is refused")

	var jobless := system.workers[3]
	_check(state.execute(SwapJobsCommand.new(jobless, b)), "a free settler can take over a job")
	_check(state.workplace_of(jobless) == other_cutter and state.workplace_of(b) == null and b.workplace == null, "and the other is free")

	b.age = 5
	_check(not state.execute(SwapJobsCommand.new(b, jobless)), "a child can't take a job")
	_check(not state.execute(SwapJobsCommand.new(a, a)), "one settler can't swap with themselves")

	main.queue_free()
	await process_frame
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _check(condition: bool, message: String) -> void:
	print("%s: %s" % ["PASS" if condition else "FAIL", message])
	if not condition:
		_failures += 1

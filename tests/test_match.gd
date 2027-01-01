extends SceneTree
## A match with a friendly neighbour: asking, waiting, the wedding, and saving in between.
## Run from the project folder:
##   bash .claude/scripts/godot_locked.sh --headless -s res://tests/test_match.gd

var _failures: int = 0


func _initialize() -> void:
	WorkerProfiles.neutral_stats = true
	_run.call_deferred()


func _run() -> void:
	var main := (load("res://scenes/Main.tscn") as PackedScene).instantiate() as Main
	root.add_child(main)
	await process_frame
	var state := main.game_state
	var matches := main.stories.matches
	var house: BuildingDef = load("res://data/buildings/house.tres")
	# Room to spare: the homeless move in and couples pair off as houses appear.
	for i in 4:
		state.add_building(house, state.find_building_spot(house, main.worker_system.workers[0].tile), 0)
	# One of them stays unmarried for the test.
	var single: Worker = main.worker_system.workers[0]
	if single.partner_id != 0:
		main.worker_system.worker_by_id(single.partner_id).partner_id = 0
		single.partner_id = 0
	var place: RegionPlace = state.region.living()[0]
	var worker := single
	state.treasury.add(100)

	place.opinion = 0
	_check(not state.execute(ArrangeMatchCommand.new(matches, place.id, worker.settler_id)),
			"a neighbour without an opinion says no")
	place.opinion = 1
	var silver := state.treasury.silver
	_check(state.execute(ArrangeMatchCommand.new(matches, place.id, worker.settler_id)), "a friend agrees")
	_check(state.treasury.silver == silver - matches.def.match_gift, "the gift is paid")
	_check(not matches.problem(place.id, worker.settler_id).is_empty(), "one match at a time")

	var ctx := main.saves.make_save_context()
	var path := "user://test_match.json"
	main.saves.save_paused_free(func(session: GameSession) -> bool:
		return SaveLoadService.save_game(session, ctx, path, "Match"))
	var loaded := SaveLoadService.load_game(ctx, path)
	_check(loaded != null and int(loaded.state.region.match_pending.get("settler", 0)) == worker.settler_id,
			"the pending match is saved")
	DirAccess.remove_absolute(path)

	var people := main.worker_system.workers.size()
	matches.on_new_day()
	_check(main.worker_system.workers.size() == people, "nobody comes early")
	state.region.match_pending["day"] = state.clock.day()
	matches.on_new_day()
	_check(main.worker_system.workers.size() == people + 1, "the partner arrives")
	_check(main.worker_system.worker_by_id(worker.partner_id) != null
			and main.worker_system.worker_by_id(worker.partner_id).partner_id == worker.settler_id,
			"and they are married")
	_check(state.region.match_pending.is_empty() and place.opinion == 2, "done, and the neighbour likes you more")
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		printerr("FAILED: " + what)

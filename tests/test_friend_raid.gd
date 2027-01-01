extends SceneTree
## Raiding a friend's village from their file: the file's checks, the fight, nothing changed.
## Run from the project folder:
##   bash .claude/scripts/godot_locked.sh --headless -s res://tests/test_friend_raid.gd

const FOLDER := "user://test_friends"

var _failures: int = 0


func _initialize() -> void:
	WorkerProfiles.neutral_stats = true
	_run.call_deferred()


func _run() -> void:
	var main := (load("res://scenes/Main.tscn") as PackedScene).instantiate() as Main
	root.add_child(main)
	await process_frame
	var workers := main.worker_system.workers
	var house: Variant = main.game_state.find_building_spot(load("res://data/buildings/storehouse.tres"),
			workers[0].tile)
	main.game_state.add_building(load("res://data/buildings/storehouse.tres"), house, 0)
	DirAccess.make_dir_recursive_absolute(FOLDER)
	var ctx := main.saves.make_save_context()
	var path := FOLDER + "/friend.json"
	main.saves.save_paused_free(func(session: GameSession) -> bool:
		return SaveLoadService.save_game(session, ctx, path, "Friend"))

	_check(main.saves.raid_friend("friend.json", 0, FOLDER) == null, "unarmed settlers cannot raid")
	var sword: ResourceDef = load("res://data/combat.tres").test_weapon
	for i in 2:
		workers[i].weapon = sword
	var before := [workers.size(), workers[0].tile, workers[0].health]
	var view: VisitView = main.saves.raid_friend("friend.json", 0, FOLDER)
	_check(view != null, "the raid window opens")
	if view != null:
		_check(view.visit.session.worker_system.combat.enemies().size() == 2, "both armed settlers raid")
		for i in 20:
			view.visit.step(0.5)
		view.visit.skip()
		await process_frame
		_check(view.visit.is_over(), "the fight ends")
		_check(view.result_label().text.contains("neither village has changed"), "the result is shown")
		view.queue_free()
	_check(before == [workers.size(), workers[0].tile, workers[0].health]
			and not main.worker_system.combat.is_fighting(), "your village is untouched")

	_write(path, "not a village")
	_check(VillageVisit.load_village(ctx, path) == null, "a damaged file is refused")
	_write(path, JSON.stringify({"world": {"settings": {"width": 9000, "height": 64}}, "buildings": []}))
	_check(VillageVisit.load_village(ctx, path) == null and VillageVisit.last_error.contains("too big"),
			"a huge map is refused")
	_write(path, JSON.stringify({"world": {"settings": {}}, "buildings": [{"type": "death_star"}]}))
	_check(VillageVisit.load_village(ctx, path) == null and VillageVisit.last_error.contains("does not know"),
			"an unknown building is refused")
	DirAccess.remove_absolute(path)
	DirAccess.remove_absolute(FOLDER)
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _write(path: String, text: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		printerr("FAILED: " + what)

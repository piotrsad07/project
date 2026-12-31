extends SceneTree
## Weapons, shields and ammunition: handing them out and back, quivers, the Gear tab and the save.
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_gear.gd

var _failures: int = 0


func _initialize() -> void:
	WorkerProfiles.neutral_stats = true
	await _in_main()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _in_main() -> void:
	var main: Node = (load("res://scenes/Main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await process_frame
	main.set_process(false)
	var state: GameState = main.game_state
	var system: WorkerSystem = main.worker_system
	var spot := TestHelpers.find_grass_area(state.map, 8, 8)
	var store := state.add_building(load("res://data/buildings/storehouse.tres"), spot + Vector2i(2, 2))
	var worker: Worker = system.spawn_worker_at(load("res://data/units/worker.tres"), store.entrance_cell())
	var bow: ResourceDef = load("res://data/resources/bow.tres")
	var sword: ResourceDef = load("res://data/resources/sword.tres")
	var shield: ResourceDef = load("res://data/resources/shield.tres")
	var arrows: ResourceDef = load("res://data/resources/arrows.tres")
	var fine_sword := QualityGoods.variants(sword)[0]
	for good: ResourceDef in [bow, sword, fine_sword, shield]:
		store.storage.add_produced(good, 1)
	store.storage.add_produced(arrows, 25)

	_check(not state.execute(SetGearCommand.new(worker, &"shield", shield)), "no shield without a weapon")
	_check(state.execute(SetGearCommand.new(worker, &"weapon", sword)) and worker.weapon == fine_sword, "takes the best sword")
	_check(state.execute(SetGearCommand.new(worker, &"shield", shield)) and state.stockpile.total(shield) == 0, "sword and shield")
	_check(state.execute(SetGearCommand.new(worker, &"weapon", bow)) and worker.shield == null, "a bow drops the shield")
	_check(state.stockpile.total(shield) == 1 and state.stockpile.total(fine_sword) == 1, "both go back")
	GearSystem.refill(state, system.workers)
	_check(worker.ammo_count == 20 and state.stockpile.total(arrows) == 5, "quiver filled to 20")

	main.get("_settler_panel").show_worker(worker)
	main.get("_settler_panel").select_tab(SettlerPanel.Tab.GEAR)
	await process_frame
	var page: GearPage = main.get("_settler_panel").get("_gear_page")
	_check(page.choice_texts(&"weapon").has("Put back") and page.choice_texts(&"weapon").has("Take fine sword"), "drop-down")

	var path := "user://test_gear.json"
	var ctx: SaveContext = main.saves.make_save_context()
	_check(main.saves.save_paused_free(func(session: GameSession) -> bool:
		return SaveLoadService.save_game(session, ctx, path)), "saved")
	var loaded := SaveLoadService.load_game(ctx, path)
	var again: Worker = loaded.worker_system.worker_by_id(worker.settler_id) if loaded != null else null
	_check(again != null and again.weapon == bow and again.ammo_count == 20, "gear is saved")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))

	system.remove_worker(worker)
	_check(state.stockpile.total(bow) == 1 and state.stockpile.total(arrows) == 25, "a settler who leaves hands it back")
	main.queue_free()


func _check(condition: bool, label: String) -> void:
	if not condition:
		_failures += 1
		print("FAIL: " + label)

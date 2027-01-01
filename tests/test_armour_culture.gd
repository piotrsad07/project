extends SceneTree
## Padded armour (handing out, its effect on a hit, the save, the look) and the two cultures.
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_armour_culture.gd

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
	var armour: ResourceDef = load("res://data/resources/padded_armour.tres")
	store.storage.add_produced(armour, 1)

	_check(state.execute(SetGearCommand.new(worker, &"armour", armour)) and worker.armour == armour, "puts armour on")
	var fighter := Combatant.for_worker(worker, system.combat.def)
	_check(CombatRules.after_armour(fighter, 20) == 15, "a hit of 20 does 15")
	await process_frame
	await process_frame
	_check(main.find_children("Armour", "Node3D", true, false).size() == 1, "the vest shows")

	var research := state.research
	var hill: ResearchDef = research.catalog.find(&"hill_folk")
	var river: ResearchDef = research.catalog.find(&"river_folk")
	var sash: ResearchDef = research.catalog.find(&"river_sash")
	research.enqueue(river)
	research.queue.append(sash.id)
	research.start(hill)
	research.add_points(hill.points)
	_check(hill.id in research.done, "hill folk studied")
	_check(not research.can_start(river) and not research.can_queue(river), "river folk is closed for good")
	_check(research.active != river and research.queue.is_empty(), "what was closed left the queue")
	_check(CultureDef.look(research)["head"] == &"cap", "a round cap")

	var path := "user://test_armour_culture.json"
	var ctx: SaveContext = main.saves.make_save_context()
	_check(main.saves.save_paused_free(func(session: GameSession) -> bool:
		return SaveLoadService.save_game(session, ctx, path)), "saved")
	var loaded := SaveLoadService.load_game(ctx, path)
	var again: Worker = loaded.worker_system.worker_by_id(worker.settler_id) if loaded != null else null
	_check(again != null and again.armour == armour, "armour is saved")
	_check(loaded != null and hill.id in loaded.state.research.done, "the culture is saved")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))

	system.remove_worker(worker)
	_check(state.stockpile.total(armour) == 1, "a settler who leaves hands it back")
	main.queue_free()


func _check(condition: bool, label: String) -> void:
	if not condition:
		_failures += 1
		print("FAIL: " + label)

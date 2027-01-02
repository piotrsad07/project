extends SceneTree
## Checks how construction sites look in the real Main scene (no window needed): a ghost
## (see-through) model with a progress bar, which becomes the solid model when finished.
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_construction_view.gd

var _failures: int = 0
var _house: BuildingDef = load("res://data/buildings/house.tres")


func _initialize() -> void:
	WorkerProfiles.neutral_stats = true   # random traits would change the numbers
	var main: Node = (load("res://scenes/Main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await process_frame
	main.set_process(false)
	var state: GameState = main.get("game_state")
	var view: BuildingsView = main.get_node("BuildingsView")
	var system: WorkerSystem = main.get("worker_system")
	var closest := 99
	for i in system.workers.size():
		for j in range(i + 1, system.workers.size()):
			var gap := system.workers[i].tile - system.workers[j].tile
			closest = mini(closest, maxi(absi(gap.x), absi(gap.y)))
	_check(system.workers.size() == 4 and closest >= 2, "the 4 starting workers stand at least 2 tiles apart (closest %d)" % closest)
	var women := system.workers.filter(func(w: Worker) -> bool: return w.is_female()).size()
	_check(women == 2 and system.workers.all(func(w: Worker) -> bool: return not w.is_child()), "they are 2 women and 2 men, all adults")
	var spot: Variant = state.find_building_spot(_house, Vector2i(5, 5))
	var command := PlaceBuildingCommand.new(_house, spot as Vector2i)
	_check(state.execute(command), "a house site is placed")
	var site := command.site
	var ghost := view.model_of(site)
	_check(ghost != null and _is_see_through(ghost), "the site is drawn as a see-through ghost")
	var bar := view.bar_of(site)
	_check(bar != null and is_equal_approx(bar.fill_ratio(), 0.0), "with an empty progress bar above it")
	site.storage.reserve_space(load("res://data/resources/wood.tres"), 15)
	site.storage.receive_reserved(load("res://data/resources/wood.tres"), 15)
	view._process(0.0)
	_check(is_equal_approx(bar.fill_ratio(), 0.5), "half the wood delivered fills half the bar")
	state.finish_construction(site)
	await process_frame
	var solid := view.model_of(site)
	_check(solid != null and solid != ghost and not _is_see_through(solid), "when finished it gets its solid model")
	_check(view.bar_of(site) == null, "and the progress bar is gone")
	main.queue_free()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _is_see_through(model: Node3D) -> bool:
	# the first mesh, of a box or of a model file
	var body := model.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var material := body.get_active_material(0) as StandardMaterial3D
	return material.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA and material.albedo_color.a < 1.0


func _check(condition: bool, label: String) -> void:
	if condition:
		print("PASS: ", label)
	else:
		_failures += 1
		print("FAIL: ", label)

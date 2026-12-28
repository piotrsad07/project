extends SceneTree
## Icons and names over settlers: the need rules, the saved "Show all names" setting, and the
## labels in the real Main scene. Needs no window.
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_overhead.gd

const SETTINGS_PATH := "user://test_view_settings.cfg"

var _failures: int = 0


func _initialize() -> void:
	WorkerProfiles.neutral_stats = true
	_test_view_settings()
	var main: Node = (load("res://scenes/Main.tscn") as PackedScene).instantiate()
	var settings: StartSettings = (main.get("start_settings") as StartSettings).duplicate()
	settings.starting_workers = 2
	main.set("start_settings", settings)
	root.add_child(main)
	await process_frame
	main.set_process(false)
	var before := ViewSettings.new()
	before.load_or_default()
	_test_needs(main)
	_test_labels(main)
	_test_under_hud(main)
	before.save()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _test_view_settings() -> void:
	DirAccess.remove_absolute(SETTINGS_PATH)
	var file := ConfigFile.new()
	file.set_value("pins", "resources", ["wood"])
	file.save(SETTINGS_PATH)
	var first := ViewSettings.new(SETTINGS_PATH)
	first.load_or_default()
	_check(not first.show_all_names, "all names are off by default")
	first.set_show_all_names(true)
	var second := ViewSettings.new(SETTINGS_PATH)
	second.load_or_default()
	_check(second.show_all_names, "the setting is remembered")
	file = ConfigFile.new()
	file.load(SETTINGS_PATH)
	_check(file.get_value("pins", "resources", []) == ["wood"], "saving it keeps the pinned resources")
	DirAccess.remove_absolute(SETTINGS_PATH)


func _test_needs(main: Node) -> void:
	var system: WorkerSystem = main.worker_system
	var state: GameState = main.game_state
	var worker: Worker = system.workers[0]
	worker.finish_task()
	worker.hunger = worker.hunger_def.max_hunger
	worker.set_cold(false, 1.0, 1.0)
	_check(OverheadNeeds.of(worker).is_empty(), "a fed, warm, awake settler has no icons")
	worker.hunger = worker.hunger_def.eat_below - 1.0
	_check(OverheadNeeds.of(worker) == [OverheadNeeds.Need.HUNGRY], "below eat_below shows hungry")
	worker.set_cold(true, 0.8, 0.8)
	_check(OverheadNeeds.of(worker) == [OverheadNeeds.Need.HUNGRY, OverheadNeeds.Need.COLD], "hungry and cold show together")
	worker.home = null
	state.clock.total_hours = 23.0
	_check(state.clock.hour() == 23, "it is 23:00")
	worker.carried_amount = 0
	_check(worker.try_off_duty(), "the settler stops for the night")
	_check(OverheadNeeds.is_sleepy(worker), "outdoors at night on the way to sleep shows sleepy")
	state.clock.total_hours = 12.0
	worker.finish_task()
	_check(not OverheadNeeds.is_sleepy(worker), "not sleepy in the day")


func _test_labels(main: Node) -> void:
	var view: WorkersView = main.get_node("WorkersView")
	var menu: PauseMenu = main.get_node("UI/PauseMenu")
	for agent in view.agents:
		agent.set_process(false)
	view.set_show_all_names(false)
	var first := view.agents[0]
	var second := view.agents[1]
	var label: Label3D = first.get_node("StateLabel")
	var other: Label3D = second.get_node("StateLabel")
	view.set_focus(null, null)
	_check(not label.visible and not other.visible, "no names without hover, selection or the setting")
	_check(first.shown_needs() == OverheadNeeds.of(first.worker), "the icons match the needs, also without a name")
	view.set_focus(first.worker, null)
	_check(label.visible and not other.visible, "hovering shows that settler's name only")
	_check(label.text == first.worker.first_name + "\n" + WorkerText.state_text(first.worker), "with what they are doing")
	view.set_focus(null, second.worker)
	_check(not label.visible and other.visible, "the selected settler keeps the name")
	view.set_focus(null, null)
	menu.show_all_names_toggled.emit(true)
	_check(label.visible and other.visible and label.text == first.worker.first_name, "the menu box shows every name, without the activity")
	menu.show_all_names_toggled.emit(false)
	_check(not label.visible and not other.visible, "and hides them again")


## Icons behind the banners slide down to just below them.
func _test_under_hud(main: Node) -> void:
	var view: WorkersView = main.get_node("WorkersView")
	_check(not view.hud_cover.call().is_empty(), "main tells the view where the HUD is")
	var agent := view.agents[0]
	agent.worker.hunger = 0.0
	agent.worker.finish_task()
	agent.hud_rects = []
	agent.set_overhead(false, false)
	var icon: Sprite3D = agent.find_children("*", "Sprite3D", false, false)[0]
	var free_y := icon.offset.y
	var camera := root.get_camera_3d()
	var feet := camera.unproject_position(agent.global_position)
	agent.hud_rects = [Rect2(feet.x - 500.0, feet.y - 1000.0, 1000.0, 1000.0)]
	agent.set_overhead(false, false)
	_check(icon.offset.y < free_y, "an icon under a banner slides down")
	agent.hud_rects = [Rect2(feet.x + 5000.0, 0.0, 10.0, 10.0)]
	agent.set_overhead(false, false)
	_check(is_equal_approx(icon.offset.y, free_y), "and stays put when nothing covers it")


func _check(condition: bool, label: String) -> void:
	print(("PASS: " if condition else "FAIL: ") + label)
	if not condition:
		_failures += 1

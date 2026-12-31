extends SceneTree
## Parchment scrolls in the real Main scene: opening one pauses the game, dims the world, locks the
## sundial and stops the camera; closing (seal, button, Esc) gives back the player's own pause and
## speed. Esc closes a scroll without opening the Esc menu; only one scroll is open at a time;
## the Build panel and a scroll shut each other; clicking a name in Jobs closes it and glides.
## Run: ..\..\Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_scrolls_in_main.gd

var _failures: int = 0
var _main: Node
var _clock: GameClock


func _initialize() -> void:
	_main = (load("res://scenes/Main.tscn") as PackedScene).instantiate()
	root.add_child(_main)
	await process_frame
	_main.set_process(false)
	_clock = (_main.game_state as GameState).clock
	_test_open_pauses_and_dims()
	_test_close_restores_running_speed()
	_test_already_paused_stays_paused()
	_test_esc_closes_without_menu()
	_test_keys_ignored_while_open()
	_test_one_scroll_at_a_time()
	_test_build_panel_and_scroll()
	await _test_wheel_over_dim()
	await _test_jobs_click_closes_and_glides()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _check(condition: bool, message: String) -> void:
	print("%s: %s" % ["PASS" if condition else "FAIL", message])
	if not condition:
		_failures += 1


func _jobs() -> JobsPanel:
	return _main.get_node("UI/JobsPanel")


func _resources() -> ResourcesPanel:
	return _main.get_node("UI/ResourcesPanel")


func _clock_panel() -> ClockPanel:
	return _main.get_node("UI/ClockPanel")


func _camera() -> CameraController:
	return _main.get_node("CameraRig")


func _action(action: StringName) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	_main._input(event)
	_main._unhandled_input(event)


func _set_clock(step: int, want_paused: bool) -> void:
	var state: GameState = _main.game_state
	state.execute(SetGameSpeedCommand.new(step))
	if _clock.paused != want_paused:
		state.execute(TogglePauseCommand.new())


func _test_open_pauses_and_dims() -> void:
	_set_clock(3, false)
	var dim: ColorRect = _main.world_dim
	_check(dim != null and not dim.visible, "the world dimmer exists and is hidden at start")
	_check(_main.get_node("UI").get_child(0) == dim, "the dimmer is the first UI child (the HUD stays above it)")
	_jobs().open()
	_check(_main.is_scroll_open() and _main.open_scroll() == _jobs(), "Main knows the Jobs scroll is open")
	_check(_clock.paused and _clock.speed == 3, "opening a scroll pauses the game (speed kept at 3x)")
	_check(dim.visible and dim.mouse_filter == Control.MOUSE_FILTER_STOP, "the world is dimmed and can't be clicked")
	_check(_clock_panel().is_locked(), "the sundial's buttons are locked")
	_check(not _camera().is_processing(), "the camera stands still")
	_jobs().seal_button().pressed.emit()
	_check(not _jobs().visible and not _main.is_scroll_open(), "the wax seal closes it")


func _test_close_restores_running_speed() -> void:
	_check(not _clock.paused and _clock.speed == 3, "closing gives back running at 3x")
	_check(not _main.world_dim.visible and not _clock_panel().is_locked() and _camera().is_processing(), "dimmer, sundial lock and camera are back to normal")
	_set_clock(5, false)
	_resources().open()
	_resources().roll_up_button().pressed.emit()
	_check(not _clock.paused and _clock.speed == 5, "the Resources scroll and 'Roll up the scroll' also restore 5x")


func _test_already_paused_stays_paused() -> void:
	_set_clock(2, true)
	_jobs().open()
	_check(_clock.paused, "a paused game stays paused while a scroll is open")
	_jobs().close()
	_check(_clock.paused and _clock.speed == 2, "and stays paused at 2x after closing")
	_set_clock(1, false)


func _test_esc_closes_without_menu() -> void:
	_jobs().open()
	_action(&"pause_menu")
	_check(not _jobs().visible, "Esc closes the scroll")
	_check(not _main.is_menu_open(), "and does not open the Esc menu")
	_check(not _clock.paused, "the game runs again")
	_action(&"pause_menu")
	_check(_main.is_menu_open(), "the next Esc (nothing open) opens the menu as before")
	_main.close_menu()


func _test_keys_ignored_while_open() -> void:
	_set_clock(2, false)
	_jobs().open()
	_action(&"game_pause")
	_action(&"game_speed_up")
	_action(&"group_4")
	_check(_clock.paused and _clock.speed == 2, "Space, + and the 4 key do nothing while a scroll is open")
	_jobs().close()
	_check(not _clock.paused and _clock.speed == 2, "so closing restores exactly 2x running")
	_set_clock(1, false)


func _test_one_scroll_at_a_time() -> void:
	_set_clock(4, false)
	_jobs().open()
	_action(&"toggle_stores")
	_check(_resources().visible and not _jobs().visible, "I opens Resources and rolls up Jobs")
	_check(_clock.paused and _main.open_scroll() == _resources(), "the game stays paused while switching")
	_action(&"toggle_stores")
	_check(not _resources().visible and not _clock.paused and _clock.speed == 4, "I closes it again and 4x comes back")
	_set_clock(1, false)


func _test_build_panel_and_scroll() -> void:
	var build: BuildPanel = _main.get_node("UI/BuildPanel")
	var banners: HudBanners = _main.get_node("UI/HudBanners")
	banners.press(&"build")
	_check(build.visible, "(setup) the Build panel is open")
	_jobs().open()
	_check(not build.visible, "opening a scroll closes the Build panel")
	banners.press(&"build")
	_check(build.visible and not _jobs().visible and not _clock.paused, "the Build banner rolls the scroll up and opens Build")
	banners.press(&"build")


func _test_wheel_over_dim() -> void:
	var jobs := _jobs()
	jobs.open()
	for i in 80:
		var label := Label.new()
		label.text = "Filler %d" % i
		jobs.content().add_child(label)
	jobs.finish_animation()
	for i in 3:
		await process_frame
	_check(jobs.max_scroll() > 0.0, "(setup) the filled scroll is long enough to scroll")
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_WHEEL_DOWN
	event.pressed = true
	_main._scrolls._on_dim_input(event)
	_check(jobs.scroll_offset() > 0.0, "the wheel over the dimmed world moves the open scroll")
	jobs.close()
	jobs.refresh()


func _test_jobs_click_closes_and_glides() -> void:
	var state: GameState = _main.game_state
	var house: BuildingDef = load("res://data/buildings/house.tres")
	var spot: Vector2i = state.find_building_spot(house, Vector2i(int(state.map.width / 2.0) + 8, int(state.map.height / 2.0) + 8))
	var building := state.add_building(house, spot)
	_set_clock(3, false)
	_jobs().open()
	_jobs().building_clicked.emit(building)
	await process_frame
	_check(not _jobs().visible and not _clock.paused and _clock.speed == 3, "clicking a name rolls the scroll up and the game carries on")
	_check(_camera().is_focusing(), "and the camera glides to it")

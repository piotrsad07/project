extends SceneTree
## Checks the world map scroll: the owned cell is marked, every neighbour has a Merge button that
## is disabled (with the reason) until there are enough settlers and food, pressing it merges
## through the command, and in Main the M key opens it (pausing the game like other scrolls).
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_world_map_panel.gd

var _failures: int = 0
var _food: ResourceDef = load("res://data/resources/food.tres")
var _settlers: int = 0


func _initialize() -> void:
	await _test_panel_alone()
	await _test_in_main()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _test_panel_alone() -> void:
	var settings := load("res://data/default_map_settings.tres").duplicate() as MapSettings
	var state := StateFactory.with_goods(MapGenerator.generate(settings), {_food: 100})
	state.rules = load("res://data/game_rules.tres")
	state.map_settings = settings
	var panel := (load("res://ui/WorldMapPanel.tscn") as PackedScene).instantiate() as WorldMapPanel
	root.add_child(panel)
	await process_frame
	panel.setup(state, func() -> int: return _settlers)
	panel.open()
	_check(panel.shows_owned(Vector2i.ZERO), "the start cell is shown as owned")
	var drawn := panel._view.land_image()
	_check(drawn.get_width() == settings.width * 7 and drawn.get_used_rect().has_area(), "the whole drawn land is inked")
	panel.select_cell(Vector2i(1, 1))
	_check(panel.merge_button(Vector2i(1, 1)) == null, "a diagonal cell has no Merge button")
	panel.select_cell(Vector2i(1, 0))
	var east := panel.merge_button(Vector2i(1, 0))
	_check(east != null and east.disabled and not east.tooltip_text.is_empty(), "with no settlers the button is disabled and says why")
	_settlers = state.rules.merge_population_needed(0)
	panel.refresh()
	_check(east.disabled and east.tooltip_text == "Scout it first", "unscouted land can't be merged")
	_check(panel.scout_button(Vector2i(1, 0)) != null, "unknown land has a Scout button")
	state.world.mark_scouted(Vector2i(1, 0))
	east = panel.merge_button(Vector2i(1, 0))
	_check(panel.scout_button(Vector2i(1, 0)) == null, "the button goes once it is scouted")
	_check(not east.disabled, "with enough settlers and food the button is enabled")
	var messages: Array[String] = []
	panel.merged.connect(func(text: String) -> void: messages.append(text))
	east.pressed.emit()
	_check(state.world.owns(Vector2i(1, 0)) and messages.size() == 1, "pressing Merge merges the cell and sends a message")
	panel.select_cell(Vector2i(2, 0))
	_check(panel.shows_owned(Vector2i(1, 0)) and panel.blocked_reason(Vector2i(2, 0)) != "", "the panel shows the new cell; more land still has its price"  )
	_check(state.map.width == settings.width * 2, "the map really grew")
	panel.queue_free()


func _test_in_main() -> void:
	var main: Node = (load("res://scenes/Main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await process_frame
	main.set_process(false)
	var panel: WorldMapPanel = main.get_node("UI/WorldMapPanel")
	_check(InputMap.has_action(&"toggle_world_map"), "the toggle_world_map action exists")
	var event := InputEventAction.new()
	event.action = &"toggle_world_map"
	event.pressed = true
	main._unhandled_input(event)
	_check(panel.is_open() and main.is_scroll_open(), "the key opens the world map as a scroll")
	_check(main.game_state.clock.paused, "which pauses the game")
	main._unhandled_input(event)
	_check(not panel.is_open(), "the key closes it again")
	# A real M press: an action event would hide another action taking the same key.
	var key := InputEventKey.new()
	key.physical_keycode = KEY_M
	key.pressed = true
	main._unhandled_input(key)
	_check(panel.is_open(), "pressing M opens the world map")
	main.queue_free()


func _check(condition: bool, label: String) -> void:
	print(("PASS: " if condition else "FAIL: ") + label)
	if not condition:
		_failures += 1

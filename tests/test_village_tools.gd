extends SceneTree
## Stage 13 items 5 to 8 in the real Main scene: pinned goods keep a dragged order, half speed
## and "+1h" while paused, hiding a Village need (and keeping it hidden after loading), and
## scrolls and tabs reopening where they were left. No window needed.

const PINS_PATH := "user://test_village_tools.cfg"

var _failures: int = 0


func _initialize() -> void:
	var main: Node = (load("res://scenes/Main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await process_frame
	main.set_process(false)
	_test_pin_order(main)
	_test_half_speed(main)
	_test_forward_hour(main)
	await _test_dismiss(main)
	await _test_scrolls(main)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(PINS_PATH))
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _check(condition: bool, message: String) -> void:
	print("%s: %s" % ["PASS" if condition else "FAIL", message])
	if not condition:
		_failures += 1


func _test_pin_order(main: Node) -> void:
	var catalog: ResourceCatalog = main.resource_catalog
	var pins := ResourcePins.new(catalog, PINS_PATH)
	var wood := catalog.find(&"wood")
	var stone := catalog.find(&"stone")
	var berries := catalog.find(&"berries")
	pins.move(berries, wood)
	_check(pins.pinned() == [berries, wood, stone], "dragging berries onto wood puts it first")
	pins.move(berries, stone)
	_check(pins.pinned() == [wood, stone, berries], "dragging down onto stone puts it after stone")
	pins.move(stone, wood)
	var again := ResourcePins.new(catalog, PINS_PATH)
	again.load_or_default()
	_check(again.pinned() == [stone, wood, berries], "the order is kept in the settings file")
	var corner: PinnedResources = main.get_node("UI/PinnedResources")
	var row: Control = corner.get_child(0)
	_check(row.tooltip_text.contains("drag to reorder"), "a pinned row says it can be dragged")


func _test_half_speed(main: Node) -> void:
	var state: GameState = main.game_state
	_check(state.execute(SetGameSpeedCommand.new(0.5)), "half speed is allowed")
	var before := state.clock.total_hours
	state.clock.advance(10.0)
	_check(is_equal_approx(state.clock.total_hours - before, 0.5), "10 real seconds are half a game hour")
	var saved := SaveWorkerSerializer.write_clock(state.clock)
	state.clock.set_speed(1.0)
	SaveWorkerSerializer.apply_clock(saved, state.clock)
	_check(state.clock.speed == 0.5, "half speed survives a save")
	var encoded := CommandCodec.encode(SetGameSpeedCommand.new(0.5), state, main.worker_system)
	var line: Dictionary = JSON.parse_string(JSON.stringify(encoded))
	var decoded := CommandCodec.decode(line, state, main.worker_system, {}) as SetGameSpeedCommand
	_check(decoded != null and decoded.step == 0.5, "half speed survives an action recording")
	state.clock.set_speed(1.0)


func _test_forward_hour(main: Node) -> void:
	var state: GameState = main.game_state
	_check(not state.execute(ForwardHourCommand.new()), "+1h does nothing while the game runs")
	var button: Button = main.find_child("ForwardButton", true, false)
	_check(button.visible and button.disabled, "+1h is shown grayed out while the game runs")
	state.clock.set_paused(true)
	_check(button.visible and not button.disabled, "+1h can be clicked while paused")
	state.clock.total_hours = 9.0
	_check(state.execute(ForwardHourCommand.new()), "+1h works while paused")
	var frames := 0
	while state.clock.is_forwarding() and frames < 1000:
		main.step_frame(100000)
		frames += 1
	_check(state.clock.total_hours == 10.0 and state.clock.paused, "exactly one hour passes, still paused (%f)" % state.clock.total_hours)
	_check(frames == 20, "the hour plays over about 2 seconds (%d tenth-second frames)" % frames)
	state.execute(ForwardHourCommand.new())
	state.clock.set_paused(false)
	_check(not state.clock.is_forwarding(), "unpausing ends the +1h hour")


func _test_dismiss(main: Node) -> void:
	var state: GameState = main.game_state
	var needs: VillageNeeds = main.village_needs
	var note: VillageNeedsNote = main.get_node("UI/VillageNeedsNote")
	needs.tick(1.0)
	var first: VillageNeeds.Line = needs.lines()[0]
	var total := needs.all_lines().size()
	note.dismiss_line(0)
	_check(not note.line_texts().has(first.text), "a right-clicked need leaves the note (%s)" % first.text)
	_check(needs.all_lines().size() == total and needs.all_lines().any(
			func(line: VillageNeeds.Line) -> bool: return line.hidden), "the Village scroll still has it, marked hidden")
	var ctx: SaveContext = main.saves.make_save_context()
	var written: Array = []
	main.saves.save_paused_free(func(session: GameSession) -> bool:
		written.append(SaveLoadService.to_dictionary(session, ctx))
		return true)
	var data: Dictionary = written[0]
	var loaded := SaveLoadService.from_dictionary(JSON.parse_string(JSON.stringify(data)), ctx)
	_check(loaded != null and loaded.state.dismissed_needs.has(first.key), "it stays hidden after loading")
	_check(not state.execute(DismissNeedCommand.new(VillageNeeds.FIRE_KEY + "1", 24.0)), "a fire can't be hidden")
	state.clock.total_hours += 25.0
	needs.tick(1.0)
	_check(not state.dismissed_needs.has(first.key), "after a day it may show again")
	await process_frame


func _test_scrolls(main: Node) -> void:
	root.size = Vector2i(1152, 500)
	var chronicle: ChroniclePanel = main.get_node("UI/ChroniclePanel")
	for i in 80:
		main.game_state.chronicle.add(&"birth", "Line %d" % i)
		main.game_state.messages.add(&"goal", "News %d" % i)
	chronicle.open()
	await _frames(3)
	chronicle.scroll_by(200.0)
	chronicle.select_tab(ChroniclePanel.Tab.MESSAGES)
	await _frames(3)
	_check(chronicle.scroll_offset() == 0.0, "another chronicle tab starts at its own place")
	chronicle.scroll_by(100.0)
	chronicle.select_tab(ChroniclePanel.Tab.CHRONICLE)
	await _frames(3)
	_check(chronicle.scroll_offset() == 200.0, "the first tab is where it was left (%f)" % chronicle.scroll_offset())
	chronicle.close()
	chronicle.open()
	chronicle.finish_animation()
	await _frames(3)
	_check(chronicle.scroll_offset() == 200.0, "a scroll reopens where it was left (%f)" % chronicle.scroll_offset())
	chronicle.close()

	var build: BuildPanel = main.get_node("UI/BuildPanel")
	build.visible = true
	var tabs := build.tab_ids()
	build.select_tab(tabs[1])
	await _frames(3)
	var list: ScrollContainer = build.get_node("Margin/Content/Scroll")
	list.scroll_vertical = 40
	var left := list.scroll_vertical
	build.select_tab(tabs[0])
	await _frames(3)
	build.select_tab(tabs[1])
	await _frames(3)
	_check(left > 0 and list.scroll_vertical == left, "a build tab keeps its scroll (%d, was %d)" % [list.scroll_vertical, left])


func _frames(count: int) -> void:
	for i in count:
		await process_frame

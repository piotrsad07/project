extends SceneTree
## Every scroll, side panel, tab and pick list, opened in a small window in a village of 100
## settlers: nothing may run off the screen. Long scrolls may be taller than the window (the
## wheel moves them), but never wider.
## Run: ..\..\Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_panels_crowded.gd

const Crowd := preload("res://tests/crowded_village.gd")
## The smallest layout the game ever has: the window scales the picture, so a 1280 x 720 window
## (or any 16:9 one) lays the panels out exactly like this.
const LAYOUT := Vector2i(1440, 810)
## The UI size these panels are checked at: full size, the hardest one to fit.
const FULL_SIZE := 1.0
const SLACK := 1.0

var _failures: int = 0
var _main: Node


func _initialize() -> void:
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP   # headless has no real window
	seed(100)
	WorkerProfiles.neutral_stats = true
	_main = (load("res://scenes/Main.tscn") as PackedScene).instantiate()
	root.add_child(_main)
	root.content_scale_factor = FULL_SIZE
	current_scene = _main
	await _frames(3)
	root.content_scale_factor = FULL_SIZE   # again: Main applies the saved UI size
	await _frames(3)
	Crowd.fill(_main)
	_check(Vector2i(root.get_visible_rect().size) == LAYOUT, "the layout is %s" % root.get_visible_rect().size)
	_check(_main.worker_system.workers.size() == Crowd.SETTLERS, "%d settlers live here" % _main.worker_system.workers.size())
	_main.game_state.clock.paused = true
	await _frames(3)
	await _test_scrolls()
	await _test_settler_panel()
	await _test_building_panels()
	await _test_build_panel()
	await _test_menu()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _check(condition: bool, message: String) -> void:
	print("%s: %s" % ["PASS" if condition else "FAIL", message])
	if not condition:
		_failures += 1


func _frames(count: int) -> void:
	for i in count:
		await process_frame


func _find(type: String) -> Node:
	return _main.get_node("UI").find_children("*", type, true, false)[0]


## Checks every shown control of the panel. `scrolls_down` = only the sides matter.
func _check_inside(panel: Control, what: String, scrolls_down: bool = false) -> void:
	var screen := panel.get_viewport_rect().grow(SLACK)
	var outside: Array[String] = []
	var controls: Array[Node] = panel.find_children("*", "Control", true, false)
	controls.append(panel)
	for node in controls:
		var control := node as Control
		if not control.is_visible_in_tree() or control.size == Vector2.ZERO:
			continue
		var rect := control.get_global_rect()
		var sideways := rect.position.x >= screen.position.x and rect.end.x <= screen.end.x
		var downward := scrolls_down or _in_scroll_area(control, panel) \
				or (rect.position.y >= screen.position.y and rect.end.y <= screen.end.y)
		if not (sideways and downward):
			outside.append("%s %s" % [control.name, rect])
	_check(outside.is_empty(), "%s stays on the screen %s" % [what, outside.slice(0, 3)])


func _in_scroll_area(control: Control, panel: Control) -> bool:
	var parent := control.get_parent()
	while parent != null and parent != panel:
		if parent is ScrollContainer:
			return true
		parent = parent.get_parent()
	return false


func _check_scroll(scroll: ParchmentScroll, what: String) -> void:
	await _frames(3)
	scroll.finish_animation()
	await _frames(2)
	_check(scroll.visible, "%s opens" % what)
	_check_inside(scroll, what, true)
	var bounds := scroll.get_global_rect().grow(SLACK)
	var sheet: Control = scroll.get_node("Sheet")
	_check(sheet.get_global_rect().position.x >= bounds.position.x and sheet.get_global_rect().end.x <= bounds.end.x,
			"%s is no wider than its place" % what)
	scroll.close()
	await _frames(2)


func _test_scrolls() -> void:
	for type in ["JobsPanel", "ResourcesPanel", "ResearchPanel", "ChroniclePanel", "VillagePanel",
			"MarketPanel", "SettlerListPanel", "WorldMapPanel"]:
		var scroll := _find(type) as ParchmentScroll
		scroll.open()
		await _check_scroll(scroll, type)


func _test_settler_panel() -> void:
	var panel := _find("SettlerPanel") as SettlerPanel
	panel.show_worker(_main.worker_system.workers[0])
	for tab in SettlerPanel.Tab.values():
		panel.select_tab(tab)
		await _frames(4)
		_check_inside(panel, "settler panel tab %s" % SettlerPanel.Tab.keys()[tab])
	panel.select_tab(SettlerPanel.Tab.OVERVIEW)
	await _check_lists(panel, "settler panel")
	panel.visible = false


func _test_building_panels() -> void:
	var panel := _find("BuildingPanel") as BuildingPanel
	var seen: Array[StringName] = []
	for building in _main.game_state.buildings:
		if seen.has(building.type.id):
			continue
		seen.append(building.type.id)
		panel.show_building(building)
		await _frames(4)
		_check_inside(panel, "%s panel" % building.type.id)
		await _check_lists(panel, "%s panel" % building.type.id)
	panel.show_building(null)


## Opens each drop-down list of the panel: with 100 names it must still fit the window.
func _check_lists(panel: Control, what: String) -> void:
	for node in panel.find_children("*", "OptionButton", true, false):
		var button := node as OptionButton
		if not button.is_visible_in_tree() or button.disabled:
			continue
		button.show_popup()
		await _frames(3)
		var popup := button.get_popup()
		var height := float(popup.size.y)
		_check(height <= root.get_visible_rect().size.y + SLACK,
				"%s: the list of %d fits (%.0f high)" % [what, popup.item_count, height])
		popup.hide()
		await _frames(1)


func _test_build_panel() -> void:
	var panel := _find("BuildPanel") as BuildPanel
	panel.visible = true
	for id in panel.tab_ids():
		panel.select_tab(id)
		await _frames(4)
		_check_inside(panel, "build panel tab %s" % id)
	panel.visible = false


func _test_menu() -> void:
	_main.open_menu()
	await _frames(4)
	_check_inside(_find("PauseMenu") as Control, "the Esc menu")

extends SceneTree
## Long build costs stay on their card, the settler's skills stay inside the window, and the
## export keeps scenes as text (the binary form loses the scrolls' size in the packed game).
## Run: ..\..\Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_ui_fits.gd

var _failures: int = 0


func _initialize() -> void:
	_check(ProjectSettings.get_setting("editor/export/convert_text_resources_to_binary") == false,
		"the export keeps scenes as text")
	var main: Node = (load("res://scenes/Main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	current_scene = main
	await _frames(5)
	await _test_build_cards(main)
	await _test_skills_shown(main)
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _check(condition: bool, message: String) -> void:
	print("%s: %s" % ["PASS" if condition else "FAIL", message])
	if not condition:
		_failures += 1


func _frames(count: int) -> void:
	for i in count:
		await process_frame


func _test_build_cards(main: Node) -> void:
	var panel: BuildPanel = main.get_node("UI/BuildPanel")
	panel.visible = true
	for id in panel.tab_ids():
		panel.select_tab(id)
		await _frames(5)
		for card in panel.get_node("Margin/Content/Scroll/Cards").get_children():
			var row := (card as Button).get_child(0) as Control
			var outer := (card as Button).get_global_rect()
			_check(outer.encloses(row.get_global_rect()), "%s: text stays on the card %s %s" % [card.name, outer, row.get_global_rect()])
	panel.visible = false


func _test_skills_shown(main: Node) -> void:
	var panel: SettlerPanel = main.get_node("UI").find_children("*", "SettlerPanel", true, false)[0]
	panel.show_worker(main.worker_system.workers[0])
	# Low enough that the skills can't all fit, whatever size the window is.
	panel.offset_top = panel.get_viewport_rect().size.y - 400.0
	panel.offset_bottom = panel.offset_top
	panel.select_tab(SettlerPanel.Tab.SKILLS)
	await _frames(5)
	var bottom := panel.get_global_rect().end.y
	_check(bottom <= panel.get_viewport_rect().size.y, "the Skills tab ends inside the window (%.0f)" % bottom)
	_check_skills_all_shown(panel, "low in the window")
	panel.offset_top = 200.0   # its real place
	panel.offset_bottom = panel.offset_top
	panel.select_tab(SettlerPanel.Tab.OVERVIEW)
	panel.select_tab(SettlerPanel.Tab.SKILLS)
	await _frames(5)
	_check_skills_all_shown(panel, "in its place")
	panel.select_tab(SettlerPanel.Tab.JOBS)
	await _frames(3)
	var jobs_end := panel.get_global_rect().end.y
	panel.select_tab(SettlerPanel.Tab.SKILLS)
	await _frames(3)
	panel.select_tab(SettlerPanel.Tab.JOBS)
	await _frames(3)
	_check(is_equal_approx(panel.get_global_rect().end.y, jobs_end), "the panel shrinks again after the Skills tab")


## Every skill row is drawn inside the window, with nothing to scroll.
func _check_skills_all_shown(panel: SettlerPanel, where: String) -> void:
	var scrolls := panel.find_children("*", "ScrollContainer", true, false).filter(func(s: Node) -> bool: return (s as Control).is_visible_in_tree())
	_check(scrolls.is_empty(), "%s: the Skills tab has nothing to scroll" % where)
	var box := panel._skills_box
	var end := box.get_child(box.get_child_count() - 1) as Control
	var bottom := (end.get_global_transform() * end.size).y
	_check(bottom <= panel.get_viewport_rect().size.y and bottom <= panel.get_global_rect().end.y + 1.0,
			"%s: the last skill shows (%.0f)" % [where, bottom])


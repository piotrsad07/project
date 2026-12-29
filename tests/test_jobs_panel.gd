extends SceneTree
## Checks the Jobs tab in the real Main scene: opening it (Jobs banner and J key), the worker list,
## auto-assign, picking a worker by name, unassigning, and demolishing a workplace. No window needed.
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_jobs_panel.gd

var _failures: int = 0


func _initialize() -> void:
	WorkerProfiles.neutral_stats = true   # random traits would change the numbers
	var main: Node = (load("res://scenes/Main.tscn") as PackedScene).instantiate()
	# This test counts workers, so it starts with just 2 (the game itself starts with 4).
	var settings: StartSettings = (main.get("start_settings") as StartSettings).duplicate()
	settings.starting_workers = 2
	main.set("start_settings", settings)
	root.add_child(main)
	await process_frame
	main.set_process(false)
	var state: GameState = main.game_state
	var system: WorkerSystem = main.worker_system
	var panel: JobsPanel = main.get_node("UI/JobsPanel")
	_check(system.workers.size() == 2, "(setup) the game starts with 2 workers")
	_check(system.workers[0].display_name != "" and system.workers[0].display_name != system.workers[1].display_name, "the workers have different names")

	# Opening and closing.
	_check(not panel.visible, "the Jobs tab starts closed")
	_check(panel is ParchmentScroll, "the Jobs panel is a ParchmentScroll")
	_check(_all_nodes(panel).filter(func(n: Node) -> bool: return n is ScrollContainer).is_empty(), "no ScrollContainer in the Jobs scroll")
	var banners: HudBanners = main.get_node("UI/HudBanners")
	_check(banners.press(&"jobs"), "the Jobs banner can be pressed")
	_check(panel.visible, "the Jobs banner opens it")
	_check(InputMap.has_action("toggle_jobs"), "the toggle_jobs action exists")
	var key := InputEventKey.new()
	key.physical_keycode = KEY_J
	key.pressed = true
	_check(key.is_action_pressed("toggle_jobs"), "J is the toggle_jobs key")
	_press(main, "toggle_jobs")
	_check(not panel.visible, "J closes it")
	_press(main, "toggle_jobs")
	_check(panel.visible, "J opens it again")
	for i in 3:
		await process_frame
	var sheet: Control = panel.get_node("%Sheet")
	_check(sheet.size.x <= panel.size.x and sheet.size.y <= sheet.get_combined_minimum_size().y, "the sheet fits the scroll: %s" % sheet.size)

	# The worker list.
	var texts := _label_texts(panel)
	for worker in system.workers:
		_check(texts.has(JobsPanel.worker_line(worker)), "the list shows '%s'" % JobsPanel.worker_line(worker))
	_check(texts.has("No buildings with worker slots yet."), "with no woodcutter it says there are no workplaces")
	_check(panel.content().get_child_count() > 0 and _all_nodes(panel.content()).any(func(n: Node) -> bool: return n is Label and (n as Label).text.begins_with("Workers")), "the rows live under content()")
	_check(texts.has("Hauler 2 · Woodcutter 0 · Forester 0 · Forager 0 · Farmer 0 · Builder 0 · Stonecutter 0 · Digger 0 · Miner 0 · Sawyer 0 · Miller 0 · Baker 0 · Brickmaker 0 · Glassmaker 0 · Stonemason 0 · Charcoal burner 0 · Scholar 0 · Fisher 0 · Hunter 0 · Bard 0 · Healer 0 · Blacksmith 0 · Herder 0 · Weaver 0 · Tailor 0 · Beekeeper 0 · Chandler 0 · Salter 0 · Brewer 0 · Pupil 0"), "it counts workers per profession from the catalog")

	# A woodcutter appears with two free slots.
	var spot: Vector2i = state.find_building_spot(load("res://data/buildings/woodcutter.tres"), Vector2i(int(state.map.width / 2.0) + 6, int(state.map.height / 2.0)))
	var cutter := state.add_building(load("res://data/buildings/woodcutter.tres"), spot)
	await process_frame
	_check(_label_texts(panel).has("%s  0/2" % cutter.display_name), "the woodcutter is listed by its name with 0/2 workers")
	_check(not _label_texts(panel).any(func(t: String) -> bool: return t.contains("(%d, %d)" % [spot.x, spot.y])), "no coordinates are shown")
	_check(_buttons(panel, "Auto-assign").size() == 2, "it has two Auto-assign buttons")

	# "Fill all workplaces" is offered above the workplaces (the rules are in test_auto_assign).
	_check(_buttons(panel, "Fill all workplaces").size() == 1, "there is one Fill all workplaces button")

	# Auto-assign picks the best free worker (all are level 0 here, so the nearest).
	var nearest := system.best_free_worker(cutter)
	_buttons(panel, "Auto-assign")[0].pressed.emit()
	await process_frame
	_check(state.workplace_of(nearest) == cutter, "Auto-assign gave the slot to the nearest free worker (%s)" % nearest.display_name)
	_check(_label_texts(panel).has("%s  1/2" % cutter.display_name), "the woodcutter shows 1/2")
	_check(_label_texts(panel).has(JobsPanel.worker_line(nearest)) and WorkerText.profession_name(nearest) == "Woodcutter", "the worker's line says Woodcutter")
	_check(_label_texts(panel).has("Hauler 1 · Woodcutter 1 · Forester 0 · Forager 0 · Farmer 0 · Builder 0 · Stonecutter 0 · Digger 0 · Miner 0 · Sawyer 0 · Miller 0 · Baker 0 · Brickmaker 0 · Glassmaker 0 · Stonemason 0 · Charcoal burner 0 · Scholar 0 · Fisher 0 · Hunter 0 · Bard 0 · Healer 0 · Blacksmith 0 · Herder 0 · Weaver 0 · Tailor 0 · Beekeeper 0 · Chandler 0 · Salter 0 · Brewer 0 · Pupil 0"), "the profession counts update")

	# Picking the other worker by name.
	var other := system.workers[0] if system.workers[0] != nearest else system.workers[1]
	var pickers := _pickers(panel)
	_check(pickers.size() == 1 and pickers[0].item_count == 2 and pickers[0].get_item_text(1) == WorkerPicker.line(state, other, cutter), "the drop-down lists the one other worker (%s)" % pickers[0].get_item_text(1))
	pickers[0].select(1)
	pickers[0].item_selected.emit(1)
	await process_frame
	_check(state.workplace_of(other) == cutter, "picking %s by name assigns them" % other.display_name)
	_check(_buttons(panel, "Auto-assign").is_empty() and _buttons(panel, "Unassign").size() == 2, "a full woodcutter shows two Unassign buttons")

	# Hovering and clicking names.
	_test_mouse(panel, cutter, nearest)

	_test_swap_and_flames(state, system, panel, cutter)
	await process_frame

	# Unassigning.
	_buttons(panel, "Unassign")[0].pressed.emit()
	await process_frame
	_check(state.assigned_workers(cutter).size() == 1, "Unassign frees a slot")
	_check(_buttons(panel, "Auto-assign").size() == 1, "an Auto-assign button is back")

	# Demolishing the workplace frees the rest and removes it from the list.
	state.execute(DemolishBuildingCommand.new(spot))
	await process_frame
	_check(state.workplace_of(nearest) == null and state.workplace_of(other) == null, "demolishing frees every worker")
	_check(_buttons(panel, "Unassign").is_empty() and _label_texts(panel).has("No buildings with worker slots yet."), "the woodcutter is gone from the list")
	_check(_label_texts(panel).has(JobsPanel.worker_line(nearest)) and WorkerText.profession_name(nearest) == "Hauler", "the freed worker is a hauler again")

	main.queue_free()
	await process_frame
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _test_mouse(panel: JobsPanel, cutter: PlacedBuilding, worker: Worker) -> void:
	var b_hover: Array = []
	var w_hover: Array = []
	var b_click: Array = []
	var w_click: Array = []
	panel.building_hovered.connect(func(b: PlacedBuilding) -> void: b_hover.append(b))
	panel.worker_hovered.connect(func(w: Worker) -> void: w_hover.append(w))
	panel.building_clicked.connect(func(b: PlacedBuilding) -> void: b_click.append(b))
	panel.worker_clicked.connect(func(w: Worker) -> void: w_click.append(w))
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	_check(click.is_action_pressed("select_building"), "a left click matches select_building")

	var title := _find_label(panel, "%s  2/2" % cutter.display_name)
	_check(title.mouse_filter == Control.MOUSE_FILTER_STOP, "the workplace name reacts to the mouse")
	title.mouse_entered.emit()
	_check(b_hover == [cutter], "hovering a workplace name sends building_hovered with it")
	title.mouse_exited.emit()
	_check(b_hover == [cutter, null], "leaving it sends null")
	title.gui_input.emit(click)
	_check(b_click == [cutter], "clicking a workplace name sends building_clicked")

	var line := _find_label(panel, JobsPanel.worker_line(worker))
	_check(line.mouse_filter == Control.MOUSE_FILTER_STOP, "a worker line reacts to the mouse")
	line.mouse_entered.emit()
	line.mouse_exited.emit()
	_check(w_hover == [worker, null], "hovering a worker line sends worker_hovered, then null")
	line.gui_input.emit(click)
	_check(w_click == [worker], "clicking a worker line sends worker_clicked")

	var name_label := _find_label(panel, "  " + worker.display_name)
	_check(name_label.mouse_filter == Control.MOUSE_FILTER_STOP, "an assigned worker's name reacts to the mouse")
	name_label.mouse_entered.emit()
	name_label.mouse_exited.emit()
	_check(w_hover == [worker, null, worker, null], "hovering an assigned name sends worker_hovered, then null")
	name_label.gui_input.emit(click)
	_check(w_click == [worker, worker], "clicking an assigned name sends worker_clicked")

	# Clicking a name makes Main close the scroll, so open it again.
	panel.open()
	panel.finish_animation()
	# Rebuilding or hiding while hovered sends null (freed rows never send mouse_exited).
	b_hover.clear()
	w_hover.clear()
	title.mouse_entered.emit()
	line.mouse_entered.emit()
	b_hover.clear()
	w_hover.clear()
	panel.refresh()
	_check(w_hover.is_empty(), "a refresh keeps the hover on a settler's own line")
	title = _find_label(panel, "%s  2/2" % cutter.display_name)
	title.mouse_entered.emit()
	line.mouse_exited.emit()
	b_hover.clear()
	w_hover.clear()
	panel.refresh()
	_check(b_hover == [null] and w_hover.is_empty(), "a refresh while a workplace name is hovered sends null")
	title = _find_label(panel, "%s  2/2" % cutter.display_name)
	title.mouse_entered.emit()
	b_hover.clear()
	panel.toggle()
	panel.finish_animation()
	_check(not panel.visible and b_hover == [null], "hiding the panel while hovered sends null")
	panel.toggle()
	panel.finish_animation()
	_check(panel.visible, "(setup) the panel is open again")
	# Closing with the seal also sends null.
	title = _find_label(panel, "%s  2/2" % cutter.display_name)
	title.mouse_entered.emit()
	b_hover.clear()
	panel.seal_button().pressed.emit()
	panel.finish_animation()
	_check(not panel.visible and b_hover == [null], "closing with the seal while hovered sends null")
	panel.toggle()
	panel.finish_animation()
	_check(panel.visible, "(setup) the panel is open again")


## Both work at the woodcutter when this starts, and do again when it ends.
func _test_swap_and_flames(state: GameState, system: WorkerSystem, panel: JobsPanel, cutter: PlacedBuilding) -> void:
	var a := system.workers[0]
	var b := system.workers[1]
	_check(_buttons(panel, JobsPanel.SWAP_TEXT).size() == 2, "each grown settler has a Swap button")
	_buttons(panel, JobsPanel.SWAP_TEXT)[0].pressed.emit()
	var with := _buttons(panel, JobsPanel.SWAP_WITH_TEXT)
	_check(_buttons(panel, JobsPanel.SWAP_CANCEL_TEXT).size() == 1 and with.size() == 1, "after Swap: one Cancel, one Swap with")
	_check(with[0].disabled and with[0].tooltip_text == "They work in the same place.", "the same workplace is greyed out, with the reason")
	_check(_label_texts(panel).has(JobsPanel.worker_line(a) + JobsPanel.PICKED_TEXT), "the picked settler's line says so")
	_buttons(panel, JobsPanel.SWAP_CANCEL_TEXT)[0].pressed.emit()
	_check(_label_texts(panel).has(JobsPanel.worker_line(a)), "after Cancel the line is plain again")
	_check(_buttons(panel, JobsPanel.SWAP_TEXT).size() == 2, "Cancel puts the buttons back")

	state.execute(UnassignWorkerCommand.new(b))
	panel.refresh()
	_buttons(panel, JobsPanel.SWAP_TEXT)[0].pressed.emit()
	_buttons(panel, JobsPanel.SWAP_WITH_TEXT)[0].pressed.emit()
	_check(state.workplace_of(b) == cutter and state.workplace_of(a) == null, "the free settler takes the job, the other is free")
	_check(_buttons(panel, JobsPanel.SWAP_TEXT).size() == 2, "nobody stays picked after a swap")
	state.execute(AssignWorkerCommand.new(a, cutter))
	panel.refresh()

	var skill := WorkerRanking.skill_for(a, cutter)
	a.skills.passions.clear()
	b.skills.passions.clear()
	panel.refresh()
	_check(_flames(panel) == 0, "no passion, no flame")
	a.skills.passions[skill.id] = load("res://data/passions/burning.tres")
	panel.refresh()
	_check(_flames(panel) == 2, "a passion shows a flame in the Workers list and beside the workplace")
	_check(_label_texts(panel).has(skill.display_name), "the Workers list names the skill")
	a.skills.passions.clear()
	panel.refresh()


func _flames(panel: JobsPanel) -> int:
	return _all_nodes(panel.content()).filter(func(n: Node) -> bool: return n is PassionIcon).size()


func _find_label(panel: JobsPanel, text: String) -> Label:
	for node in _all_nodes(panel):
		if node is Label and (node as Label).text == text:
			return node
	return null


func _press(main: Node, action: String) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	main._unhandled_input(event)


func _all_nodes(node: Node) -> Array[Node]:
	var result: Array[Node] = []
	for child in node.get_children():
		if child.is_queued_for_deletion():
			continue
		result.append(child)
		result.append_array(_all_nodes(child))
	return result


func _label_texts(panel: JobsPanel) -> Array[String]:
	var result: Array[String] = []
	for node in _all_nodes(panel):
		if node is Label:
			result.append((node as Label).text)
	return result


func _buttons(panel: JobsPanel, text: String) -> Array[Button]:
	var result: Array[Button] = []
	for node in _all_nodes(panel):
		if node is Button and not node is OptionButton and (node as Button).text == text:
			result.append(node)
	return result


func _pickers(panel: JobsPanel) -> Array[OptionButton]:
	var result: Array[OptionButton] = []
	for node in _all_nodes(panel):
		if node is OptionButton:
			result.append(node)
	return result


func _check(condition: bool, label: String) -> void:
	print(("PASS: " if condition else "FAIL: ") + label)
	if not condition:
		_failures += 1

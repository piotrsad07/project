extends SceneTree
## Stage 13 items 12-15 in the real Main scene: best at each trade, comparing two settlers,
## "Show where" for a good and the order of workplaces in the Jobs tab. No window needed.

var _failures: int = 0


func _initialize() -> void:
	WorkerProfiles.neutral_stats = true
	var main: Main = (load("res://scenes/Main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await process_frame
	main.set_process(false)
	var state: GameState = main.game_state
	var workers: Array[Worker] = main.worker_system.workers
	for worker in workers:
		worker.skills.passions.clear()
		worker.skills.xp.clear()

	# Best at each trade.
	_check(BestAtTrade.list(workers).is_empty(), "nobody is best before anyone trains")
	var skill: SkillDef = workers[0].type.skills.skills[0]
	workers[0].skills.xp[skill.id] = skill.xp_per_level
	workers[1].skills.xp[skill.id] = skill.xp_per_level * 3
	var best := BestAtTrade.list(workers)
	_check(best.size() == 1 and best[0]["worker"] == workers[1], "the highest level is listed")
	var village: VillagePanel = main.get_node("UI/VillagePanel")
	village.open()
	village.refresh()
	var expected := "%s: %s (%d)" % [skill.display_name, workers[1].display_name, workers[1].skills.level(skill)]
	_check(village.find_children("*", "Label", true, false).any(func(n: Node) -> bool: return (n as Label).text == expected),
			"the Village scroll shows '%s'" % expected)
	village.close()

	# Comparing.
	var panel: SettlerPanel = main.get_node("UI/SettlerPanel")
	panel.show_worker(workers[0])
	panel.choose_compare(1)
	_check(main.compare_panel.is_open(), "picking a name opens the comparison")
	var texts := main.compare_panel.texts()
	_check(texts.has(workers[0].display_name) and texts.has(workers[1].display_name), "both names are on it")
	_check(texts.has(skill.display_name), "skills are listed")
	main.compare_panel.close()

	# Who holds a good.
	var good: ResourceDef = load("res://data/resources/wood.tres")
	workers[0].carried_resource = good
	workers[0].carried_amount = 1
	var resources: ResourcesPanel = main.get_node("UI/ResourcesPanel")
	resources.open()
	resources.show_where_requested.emit(good)
	_check(not resources.is_open(), "Show where closes the Resources scroll")
	_check(main.goods_highlight.shown_good() == good, "the good is highlighted")
	_check(main.goods_highlight.shown() == GoodsHolders.buildings(state, good), "its buildings are boxed")
	_check(main.goods_highlight.ring_count() == GoodsHolders.carriers(workers, good).size()
			and main.goods_highlight.ring_count() >= 1, "its carrier is ringed")
	var cancel := InputEventAction.new()
	cancel.action = &"select_cancel"
	cancel.pressed = true
	main.goods_highlight._unhandled_input(cancel)
	_check(main.goods_highlight.shown_good() == null and main.goods_highlight.ring_count() == 0, "right-click or Esc clears it")

	# Workplaces: empty, partly filled, full, paused.
	var type: BuildingDef = load("res://data/buildings/woodcutter.tres")
	var places: Array[PlacedBuilding] = []
	for i in 4:
		var spot: Vector2i = state.find_building_spot(type, Vector2i(int(state.map.width / 2.0) + 6, int(state.map.height / 2.0)))
		places.append(state.add_building(type, spot))
	places[0].work_paused = true
	for i in type.worker_slots:
		state.execute(AssignWorkerCommand.new(workers[i], places[1]))
	state.execute(AssignWorkerCommand.new(workers[type.worker_slots], places[2]))
	var order := JobsPanel.workplaces_in_order(state).filter(func(b: PlacedBuilding) -> bool: return places.has(b))
	_check(order == [places[3], places[2], places[1], places[0]], "empty first, then partly filled, full, paused")

	print("PASS" if _failures == 0 else "FAILED: %d" % _failures)
	quit(1 if _failures > 0 else 0)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		print("FAIL: " + what)

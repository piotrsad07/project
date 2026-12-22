extends SceneTree
## Picking a worker for a building: the order by skill (WorkerRanking), the drop-down's lines,
## assigning from it, and the building panel offering it.
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_worker_picker.gd

var _failures: int = 0
var _cutter: BuildingDef = load("res://data/buildings/woodcutter.tres")
var _unit: UnitDef = load("res://data/units/worker.tres")
var _terrain: TerrainCatalog = load("res://data/terrain_catalog.tres")


func _initialize() -> void:
	WorkerProfiles.neutral_stats = true   # random traits would change the numbers
	var state := GameState.new(MapData.new(40, 40))
	var system := WorkerSystem.new(state, PathfindingService.new(state, _terrain))
	var cutter := state.add_building(_cutter, Vector2i(20, 5))
	var other_cutter := state.add_building(_cutter, Vector2i(10, 5))
	var novice := system.spawn_worker_at(_unit, Vector2i(5, 20))
	var expert := system.spawn_worker_at(_unit, Vector2i(6, 20))
	var employed := system.spawn_worker_at(_unit, Vector2i(7, 20))
	var child := system.spawn_worker_at(_unit, Vector2i(8, 20))
	child.age = 5
	var skill := WorkerRanking.skill_for(expert, cutter)
	for worker: Worker in [novice, expert, employed, child]:
		worker.skills.passions.clear()
		worker.skills.xp.clear()
	expert.skills.add_xp(skill, skill.xp_per_level * 3.0)
	employed.skills.add_xp(skill, skill.xp_per_level)
	state.execute(AssignWorkerCommand.new(employed, other_cutter))

	var order := WorkerRanking.candidates(state, system.workers, cutter)
	_check(order == [expert, employed, novice], "best skill first, no children (%s)" % str(order.map(func(w: Worker) -> String: return w.display_name)))
	_check(WorkerPicker.line(state, expert, cutter) == "%s · %s 3 · free" % [expert.display_name, skill.display_name],
			"a free settler's line (%s)" % WorkerPicker.line(state, expert, cutter))
	_check(WorkerPicker.line(state, employed, cutter).ends_with("· Woodcutter"), "an employed settler shows their job")

	var burning: PassionDef = load("res://data/passions/burning.tres")
	var interested: PassionDef = load("res://data/passions/interested.tres")
	_check(burning.icon != null and interested.icon != null and burning.icon != interested.icon,
			"each passion has its own flame")
	_check(expert.skills.special_passion(skill) == null, "no passion, no flame")
	expert.skills.passions[skill.id] = burning

	var panel := BuildingPanel.new()
	root.add_child(panel)
	await process_frame
	panel.setup(state, system)
	panel.show_building(cutter)
	var picker := panel.picker()
	_check(picker != null and picker.item_count == 4, "the building panel offers the three")
	_check(picker.get_item_icon(1) == burning.icon and picker.get_item_icon(2) == null, "the flame is on the passionate one")
	_check(picker.get_item_tooltip(1).contains("Burning"), "hovering names the passion")
	var settler_panel := SettlerPanel.new()
	root.add_child(settler_panel)
	settler_panel.setup(state, system)
	settler_panel.show_worker(expert)
	var flames := settler_panel.find_children("*", "TextureRect", true, false).filter(
			func(node: Node) -> bool: return node is PassionIcon)
	_check(flames.size() == 1 and (flames[0] as PassionIcon).texture == burning.icon, "one flame on the Skills tab")
	settler_panel.queue_free()
	picker.item_selected.emit(2)
	await process_frame
	_check(state.workplace_of(employed) == cutter, "picking someone with a job moves them")
	_check(panel.picker() != null and panel.picker().item_count == 3, "the list is up to date after the pick")
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _check(condition: bool, label: String) -> void:
	print(("PASS: " if condition else "FAIL: ") + label)
	if not condition:
		_failures += 1

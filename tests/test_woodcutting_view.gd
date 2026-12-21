extends SceneTree
## Checks how woodcutting looks in the real Main scene (no window needed): a chopped tree
## disappears and a stump is drawn, the log pile is drawn as logs, the worker shows a log on
## its shoulder while carrying, the "No trees" status floats above the building, and
## selecting a woodcutter shows its work radius.
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_woodcutting_view.gd

var _failures: int = 0
var _cutter: BuildingDef = load("res://data/buildings/woodcutter.tres")
var _house: BuildingDef = load("res://data/buildings/house.tres")
var _unit: UnitDef = load("res://data/units/worker.tres")


func _initialize() -> void:
	WorkerProfiles.neutral_stats = true   # random traits would change the numbers
	var main: Node = (load("res://scenes/Main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await process_frame
	main.set_process(false)
	var state: GameState = main.get("game_state")
	var system: WorkerSystem = main.get("worker_system")
	var map_view: MapView = main.get_node("MapView")
	var buildings_view: BuildingsView = main.get_node("BuildingsView")
	var workers_view: WorkersView = main.get_node("WorkersView")
	var selector: BuildingSelector = main.get("building_selector")

	var tree: Variant = _reachable_tree(state, system, main.get("pathfinding"))
	_check(tree != null, "(setup) the map has a tree that can be reached")
	if tree == null:
		_finish(main)
		return
	var spot: Variant = state.find_building_spot(_cutter, tree as Vector2i)
	var cutter := state.add_building(_cutter, spot as Vector2i)
	_check(map_view.shows_tree(tree) and not map_view.shows_stump(tree), "the tree is drawn")

	# Selecting the woodcutter shows its work radius; deselecting hides it.
	_check(selector.select_cell(cutter.grid_position) and selector.selected() == cutter, "clicking the woodcutter selects it")
	var area := TreeService.work_area(_cutter, cutter.grid_position, cutter.rotation_degrees)
	_check(selector.radius_view().shown_tile_count() == area.size() and area.size() > 100, "its work radius is tinted (%d tiles)" % area.size())
	selector.deselect()
	_check(selector.radius_view().shown_tile_count() == 0, "deselecting hides it")
	var house_spot: Variant = state.find_building_spot(_house, cutter.grid_position + Vector2i(0, -6))
	var house := state.add_building(_house, house_spot as Vector2i)
	_check(selector.select_cell(house.grid_position) and selector.radius_view().shown_tile_count() == 0, "a house has no work radius to show")
	selector.deselect()

	# The woodcutter chops the tree.
	for agent in workers_view.agents:
		agent.set_process(false)   # walking is pretended below
	var worker := system.spawn_worker_at(_unit, cutter.entrance_cell())
	state.execute(AssignWorkerCommand.new(worker, cutter))
	var agent := _agent_of(workers_view, worker)
	agent.set_process(false)
	var found := system.workplaces.trees.find_nearest(cutter, cutter.entrance_cell())
	var target: Vector2i = found["cell"]
	_tick_until(system, worker, Worker.State.TO_TREE)
	worker.tile = worker.route[-1]
	worker.on_route_finished(system.board, main.get("pathfinding"))
	_tick_until(system, worker, Worker.State.AT_LOGS)
	_check(map_view.shows_stump(target) and not map_view.shows_tree(target), "the chopped tree is gone and a stump is drawn")
	var pile := worker.log_pile
	var pile_model := buildings_view.model_of(pile)
	_check(pile_model != null and pile_model.get_node_or_null("Log0") is MeshInstance3D \
			and (pile_model.get_node("Log0") as MeshInstance3D).mesh is CylinderMesh, "the log pile is drawn as logs (cylinders)")
	_check(not agent.is_carrying_logs() and not agent.get_node("Model/CarriedLog").visible, "no log on the shoulder before picking up")
	system.tick(0.25)
	_check(worker.carried_amount > 0 and agent.is_carrying_logs(), "(setup) it carries logs home")
	_check(agent.get_node("Model/CarriedLog").visible, "a log shows on its shoulder while carrying")
	worker.tile = worker.route[-1]
	worker.on_route_finished(system.board, main.get("pathfinding"))
	system.tick(0.25)
	_check(not agent.get_node("Model/CarriedLog").visible, "after unloading the log is gone")

	# The building's status is kept on the building (the Building panel shows it).
	cutter.set_status("No trees")
	_check(cutter.status == "No trees", "the No trees status is set on the building")
	cutter.set_status("")
	_check(cutter.status == "", "and clears when the problem is gone")
	_check_sapling_growth(state, map_view, tree as Vector2i)
	_finish(main)


## A stump turns into a sapling, the sapling grows into a tree, and that tree is chopped again:
## each time only the drawing for the tile's new kind is left.
func _check_sapling_growth(state: GameState, map_view: MapView, skip: Vector2i) -> void:
	var cell: Variant = _other_tree(state, skip)
	_check(cell != null, "(setup) the map has a second tree")
	if cell == null:
		return
	state.set_tile(cell, MapData.Tile.STUMP)
	_check(map_view.shows_stump(cell), "(setup) the tile is a stump")
	state.set_tile(cell, MapData.Tile.SAPLING)
	_check(not map_view.shows_stump(cell), "planting a sapling removes the stump")
	_check(map_view.shows_sapling(cell) and not map_view.shows_tree(cell), "a sapling is drawn, not a tree")
	_check(map_view.get_node_or_null("Sapling_%d_%d" % [cell.x, cell.y]) != null, "the sapling node is named after its tile")
	state.set_tile(cell, MapData.Tile.TREE)
	_check(not map_view.shows_sapling(cell), "a grown sapling is no longer drawn")
	_check(map_view.shows_tree(cell), "the grown tree is drawn")
	state.set_tile(cell, MapData.Tile.STUMP)
	_check(not map_view.shows_tree(cell) and map_view.shows_stump(cell), "chopping the grown tree leaves only a stump")


## Any generated tree other than `skip`.
func _other_tree(state: GameState, skip: Vector2i) -> Variant:
	for y in state.map.height:
		for x in state.map.width:
			var cell := Vector2i(x, y)
			if cell != skip and state.map.get_tile(x, y) == MapData.Tile.TREE:
				return cell
	return null


## A generated tree with grass beside it that the starting workers can walk to.
func _reachable_tree(state: GameState, system: WorkerSystem, service: PathfindingService) -> Variant:
	var start := system.workers[0].tile
	for y in state.map.height:
		for x in state.map.width:
			if state.map.get_tile(x, y) != MapData.Tile.TREE:
				continue
			if not service.find_path_next_to(start, Vector2i(x, y)).is_empty():
				return Vector2i(x, y)
	return null


func _agent_of(view: WorkersView, worker: Worker) -> WorkerAgent:
	for agent in view.agents:
		if agent.worker == worker:
			return agent
	return null


func _tick_until(system: WorkerSystem, worker: Worker, state: Worker.State) -> void:
	var passed := 0.0
	while worker.state != state and passed < 30.0:
		system.tick(0.25)
		passed += 0.25


func _finish(main: Node) -> void:
	main.queue_free()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _check(condition: bool, label: String) -> void:
	if condition:
		print("PASS: ", label)
	else:
		_failures += 1
		print("FAIL: ", label)

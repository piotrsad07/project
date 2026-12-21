extends SceneTree
## Checks the visible worker in the real Main scene, stepping time by hand:
## it stops when its job is released, returns to its tile centre first when it
## re-plans mid-walk, and recovers if it ever ends up stuck.
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_worker_agent_fixes.gd

var _failures: int = 0
var _wood: ResourceDef = load("res://data/resources/wood.tres")
var _extra_nodes: Array[Node] = []


func _initialize() -> void:
	WorkerProfiles.neutral_stats = true   # random traits would change the numbers
	await _test_agent_stops_when_job_is_released()
	await _test_replan_returns_to_tile_centre_first()
	await _test_snap_off_a_solid_tile()
	await _test_snap_when_speed_is_zero()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


class Scene:
	var main: Node
	var state: GameState
	var system: WorkerSystem
	var map_view: MapView
	var agent: WorkerAgent
	var house: PlacedBuilding
	var cutter: PlacedBuilding
	var store: PlacedBuilding


## Main scene with a house, a woodcutter holding wood and a storehouse on open grass.
func _make_scene() -> Scene:
	var scene := Scene.new()
	scene.main = (load("res://scenes/Main.tscn") as PackedScene).instantiate()
	root.add_child(scene.main)
	await process_frame
	scene.main.set_process(false)
	scene.state = scene.main.game_state
	scene.system = scene.main.worker_system
	scene.map_view = scene.main.get_node("MapView")
	for start_pile in scene.state.stockpile.piles():   # the starting pile would be hauled first
		scene.state.remove_building(start_pile)
	var spot := _find_grass_area(scene.state.map, 12, 4)
	scene.house = scene.state.add_building(load("res://data/buildings/house.tres"), spot + Vector2i(11, 3))
	scene.cutter = scene.state.add_building(load("res://data/buildings/woodcutter.tres"), spot + Vector2i(4, 0))
	scene.store = scene.state.add_building(load("res://data/buildings/storehouse.tres"), spot + Vector2i(8, 0))
	scene.cutter.storage.add_produced(_wood, 20)
	scene.agent = (scene.main.get_node("WorkersView") as WorkersView).agents[0]
	scene.agent.set_process(false)
	_extra_nodes.append(scene.main)
	return scene


func _step(scene: Scene, seconds: float) -> void:
	var left := seconds
	while left > 0.0:
		scene.system.tick(0.05)
		scene.agent.advance(0.05)
		scene.agent.worker.tile = scene.map_view.world_to_grid(scene.agent.position)
		left -= 0.05


func _wall(scene: Scene, cell: Vector2i) -> void:
	var wall := BuildingDef.new()
	wall.id = &"wall"
	scene.state.add_building(wall, cell)


func _free_scene(scene: Scene) -> void:
	scene.main.queue_free()


## Finding 1: a released job stops the visible worker.
func _test_agent_stops_when_job_is_released() -> void:
	var scene: Scene = await _make_scene()
	scene.system.plan_jobs()
	_step(scene, 1.0)
	_check(scene.agent.worker.state == Worker.State.TO_PICKUP and scene.agent.is_moving(), "the worker is walking to the pickup")
	for cell in scene.main.pathfinding.border_cells(scene.cutter):
		_wall(scene, cell)
	_check(scene.agent.worker.state == Worker.State.IDLE, "walled in: the worker's job is released")
	_check(not scene.agent.is_moving(), "and the visible worker stops walking")
	_free_scene(scene)


## Finding 4: when the route is re-planned mid-walk, the first waypoint is the worker's own tile centre.
func _test_replan_returns_to_tile_centre_first() -> void:
	var scene: Scene = await _make_scene()
	scene.system.plan_jobs()
	_step(scene, 0.8)
	var worker := scene.agent.worker
	_check(worker.state == Worker.State.TO_PICKUP and scene.agent.is_moving(), "the worker is mid-walk")
	var centre := scene.map_view.footprint_center(worker.tile, Vector2i.ONE)
	_check(not scene.agent.position.is_equal_approx(centre), "it is not exactly on a tile centre")
	# Build something on the way, a few tiles ahead, so the route is re-planned.
	var raw := (scene.main.pathfinding as PathfindingService).find_path_to_building(worker.tile, scene.cutter)
	_check(raw.size() > 4, "the way to the pickup is long enough for this test (%d tiles)" % raw.size())
	_wall(scene, raw[3])   # not raw[2]: that tile is the storehouse's entrance, which placement would refuse
	var upcoming := scene.agent.upcoming_waypoints()
	_check(not upcoming.is_empty() and upcoming[0].is_equal_approx(centre), "after re-planning it first goes back to its own tile centre")
	_free_scene(scene)


## Safety net: a worker standing on a solid tile is put on the nearest walkable tile.
func _test_snap_off_a_solid_tile() -> void:
	var scene: Scene = await _make_scene()
	var worker := scene.agent.worker
	var stuck_tile := worker.tile
	_wall(scene, stuck_tile)
	scene.agent.check_stuck()
	var service: PathfindingService = scene.main.pathfinding
	_check(service.is_walkable(worker.tile) and worker.tile != stuck_tile, "the worker was moved to a walkable tile")
	_check(scene.agent.position.is_equal_approx(scene.map_view.footprint_center(worker.tile, Vector2i.ONE)), "and stands in the middle of it")
	_free_scene(scene)


## Safety net: a unit that is supposed to move but has speed 0 is put back on a tile centre and plans again.
func _test_snap_when_speed_is_zero() -> void:
	var scene: Scene = await _make_scene()
	scene.system.plan_jobs()
	_step(scene, 1.4)
	var worker := scene.agent.worker
	_check(scene.agent.is_moving(), "the worker is walking")
	var centre_before := scene.map_view.footprint_center(worker.tile, Vector2i.ONE)
	_check(not scene.agent.position.is_equal_approx(centre_before), "it is off-centre before the safety net runs")
	worker.walker.speed_factor = func(_at: Vector2) -> float: return 0.0
	scene.agent.check_stuck()
	var centre := scene.map_view.footprint_center(worker.tile, Vector2i.ONE)
	_check(scene.agent.position.is_equal_approx(centre), "it was snapped to its tile centre")
	_check(worker.state == Worker.State.TO_PICKUP and not worker.route.is_empty(), "and it planned its route again")
	_free_scene(scene)


func _find_grass_area(map: MapData, width: int, height: int) -> Vector2i:
	for y in range(8, map.height - height - 8):
		for x in range(8, map.width - width - 8):
			var clear := true
			for dy in height:
				for dx in width:
					if map.get_tile(x + dx, y + dy) != MapData.Tile.GRASS:
						clear = false
			if clear:
				return Vector2i(x, y)
	return Vector2i(-1, -1)


func _check(condition: bool, label: String) -> void:
	print(("PASS: " if condition else "FAIL: ") + label)
	if not condition:
		_failures += 1

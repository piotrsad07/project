extends SceneTree
## A village of 100 settlers must keep running smoothly, and the shortcut that skips hopeless
## route searches must give the same answers as a full search. The time limits are generous,
## so only a real step backwards trips them.
## Run: ..\..\Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_speed.gd

const Crowd := preload("res://tests/crowded_village.gd")
const STEPS := 2400
const STEP_SECONDS := 0.05
const SLOW_MS := 30.0
const MOST_SLOW_SHARE := 0.05
const MOST_AVERAGE_MS := 20.0
const PAIRS := 400

var _failures: int = 0


func _initialize() -> void:
	seed(100)
	WorkerProfiles.neutral_stats = true
	var main: Node = (load("res://scenes/Main.tscn") as PackedScene).instantiate()
	main.process_mode = Node.PROCESS_MODE_DISABLED
	root.add_child(main)
	await process_frame
	Crowd.fill(main)
	_test_routes(main.pathfinding, main.game_state)
	_test_speed(main)
	main.free()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _check(condition: bool, message: String) -> void:
	print("%s: %s" % ["PASS" if condition else "FAIL", message])
	if not condition:
		_failures += 1


func _test_routes(service: PathfindingService, state: GameState) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var area := state.map.rect()
	var wrong := 0
	var shut := 0
	var tried := 0
	while tried < PAIRS:
		var start := Vector2i(rng.randi_range(area.position.x, area.end.x - 1), rng.randi_range(area.position.y, area.end.y - 1))
		var to := Vector2i(rng.randi_range(area.position.x, area.end.x - 1), rng.randi_range(area.position.y, area.end.y - 1))
		if not service.is_walkable(start) or not service.is_walkable(to):
			continue
		tried += 1
		var full: Array = service._grid.get_id_path(start, to)
		if full.is_empty():
			shut += 1
		if service.find_path(start, to).is_empty() != full.is_empty():
			wrong += 1
	_check(wrong == 0, "%d pairs of tiles, %d with no way: the quick answer matches the full search (%d wrong)" % [PAIRS, shut, wrong])

	# Wall a tile in, then open one side again: the joined areas follow.
	var from := service.nearest_walkable(area.position + Vector2i(Vector2(area.size) / 2.0)) as Vector2i
	var target := _open_square(service, area)
	var ring: Array[Vector2i] = []
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			if dx != 0 or dy != 0:
				ring.append(target + Vector2i(dx, dy))
	_check(not service.find_path(from, target).is_empty(), "the tile can be reached")
	_check(not service.has_path_around(from, target, ring), "walled in, it can't be")
	_check(not service.find_path(from, target).is_empty(), "with the wall gone it can again")
	var before: Dictionary = {}
	for cell in ring:
		before[cell] = state.map.get_tile(cell.x, cell.y)
		state.set_tile(cell, MapData.Tile.WATER)
	_check(service.find_path(from, target).is_empty(), "water all round shuts it off")
	state.set_tile(target + Vector2i.LEFT, before[target + Vector2i.LEFT])
	_check(not service.find_path(from, target).is_empty(), "one side drained opens it")
	for cell: Vector2i in before:
		state.set_tile(cell, before[cell])


## A walkable tile with all eight around it walkable and building-free, reachable from the middle.
func _open_square(service: PathfindingService, area: Rect2i) -> Vector2i:
	var middle := service.nearest_walkable(area.position + Vector2i(Vector2(area.size) / 2.0)) as Vector2i
	for y in range(area.position.y + 2, area.end.y - 2):
		for x in range(area.position.x + 2, area.end.x - 2):
			var open := true
			for dy in range(-2, 3):
				for dx in range(-2, 3):
					var cell := Vector2i(x + dx, y + dy)
					if not service.is_walkable(cell) or service._state.road_at(cell) != null \
							or service._state.building_at(cell) != null:
						open = false
			if open and not service.find_path(middle, Vector2i(x, y)).is_empty():
				return Vector2i(x, y)
	return middle


func _test_speed(main: Node) -> void:
	var clock: GameClock = main.game_state.clock
	var total := 0.0
	var slow := 0
	var slowest := 0.0
	for i in STEPS:
		var began := Time.get_ticks_usec()
		for step in clock.sim_steps(clock.advance(STEP_SECONDS)):
			main.simulate(step)
		var ms := (Time.get_ticks_usec() - began) / 1000.0
		total += ms
		slowest = maxf(slowest, ms)
		if ms > SLOW_MS:
			slow += 1
	print("step average %.1f ms, slowest %.0f ms, %d of %d over %.0f ms" % [total / STEPS, slowest, slow, STEPS, SLOW_MS])
	_check(total / STEPS <= MOST_AVERAGE_MS, "an average step stays under %.0f ms" % MOST_AVERAGE_MS)
	_check(slow <= STEPS * MOST_SLOW_SHARE, "no more than 1 step in 20 takes over %.0f ms" % SLOW_MS)

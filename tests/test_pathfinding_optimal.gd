extends SceneTree
## Checks that the routes PathfindingService finds are really the cheapest, by comparing
## them with a plain exhaustive search (Dijkstra) on random maps with roads.
## This matters because road weights are below 1, which can fool A*'s distance guess.
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_pathfinding_optimal.gd

var _failures: int = 0
var _wood: ResourceDef = load("res://data/resources/wood.tres")
var _road: RoadDef = load("res://data/roads/dirt_road.tres")
var _house: BuildingDef = load("res://data/buildings/house.tres")
var _terrain: TerrainCatalog = load("res://data/terrain_catalog.tres")


func _initialize() -> void:
	_test_matches_exhaustive_search()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


## 12 random 24x24 maps (trees, stone, water, houses, road lines); 15 trips each.
func _test_matches_exhaustive_search() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2024
	var trips := 0
	var worse := 0
	for map_number in 12:
		var state := _random_state(rng)
		var service := PathfindingService.new(state, _terrain)
		for trip in 15:
			var from := Vector2i(rng.randi_range(0, 23), rng.randi_range(0, 23))
			var to := Vector2i(rng.randi_range(0, 23), rng.randi_range(0, 23))
			if not service.is_walkable(from) or not service.is_walkable(to):
				continue
			var best := _cheapest_cost(service, state, from, to)
			var path := service.find_path(from, to)
			if best < 0.0:
				_check(path.is_empty(), "no route exists, and none was found")
				continue
			trips += 1
			if path.is_empty() or service.path_cost(path) > best + 0.0001:
				worse += 1
				print("  not cheapest: %s -> %s found %.4f, best %.4f" % [from, to, service.path_cost(path) if not path.is_empty() else -1.0, best])
	_check(trips >= 80, "enough trips with a route were tested (%d)" % trips)
	_check(worse == 0, "every route found is as cheap as the exhaustive search (%d worse)" % worse)


func _random_state(rng: RandomNumberGenerator) -> GameState:
	var map := MapData.new(24, 24)
	for i in 90:
		var tile: MapData.Tile = [MapData.Tile.TREE, MapData.Tile.STONE, MapData.Tile.WATER][rng.randi_range(0, 2)]
		map.set_tile(rng.randi_range(0, 23), rng.randi_range(0, 23), tile)
	var state := StateFactory.with_goods(map, {_wood: 99999})
	for i in 12:
		state.execute(PlaceBuildingCommand.new(_house, Vector2i(rng.randi_range(0, 23), rng.randi_range(0, 23))))
	for i in 5:
		var x := rng.randi_range(0, 23)
		var y := rng.randi_range(0, 23)
		var horizontal := rng.randi() % 2 == 0
		for step in rng.randi_range(6, 18):
			state.execute(PlaceRoadCommand.new(_road, Vector2i(x + step, y) if horizontal else Vector2i(x, y + step)))
	return state


## Dijkstra over the same moves: 8 directions, a diagonal needs both side tiles walkable,
## each step costs the weight of the tile entered (times sqrt 2 if diagonal). -1 if no route.
func _cheapest_cost(service: PathfindingService, state: GameState, from: Vector2i, to: Vector2i) -> float:
	var best: Dictionary[Vector2i, float] = {from: 0.0}
	var open: Array[Vector2i] = [from]
	while not open.is_empty():
		var index := 0
		for i in open.size():
			if best[open[i]] < best[open[index]]:
				index = i
		var cell := open[index]
		open.remove_at(index)
		if cell == to:
			return best[cell]
		for dy in range(-1, 2):
			for dx in range(-1, 2):
				if dx == 0 and dy == 0:
					continue
				var next := cell + Vector2i(dx, dy)
				if not state.is_on_map(next) or not service.is_walkable(next):
					continue
				if dx != 0 and dy != 0 and not (service.is_walkable(cell + Vector2i(dx, 0)) and service.is_walkable(cell + Vector2i(0, dy))):
					continue
				var cost: float = best[cell] + service.get_cost(next) * (sqrt(2.0) if dx != 0 and dy != 0 else 1.0)
				if not best.has(next) or cost < best[next] - 0.000001:
					best[next] = cost
					if not open.has(next):
						open.append(next)
	return -1.0


func _check(condition: bool, label: String) -> void:
	print(("PASS: " if condition else "FAIL: ") + label)
	if not condition:
		_failures += 1

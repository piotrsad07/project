extends SceneTree
## Checks that units really are about 12% faster on a road: the speed comes from the
## road's speed_multiplier (1.12) through PathfindingService.speed_factor and UnitMover.
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_road_speed.gd

const TILE_SIZE := 1.5
const MAP_SIZE := 40

var _failures: int = 0
var _wood: ResourceDef = load("res://data/resources/wood.tres")
var _road: RoadDef = load("res://data/roads/dirt_road.tres")
var _worker: UnitDef = load("res://data/units/worker.tres")
var _terrain: TerrainCatalog = load("res://data/terrain_catalog.tres")
var _movers: Array[UnitMover] = []


func _initialize() -> void:
	_test_road_is_about_12_percent_faster()
	_test_half_road_half_grass()
	_test_same_unit_data_drives_both()
	for mover in _movers:
		mover.free()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


## A 40x4 map. Row 1 is road from x = 2 to x = 37 (the middle 36 tiles), rows 0, 2 and 3 are grass.
func _make_service() -> PathfindingService:
	var state := StateFactory.with_goods(MapData.new(MAP_SIZE, 4), {_wood: 9999})
	for x in range(2, 38):
		state.execute(PlaceRoadCommand.new(_road, Vector2i(x, 1)))
	return PathfindingService.new(state, _terrain)


## World position of the middle of a tile (the map is centred on 0,0 like MapView does it).
func _tile_center(x: int, y: int) -> Vector3:
	return Vector3((x - MAP_SIZE / 2.0 + 0.5) * TILE_SIZE, 0.0, (y - 2.0 + 0.5) * TILE_SIZE)


func _tile_at(world: Vector3) -> Vector2i:
	return Vector2i(floori(world.x / TILE_SIZE + MAP_SIZE / 2.0), floori(world.z / TILE_SIZE + 2.0))


## A worker that walks along row `y`, from tile x_from to tile x_to, using the real speed rule.
func _make_walker(service: PathfindingService, y: int, x_from: int, x_to: int) -> UnitMover:
	var mover := UnitMover.new()
	mover.base_speed = _worker.move_speed * TILE_SIZE
	mover.speed_factor = func(world: Vector3) -> float: return service.speed_factor(_tile_at(world))
	mover.position = _tile_center(x_from, y)
	var route: Array[Vector3] = [_tile_center(x_to, y)]
	mover.follow(route)
	_movers.append(mover)
	return mover


func _seconds(mover: UnitMover) -> float:
	var seconds := 0.0
	while mover.is_moving() and seconds < 1000.0:
		mover.advance(0.005)
		seconds += 0.005
	return seconds


## Same distance (30 tiles) on grass (row 0) and on the road (row 1, tiles 4 to 34).
func _test_road_is_about_12_percent_faster() -> void:
	var service := _make_service()
	var on_grass := _seconds(_make_walker(service, 0, 4, 34))
	var on_road := _seconds(_make_walker(service, 1, 4, 34))
	var ratio := on_grass / on_road
	_check(absf(on_grass - 30.0 / _worker.move_speed) < 0.1, "on grass the worker walks at its normal speed (%.2f s)" % on_grass)
	_check(ratio > 1.11 and ratio < 1.13, "the same trip is about 12%% faster on a road (ratio %.3f)" % ratio)


## 2 tiles of grass, then 19 of road: the time is the sum of the two speeds.
func _test_half_road_half_grass() -> void:
	var service := _make_service()
	var mover := _make_walker(service, 1, 0, 21)
	var tiles_per_second := _worker.move_speed
	var expected := 2.0 / tiles_per_second + 19.0 / (tiles_per_second * 1.12)
	var actual := _seconds(mover)
	_check(absf(actual - expected) < 0.1, "grass then road takes the sum of both speeds (%.2f s, expected %.2f s)" % [actual, expected])


func _test_same_unit_data_drives_both() -> void:
	var service := _make_service()
	var grass_speed := _make_walker(service, 0, 5, 6).current_speed()
	var road_speed := _make_walker(service, 1, 5, 6).current_speed()
	_check(is_equal_approx(road_speed / grass_speed, _road.speed_multiplier), "speed ratio equals the road's speed_multiplier in the data")


func _check(condition: bool, label: String) -> void:
	print(("PASS: " if condition else "FAIL: ") + label)
	if not condition:
		_failures += 1

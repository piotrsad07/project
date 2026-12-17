extends SceneTree
## Checks that rounded corners keep to walkable tiles, using the same line check as path smoothing.
## The map is solid stone with a one-tile-wide L-shaped corridor carved out of it.
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_corner_walkability.gd

const TILE := 1.5

var _failures: int = 0
var _terrain: TerrainCatalog = load("res://data/terrain_catalog.tres")
var _worker: UnitDef = load("res://data/units/worker.tres")
var _service: PathfindingService
var _movers: Array[UnitMover] = []


func _initialize() -> void:
	_service = _make_corridor_service()
	_test_corner_is_rounded_inside_the_corridor()
	_test_wider_cut_is_still_inside_the_corridor()
	_test_cut_through_a_solid_tile_is_refused()
	_test_why_the_wide_corner_is_refused()
	_test_corner_radius_from_unit_data()
	for mover in _movers:
		mover.free()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


## 12x12 stone. Corridor: row 1 from x = 1 to 8, then column 8 from y = 1 to 8.
func _make_corridor_service() -> PathfindingService:
	var map := MapData.new(12, 12)
	for y in 12:
		for x in 12:
			map.set_tile(x, y, MapData.Tile.STONE)
	for x in range(1, 9):
		map.set_tile(x, 1, MapData.Tile.GRASS)
	for y in range(1, 9):
		map.set_tile(8, y, MapData.Tile.GRASS)
	return PathfindingService.new(GameState.new(map), _terrain)


func _centre(x: int, y: int) -> Vector3:
	return Vector3((x + 0.5) * TILE, 0.0, (y + 0.5) * TILE)


func _tile_of(world: Vector3) -> Vector2i:
	return Vector2i(floori(world.x / TILE), floori(world.z / TILE))


## A mover whose corner check is the same line check path smoothing uses.
func _make_mover(radius_in_tiles: float, use_check: bool = true) -> UnitMover:
	var mover := UnitMover.new()
	mover.base_speed = _worker.move_speed * TILE
	mover.corner_radius = radius_in_tiles * TILE
	if use_check:
		mover.corner_check = func(from: Vector3, to: Vector3) -> bool:
			return PathSmoother.is_line_clear(Vector2(from.x, from.z) / TILE, Vector2(to.x, to.z) / TILE, _service)
	else:
		mover.corner_check = func(_from: Vector3, _to: Vector3) -> bool: return true
	mover.position = _centre(1, 1)
	_movers.append(mover)
	return mover


## Walks the corridor route. Returns how close it got to the corner (in tiles), and whether
## every position it passed through was on a walkable tile.
func _walk(mover: UnitMover) -> Dictionary:
	mover.follow([_centre(8, 1), _centre(8, 8)] as Array[Vector3])
	var closest := INF
	var always_walkable := true
	var guard := 0
	while mover.is_moving() and guard < 20000:
		mover.advance(0.005)
		guard += 1
		closest = minf(closest, mover.position.distance_to(_centre(8, 1)) / TILE)
		if not _service.is_walkable(_tile_of(mover.position)):
			always_walkable = false
	return {"closest": closest, "walkable": always_walkable}


func _test_corner_is_rounded_inside_the_corridor() -> void:
	var mover := _make_mover(0.35)
	var walked := _walk(mover)
	_check((walked["closest"] as float) > 0.05, "the corner is cut (closest %.2f tiles)" % walked["closest"])
	_check(walked["walkable"] as bool, "and every position is on a walkable tile")
	_check(mover.position.is_equal_approx(_centre(8, 8)), "the unit ends exactly on the last waypoint's tile centre")


func _test_wider_cut_is_still_inside_the_corridor() -> void:
	var mover := _make_mover(0.9)
	var walked := _walk(mover)
	_check((walked["closest"] as float) > 0.1, "a 0.9 tile radius also cuts the corner (closest %.2f tiles)" % walked["closest"])
	_check(walked["walkable"] as bool, "and still never leaves the corridor")


## With a radius of 1.2 tiles the cut line would cross the stone tile at (7, 2): not rounded.
func _test_cut_through_a_solid_tile_is_refused() -> void:
	var mover := _make_mover(1.2)
	var walked := _walk(mover)
	_check((walked["closest"] as float) < 0.01, "a corner next to a solid tile is not rounded: it goes through the corner exactly (%.3f)" % walked["closest"])
	_check(walked["walkable"] as bool, "and stays in the corridor")
	_check(mover.position.is_equal_approx(_centre(8, 8)), "and ends on the last waypoint")


## Why the 1.2 tile corner is refused: the straight cut across it really does cross stone.
## (The curve itself bows toward the corner and might survive, so the check is cautious on purpose.)
func _test_why_the_wide_corner_is_refused() -> void:
	var cut_start := Vector2(8.5 - 1.2, 1.5)
	var cut_end := Vector2(8.5, 1.5 + 1.2)
	_check(not PathSmoother.is_line_clear(cut_start, cut_end, _service), "(control) the straight cut for a 1.2 tile radius crosses a stone tile")
	var small_start := Vector2(8.5 - 0.35, 1.5)
	var small_end := Vector2(8.5, 1.5 + 0.35)
	_check(PathSmoother.is_line_clear(small_start, small_end, _service), "(control) the cut for a 0.35 tile radius stays in the corner tile")


func _test_corner_radius_from_unit_data() -> void:
	var walked := _walk(_make_mover(_worker.corner_radius))
	_check((walked["closest"] as float) > 0.05 and (walked["walkable"] as bool), "the worker's own corner radius (%.2f tiles) rounds the corner and stays walkable" % _worker.corner_radius)


func _check(condition: bool, label: String) -> void:
	print(("PASS: " if condition else "FAIL: ") + label)
	if not condition:
		_failures += 1

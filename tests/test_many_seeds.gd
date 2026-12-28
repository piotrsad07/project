extends SceneTree
## A new game really started on 500 map seeds (each start from the New game screen in turn):
## nobody is shut in, every house can be reached, and there are trees and berries to walk to.
## Slow, so it runs with the night tests. SEEDS=20 runs fewer.
## Run: bash .claude/scripts/godot_locked.sh --headless -s res://tests/test_many_seeds.gd

const SEEDS := 500
const MIN_OPEN_TILES := 200
const SIDES: Array[Vector2i] = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]

var _settings: MapSettings = load("res://data/default_map_settings.tres")
var _starts: StartCatalog = load("res://data/start_catalog.tres")
var _rules: GameRulesDef = load("res://data/game_rules.tres")
var _clock: GameClockDef = load("res://data/game_clock.tres")
var _terrain: TerrainCatalog = load("res://data/terrain_catalog.tres")


func _initialize() -> void:
	var count := int(OS.get_environment("SEEDS")) if OS.has_environment("SEEDS") else SEEDS
	var bad: Array[String] = []
	for seed_value in count:
		var start: StartSettings = _starts.starts[seed_value % _starts.starts.size()]
		var problem := _problem(seed_value, start)
		if problem != "":
			bad.append("seed %d (%s): %s" % [seed_value, start.resource_path.get_file(), problem])
	for line in bad.slice(0, 20):
		print("FAIL: " + line)
	print("ALL TESTS PASSED (%d seeds)" % count if bad.is_empty() else "%d SEEDS FAILED of %d" % [bad.size(), count])
	quit(1 if not bad.is_empty() else 0)


## "" if a new game on this seed is fine, else what is wrong with it.
func _problem(seed_value: int, start: StartSettings) -> String:
	seed(seed_value)
	var settings := _settings.duplicate() as MapSettings
	settings.map_seed = seed_value
	var state := GameState.new(MapGenerator.generate(settings))
	state.map_settings = settings
	state.rules = _rules
	state.clock = GameClock.new(_clock)
	var pathfinding := PathfindingService.new(state, _terrain)
	var system := WorkerSystem.new(state, pathfinding)
	StartSetup.place(state, system, pathfinding, start)
	var piles := state.buildings.filter(func(b: PlacedBuilding) -> bool: return b.type == start.starting_pile)
	if piles.is_empty():
		return "no starting pile"
	var door: Vector2i = (piles[0] as PlacedBuilding).entrance_cell()
	var open := StartSetup._open_tiles(pathfinding, door, [])
	if open.size() < MIN_OPEN_TILES:
		return "only %d tiles can be walked from the pile" % open.size()
	if system.workers.is_empty():
		return "no settlers"
	for worker in system.workers:
		if not open.has(worker.tile):
			return "%s is shut in at %s" % [worker.display_name, worker.tile]
	for building in state.buildings:
		if not open.has(building.entrance_cell()):
			return "the door of %s at %s cannot be reached" % [building.type.id, building.grid_position]
	for tile: MapData.Tile in [MapData.Tile.TREE, MapData.Tile.BERRY_BUSH]:
		if not _next_to(state.map, open, tile):
			return "no %s can be walked to" % MapData.Tile.keys()[tile]
	return ""


func _next_to(map: MapData, open: Dictionary, tile: MapData.Tile) -> bool:
	for cell: Vector2i in open:
		for side in SIDES:
			var next := cell + side
			if map.in_bounds(next.x, next.y) and map.get_tile(next.x, next.y) == tile:
				return true
	return false

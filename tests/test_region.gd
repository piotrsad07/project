extends SceneTree
## The world around the village (RegionSystem) and its rivers: neighbours, traders, people who
## go elsewhere, leaving, the rival hamlet, bandits and saving.
## Run from the project folder:
##   bash .claude/scripts/godot_locked.sh --headless -s res://tests/test_region.gd

var _failures: int = 0
var _house: BuildingDef = load("res://data/buildings/house.tres")
var _unit: UnitDef = load("res://data/units/worker.tres")
var _terrain: TerrainCatalog = load("res://data/terrain_catalog.tres")


class World:
	extends RefCounted
	var state: GameState
	var system: WorkerSystem
	var stories: LifeStories
	var region: RegionSystem


func _initialize() -> void:
	WorkerProfiles.neutral_stats = true
	_test_rivers()
	_test_founding_and_saving()
	_test_seasons()
	_test_traders()
	_test_people()
	_test_hamlet()
	_test_paths()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _world() -> World:
	var world := World.new()
	var settings := load("res://data/default_map_settings.tres").duplicate() as MapSettings
	world.state = GameState.new(MapGenerator.generate(settings))
	world.state.rules = load("res://data/game_rules.tres")
	world.state.map_settings = settings
	world.system = WorkerSystem.new(world.state, PathfindingService.new(world.state, _terrain))
	world.stories = LifeStories.new(world.state, world.system, null, _unit)
	world.region = world.stories.region
	world.region.rng.seed = 7
	return world


func _spawn(world: World) -> Worker:
	var worker := world.system.spawn_worker_at(_unit, world.state.map.rect().get_center())
	worker.age = 30
	return worker


func _test_rivers() -> void:
	var settings := load("res://data/default_map_settings.tres").duplicate() as MapSettings
	var home := MapGenerator.generate(settings)
	_check(home.count(MapData.Tile.WATER) > 0 and home.count(MapData.Tile.FORD) > 0, "the start map has a river with fords")
	_check(_terrain.find(MapData.Tile.FORD).walkable and not _terrain.find(MapData.Tile.WATER).walkable, "fords are walkable, water is not")
	var preview := MapGenerator.preview(settings)
	_check(preview.count(MapData.Tile.FORD) > 0, "the world map draws the same crossings")


func _test_founding_and_saving() -> void:
	var world := _world()
	var region := world.state.region
	_check(region.places.size() == 4 and region.traders.size() == 3, "neighbours and traders are there from the start")
	_check(region.places.all(func(p: RegionPlace) -> bool: return p.days_away() >= 2), "neighbours are days away")
	_check(_world().state.region.places[0].name == region.places[0].name, "the same seed gives the same neighbours")
	_check(world.state.region.place_in_cell(region.places[0].cell) == region.places[0], "a village holds its cell")
	region.miserable[3] = 2
	region.claim_centre = Vector2i(5, 6)
	region.claim_radius = 4
	var copy := RegionState.new()
	copy.read(JSON.parse_string(JSON.stringify(region.to_dictionary())))
	_check(copy.places.size() == 4 and copy.places[1].cell == region.places[1].cell and copy.miserable[3] == 2
			and copy.claims(Vector2i(6, 6)), "the region survives saving")


func _test_seasons() -> void:
	var world := _world()
	var before: Array = world.state.region.places.map(func(p: RegionPlace) -> int: return p.people)
	world.region.def = world.region.def.duplicate()
	world.region.def.raid_chance = 1.0
	for _season in 40:
		world.region._season_step()
	var after: Array = world.state.region.places.slice(0, 4).map(func(p: RegionPlace) -> int: return p.people)
	_check(before != after, "villages grow and shrink")
	_check(world.state.region.news.any(func(n: Dictionary) -> bool: return n["kind"] == "raid"), "bandits rob neighbours")
	var place := world.state.region.places[0]
	place.people = 1
	place.died = 0
	world.region._raid(place)
	_check(not place.alive(), "a village can die out")


func _test_traders() -> void:
	var world := _world()
	var day: int = world.state.rules.market.every_days
	_check(not world.region.trader_for(day).is_empty() and world.region.trader_for(day + 1).is_empty(), "a trader is due on market days")
	_check(world.region.next_stop(world.state.region.traders[0]) != null, "a trader knows where they sell next")


func _test_people() -> void:
	var world := _world()
	var person := _spawn(world)
	var people_before := _total_people(world)
	world.region._on_stranger_left(person, true)
	_check(_total_people(world) == people_before + 1, "a turned away stranger moves to a neighbour")
	var sad := _spawn(world)
	world.state.clock.total_hours = 24.0 * 20
	world.state.region.miserable[sad.settler_id] = world.region.def.leave_days
	world.region._maybe_leave()
	_check(not world.system.workers.has(sad) and world.system.family.is_away(sad.settler_id), "a miserable settler leaves, alive")
	_check(world.state.region.people.any(func(p: Dictionary) -> bool: return p["kind"] == "left"), "and is remembered")


func _total_people(world: World) -> int:
	var sum := 0
	for place in world.state.region.places:
		sum += place.people
	return sum


func _test_hamlet() -> void:
	var world := _world()
	world.region.def = world.region.def.duplicate()
	world.region.def.hamlet_chance = 1.0
	world.state.clock.total_hours = 24.0 * 30
	world.region._maybe_hamlet()
	var region := world.state.region
	_check(region.claim_radius > 0, "a rival family settles")
	_check(not world.state.is_tile_buildable(region.claim_centre), "their land can't be built on")
	var hamlet: RegionPlace = region.places.back()
	world.region._die(hamlet)
	_check(region.claim_radius == 0, "the forest is free again when they are gone")


func _test_paths() -> void:
	var world := _world()
	RegionPaths.lay(world.state, world.state.map.rect())
	var tracks := world.state.road_cells()
	_check(tracks.size() > 40 and tracks.all(func(cell: Vector2i) -> bool: return world.state.road_at(cell).id == &"track"),
			"the paths on the world map are real tracks on your land")
	var before := tracks.size()
	world.state.merge_cell(Vector2i(1, 0))
	_check(world.state.road_cells().size() > before, "merged land gets its stretch of path")


func _check(condition: bool, label: String) -> void:
	print(("PASS: " if condition else "FAIL: ") + label)
	if not condition:
		_failures += 1

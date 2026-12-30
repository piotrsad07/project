extends SceneTree
## The living world (NatureSystem, ExpeditionSystem): herds, returning forest, regional
## disasters, plague, ruins, expeditions, turning travellers away and saving.
## Run from the project folder:
##   bash .claude/scripts/godot_locked.sh --headless -s res://tests/test_living_world.gd

var _failures: int = 0
var _unit: UnitDef = load("res://data/units/worker.tres")
var _terrain: TerrainCatalog = load("res://data/terrain_catalog.tres")
var _wood: ResourceDef = load("res://data/resources/wood.tres")
var _food: ResourceDef = load("res://data/resources/food.tres")


class World:
	extends RefCounted
	var state: GameState
	var system: WorkerSystem
	var stories: LifeStories


func _initialize() -> void:
	WorkerProfiles.neutral_stats = true
	_test_herds()
	_test_forest()
	_test_plague()
	_test_expedition()
	_test_ruins()
	await process_frame
	await _test_scroll()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _world() -> World:
	var world := World.new()
	var settings := load("res://data/default_map_settings.tres").duplicate() as MapSettings
	var map := MapData.new(40, 40)
	world.state = GameState.new(map)
	world.state.rules = load("res://data/game_rules.tres")
	world.state.clock = GameClock.new(load("res://data/game_clock.tres"))
	world.state.map_settings = settings
	world.system = WorkerSystem.new(world.state, PathfindingService.new(world.state, _terrain))
	world.stories = LifeStories.new(world.state, world.system, null, _unit)
	world.stories.nature.rng.seed = 3
	world.stories.expeditions.rng.seed = 3
	return world


func _spawn(world: World, count: int) -> Array[Worker]:
	var result: Array[Worker] = []
	for i in count:
		var worker := world.system.spawn_worker_at(_unit, Vector2i(20 + i * 2, 20))
		worker.age = 30
		result.append(worker)
	return result


func _test_herds() -> void:
	var world := _world()
	var nature := world.stories.nature
	Wildlife.populate(world.state, 8, nature.rng)
	for i in 8:
		Wildlife.hunt(world.state, Vector2i(20, 20), 100)
	_check(world.state.nature.hunted == 8.0, "hunting is counted")
	world.state.nature.hunted = 20.0
	nature.on_new_day()
	_check(world.state.nature.herds_away() and world.state.life.animals.is_empty(), "overhunted herds leave")
	world.state.clock.total_hours += (nature.def.herds_away_days + 1) * 24.0
	nature.on_new_day()
	_check(not world.state.nature.herds_away() and not world.state.life.animals.is_empty(), "and come back")


func _test_forest() -> void:
	var world := _world()
	var field := Vector2i(10, 10)
	world.state.map.set_tile(12, 10, MapData.Tile.TREE)
	world.state.nature.fallow[field] = world.state.clock.day()
	world.stories.nature.on_new_day()
	_check(world.state.map.get_tile(10, 10) == MapData.Tile.GRASS, "a fresh old field stays bare")
	world.state.clock.total_hours += world.stories.nature.def.fallow_days * 24.0
	world.stories.nature.on_new_day()
	_check(world.state.map.get_tile(10, 10) == MapData.Tile.SAPLING, "later a sapling grows there")


func _test_plague() -> void:
	var world := _world()
	var nature := world.stories.nature
	var state := world.state
	var before: int = state.region.places.reduce(func(sum: int, p: RegionPlace) -> int: return sum + p.people, 0)
	nature.start_plague()
	for day in 40:
		state.clock.total_hours += 24.0
		state.nature.travellers_closed = true
		nature.on_new_day()
	var after: int = state.region.places.reduce(func(sum: int, p: RegionPlace) -> int: return sum + p.people, 0)
	_check(after < before and state.nature.plague_route.is_empty(), "plague passes through the villages")
	_check(state.nature.plague_days == 0, "closed gates keep it out")
	_check(state.execute(SetTravellersCommand.new(false)) and not state.execute(SetTravellersCommand.new(false)),
			"the gates open once")


func _test_expedition() -> void:
	var world := _world()
	var state := world.state
	var workers := _spawn(world, 3)
	var cell := Vector2i(30, 30)
	state.set_tile(cell, MapData.Tile.RUIN)
	var ids := [workers[0].settler_id, workers[1].settler_id]
	_check(not state.execute(SendExpeditionCommand.new(world.stories, ids, cell)), "no food, no expedition")
	state.stockpile.add_near({_food: 20}, Vector2i(20, 22))
	state.add_pile(state.rules.pile_type, Vector2i(20, 24), 0, {_food: 20})
	_check(not state.execute(SendExpeditionCommand.new(world.stories,
			[workers[0].settler_id, workers[1].settler_id, workers[2].settler_id], cell)), "somebody stays home")
	world.stories.expeditions.def.risk_base = 0.0
	_check(state.execute(SendExpeditionCommand.new(world.stories, ids, cell)), "they set off")
	_check(world.system.workers.size() == 1, "and are away")
	_check(not world.stories.expeditions.is_target(cell), "no second party")
	var data := SaveStoriesSerializer.write(world.stories, state)
	_check(data["parties"].size() == 1 and data["parties"][0]["members"].size() == 2, "a party is saved")
	state.clock.total_hours += 100.0
	state.clock.hour_changed.emit(0)
	_check(world.system.workers.size() == 3, "they come home")
	_check(state.map.get_tile(cell.x, cell.y) == MapData.Tile.GRASS, "the ruin is searched")
	world.stories.expeditions.def.risk_base = 0.05

	var place: RegionPlace = state.region.places[0]
	_check(not world.stories.expeditions.is_target(place.cell, place.id), "a living village is not searched")
	place.people = 0
	place.died = 1
	_check(world.stories.expeditions.is_target(place.cell, place.id), "a dead one is")


func _test_ruins() -> void:
	var world := _world()
	var state := world.state
	var house: BuildingDef = load("res://data/buildings/house.tres")
	state.burnt.append({"type": house, "position": Vector2i(8, 8), "rotation": 0, "day": state.clock.day()})
	state.clock.total_hours += world.stories.nature.def.ruin_after_days * 24.0
	world.stories.nature.on_new_day()
	_check(state.burnt.is_empty() and state.map.get_tile(8, 8) == MapData.Tile.RUIN, "a burnt house becomes a ruin")
	_check(state.nature.own_ruins[Vector2i(8, 8)].has(String(_wood.id)), "with some of its wood")
	var copy := NatureState.new()
	copy.read(JSON.parse_string(JSON.stringify(state.nature.to_dictionary())))
	_check(copy.own_ruins.has(Vector2i(8, 8)), "and that is saved")


func _test_scroll() -> void:
	var world := _world()
	var workers := _spawn(world, 2)
	world.state.add_pile(world.state.rules.pile_type, Vector2i(20, 24), 0, {_food: 20})
	world.state.set_tile(Vector2i(30, 30), MapData.Tile.RUIN)
	var scroll: ExpeditionScroll = (load("res://ui/ExpeditionScroll.tscn") as PackedScene).instantiate()
	root.add_child(scroll)
	await process_frame
	scroll.setup(world.stories.expeditions)
	_check(scroll.show_target(Vector2i(30, 30)), "the scroll opens for a ruin")
	_check(scroll.send_button().disabled, "nobody picked yet")
	scroll.box_for(workers[0].settler_id).button_pressed = true
	_check(not scroll.send_button().disabled, "one picked: ready to set off")


func _check(condition: bool, what: String) -> void:
	if not condition:
		_failures += 1
		printerr("FAIL: ", what)

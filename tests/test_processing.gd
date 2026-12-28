extends SceneTree
## Processing buildings (a recipe on BuildingDef.production: inputs in, output out): the sawmill
## definition, a cycle using its inputs, missing inputs, output full, haulers bringing inputs and
## taking the output, Craftsmanship speeding it up and training, save and load, and the mine
## shaft's miners now training Mining through the same production code.
## Run from the project folder:
##   bash .claude/scripts/godot_locked.sh --headless -s res://tests/test_processing.gd

var _failures: int = 0
var _wood: ResourceDef = load("res://data/resources/wood.tres")
var _plank: ResourceDef = load("res://data/resources/plank.tres")
var _sawmill: BuildingDef = load("res://data/buildings/sawmill.tres")
var _storehouse: BuildingDef = load("res://data/buildings/storehouse.tres")
var _unit: UnitDef = load("res://data/units/worker.tres")
var _terrain: TerrainCatalog = load("res://data/terrain_catalog.tres")
var _skills: SkillCatalog = load("res://data/skill_catalog.tres")
var _professions: ProfessionCatalog = load("res://data/profession_catalog.tres")
var _buildings: BuildingCatalog = load("res://data/building_catalog.tres")
var _resources: ResourceCatalog = load("res://data/resource_catalog.tres")


func _initialize() -> void:
	WorkerProfiles.neutral_stats = true
	_test_definitions()
	_test_cycle_uses_inputs()
	_test_missing_inputs()
	_test_output_full()
	_test_input_jobs()
	_test_hauling_round_trip()
	_test_skill_speed()
	_test_save_and_load()
	_test_two_inputs()
	_test_charcoal_for_coal()
	_test_bread_is_eaten()
	_test_miner_trains_mining()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


## One world: a 30x20 grass map, its systems, a sawmill at (10, 2) and a sawyer at its door.
class World:
	var state: GameState
	var system: WorkerSystem
	var mill: PlacedBuilding
	var sawyer: Worker


func _make_world(assign: bool = true) -> World:
	var world := World.new()
	world.state = GameState.new(MapData.new(30, 20))
	world.system = WorkerSystem.new(world.state, PathfindingService.new(world.state, _terrain))
	world.mill = world.state.add_building(_sawmill, Vector2i(10, 2))
	world.sawyer = world.system.spawn_worker_at(_unit, world.mill.entrance_cell())
	if assign:
		world.state.execute(AssignWorkerCommand.new(world.sawyer, world.mill))
	return world


func _test_definitions() -> void:
	_check_processing_def(_sawmill, &"sawyer", {_wood: 2}, _plank, 40, 0)
	_check_processing_def(_def("mill"), &"miller", {_res("wheat"): 1}, _res("flour"), 40, 20)
	_check_processing_def(_def("bakery"), &"baker", {_res("flour"): 2}, _res("bread"), 40, 20)
	_check_processing_def(_def("brickworks"), &"brickmaker", {_res("clay"): 2, _res("coal"): 1}, _res("brick"), 40, 20)
	_check_processing_def(_def("glassworks"), &"glassmaker", {_res("sand"): 2, _res("coal"): 1}, _res("glass"), 40, 20)
	_check_processing_def(_def("stonemason_yard"), &"stonemason", {_res("stone"): 2}, _res("cut_stone"), 40, 20)
	_check_processing_def(_def("charcoal_kiln"), &"charcoal_burner", {_wood: 2}, _res("charcoal"), 40, 0)
	_check_processing_def(_def("weaver"), &"weaver", {_res("wool"): 2}, _res("cloth"), 30, 10, 1, 20.0)
	_check_processing_def(_def("tailor"), &"tailor", {_res("cloth"): 2}, _res("clothes"), 30, 10, 1, 30.0)
	_check_processing_def(_def("brewery"), &"brewer", {_res("wheat"): 2}, _res("ale"), 40, 20, 2, 15.0)
	_check_processing_def(_def("salt_pan"), &"salter", {_wood: 1}, _res("salt"), 30, 10, 1, 15.0)
	_check(_res("bread").food_value > 0.0, "bread is food")
	_check(_skills.find(&"craftsmanship").category == SkillDef.Category.JOB, "Craftsmanship is a job skill")


func _def(building_id: String) -> BuildingDef:
	return load("res://data/buildings/%s.tres" % building_id)


func _res(resource_id: String) -> ResourceDef:
	return load("res://data/resources/%s.tres" % resource_id)


## The shared checks for one processing building: catalogs, cost, size, slots, recipe, storage,
## profession training Craftsmanship, the storehouse storing the output, the output's icon.
func _check_processing_def(def: BuildingDef, profession_id: StringName, inputs: Dictionary, output: ResourceDef, wood: int, stone: int, slots: int = 2, seconds: float = 10.0) -> void:
	var title := def.display_name
	_check(def in _buildings.buildings and output in _resources.resources, "%s and its output are in the catalogs" % title)
	_check(def.cost.get(_wood, 0) == wood and def.cost.get(load("res://data/resources/stone.tres"), 0) == stone, "%s costs %d wood and %d stone" % [title, wood, stone])
	_check(def.footprint == Vector2i(2, 2) and def.worker_slots == slots and def.build_category != null, "%s is 2x2 with %d slot(s), in the build menu" % [title, slots])
	_check(def.output == output and def.production.amount == 1 and def.production.interval_seconds == seconds, "%s makes 1 %s every %d s" % [title, output.display_name, int(seconds)])
	_check(def.production.inputs == inputs, "%s uses %s" % [title, inputs])
	for resource: ResourceDef in inputs:
		_check(def.storage.get(resource, 0) >= inputs[resource], "%s has room for its %s" % [title, resource.display_name])
	_check(def.storage.get(output, 0) >= def.production.amount, "%s has room for its output" % title)
	_check(def.required_profession != null and def.required_profession.id == profession_id and def.required_profession in _professions.professions, "%s needs a %s (in the catalog)" % [title, profession_id])
	_check(_skills.for_profession(def.required_profession) == _skills.find(&"craftsmanship"), "%s trains Craftsmanship" % profession_id)
	_check(_storehouse.storage.get(output, 0) > 0 and output.icon != null, "the storehouse stores %s and it has an icon" % output.display_name)


func _test_cycle_uses_inputs() -> void:
	var world := _make_world()
	world.mill.storage.deposit(_wood, 4)
	world.system.tick(0.6)
	world.system.tick(10.0)
	_check(world.mill.storage.get_amount(_plank) == 1 and world.mill.storage.get_amount(_wood) == 2, "one cycle turns 2 wood into 1 plank")
	world.system.tick(10.0)
	_check(world.mill.storage.get_amount(_plank) == 2 and world.mill.storage.get_amount(_wood) == 0, "a second cycle uses the last 2 wood")
	world.system.tick(10.0)
	_check(world.mill.storage.get_amount(_plank) == 2 and world.mill.status == "Needs wood", "with no wood left it stops and says Needs wood")


func _test_missing_inputs() -> void:
	var world := _make_world()
	world.mill.storage.deposit(_wood, 1)
	world.system.tick(0.6)
	world.system.tick(30.0)
	var craft := _skills.find(&"craftsmanship")
	_check(world.mill.storage.get_amount(_plank) == 0 and world.mill.storage.get_amount(_wood) == 1, "1 wood is not enough: nothing is made or used")
	_check(world.mill.status == "Needs wood", "the status says Needs wood")
	_check(world.sawyer.skills.xp_of(craft) == 0.0, "waiting for wood trains nothing")
	var empty := _make_world(false)
	empty.system.tick(1.0)
	_check(empty.mill.status == "", "a sawmill with nobody assigned shows no status")


func _test_output_full() -> void:
	var world := _make_world()
	world.mill.storage.deposit(_wood, 4)
	world.mill.storage.deposit(_plank, 20)
	world.system.tick(0.6)
	world.system.tick(20.0)
	_check(world.mill.storage.get_amount(_wood) == 4 and world.mill.status == "Output full", "full of planks: no wood used, status Output full")
	world.mill.storage.remove_available(_plank, 5)
	world.system.tick(10.0)
	_check(world.mill.storage.get_amount(_plank) == 16 and world.mill.status == "", "with room again it goes on (and saved up no extra cycles)")


func _test_input_jobs() -> void:
	var world := _make_world(false)
	var store := world.state.add_building(_storehouse, Vector2i(2, 2))
	store.storage.deposit(_wood, 30)
	world.system.plan_jobs()
	_check(_jobs(world.system, store, world.mill, _wood) == 0, "an unstaffed sawmill asks for no wood")
	world.state.execute(AssignWorkerCommand.new(world.sawyer, world.mill))
	world.system.plan_jobs()
	_check(_jobs(world.system, store, world.mill, _wood) == 20, "a staffed sawmill asks for wood up to its room (20)")
	world.mill.storage.deposit(_plank, 10)
	world.system.plan_jobs()
	_check(_jobs(world.system, world.mill, store, _plank) == 10, "10 planks are posted to go to the storehouse")


## Goods in open jobs from `source` to `target`.
func _jobs(system: WorkerSystem, source: PlacedBuilding, target: PlacedBuilding, resource: ResourceDef) -> int:
	var total := 0
	for job in system.board.open_jobs():
		if job.source == source and job.target == target and job.resource == resource:
			total += job.amount
	return total


func _test_hauling_round_trip() -> void:
	var world := _make_world()
	var store := world.state.add_building(_storehouse, Vector2i(2, 2))
	store.storage.deposit(_wood, 20)
	world.system.spawn_worker_at(_unit, store.entrance_cell())   # a free worker hauls
	for i in 3000:
		world.system.tick(0.1)
		world.system.move_workers(0.1)
	_check(store.storage.get_amount(_wood) == 0, "haulers took all the wood to the sawmill")
	_check(store.storage.get_amount(_plank) == 10, "and brought the 10 planks back to the storehouse")


func _test_skill_speed() -> void:
	var craft := _skills.find(&"craftsmanship")
	var novice := _make_world()
	var master := _make_world()
	master.sawyer.skills.xp[craft.id] = craft.xp_per_level * 100.0
	for world: World in [novice, master]:
		world.mill.storage.deposit(_wood, 4)
		world.system.tick(0.6)
		world.system.tick(7.0)
	_check(novice.mill.storage.get_amount(_plank) == 0, "a level 0 sawyer needs the full 10 s")
	_check(master.mill.storage.get_amount(_plank) == 1, "a level 100 sawyer (+50%) finishes in under 7.6 s")
	_check(novice.sawyer.skills.xp_of(craft) > 7.0, "sawing trains Craftsmanship")


func _test_save_and_load() -> void:
	var ctx := SaveContext.new()
	ctx.building_catalog = _buildings
	ctx.resource_catalog = _resources
	var world := _make_world()
	world.mill.storage.deposit(_wood, 6)
	world.mill.storage.deposit(_plank, 3)
	var data := SaveBuildingSerializer.write(world.state, world.system)
	var loaded := GameState.new(MapData.new(30, 20))
	var system := WorkerSystem.new(loaded, PathfindingService.new(loaded, _terrain))
	var mill: PlacedBuilding = SaveBuildingSerializer.apply(data, loaded, ctx)[0]
	_check(mill.type == _sawmill and mill.storage.get_amount(_wood) == 6 and mill.storage.get_amount(_plank) == 3, "a saved sawmill keeps its wood and planks")
	var sawyer := system.spawn_worker_at(_unit, mill.entrance_cell())
	loaded.execute(AssignWorkerCommand.new(sawyer, mill))
	system.tick(0.6)
	system.tick(10.0)
	_check(mill.storage.get_amount(_plank) == 4 and mill.storage.get_amount(_wood) == 4, "and it goes on working after loading")


func _test_two_inputs() -> void:
	var state := GameState.new(MapData.new(30, 20))
	var system := WorkerSystem.new(state, PathfindingService.new(state, _terrain))
	var works := state.add_building(_def("brickworks"), Vector2i(10, 2))
	var worker := system.spawn_worker_at(_unit, works.entrance_cell())
	state.execute(AssignWorkerCommand.new(worker, works))
	works.storage.deposit(_res("clay"), 4)
	system.tick(0.6)
	system.tick(10.0)
	_check(works.storage.get_amount(_res("brick")) == 0 and works.status == "Needs coal", "clay without coal: no bricks, Needs coal")
	works.storage.deposit(_res("coal"), 1)
	system.tick(10.0)
	_check(works.storage.get_amount(_res("brick")) == 1 and works.storage.get_amount(_res("clay")) == 2 and works.storage.get_amount(_res("coal")) == 0, "2 clay + 1 coal make 1 brick")


func _test_charcoal_for_coal() -> void:
	var coal := _res("coal")
	var charcoal := _res("charcoal")
	_check(charcoal in coal.substitutes, "charcoal can stand in for coal")
	var state := GameState.new(MapData.new(30, 20))
	var system := WorkerSystem.new(state, PathfindingService.new(state, _terrain))
	var works := state.add_building(_def("glassworks"), Vector2i(10, 2))
	var worker := system.spawn_worker_at(_unit, works.entrance_cell())
	state.execute(AssignWorkerCommand.new(worker, works))
	works.storage.deposit(_res("sand"), 6)
	works.storage.deposit(charcoal, 1)
	works.storage.deposit(coal, 1)
	system.tick(0.6)
	system.tick(10.0)
	_check(works.storage.get_amount(_res("glass")) == 1 and works.storage.get_amount(coal) == 0 and works.storage.get_amount(charcoal) == 1, "coal is used before charcoal")
	system.tick(10.0)
	_check(works.storage.get_amount(_res("glass")) == 2 and works.storage.get_amount(charcoal) == 0, "with no coal left, charcoal makes glass")
	system.tick(10.0)
	_check(works.status == "Needs coal", "with neither it says Needs coal")
	var store := state.add_building(_storehouse, Vector2i(2, 2))
	store.storage.deposit(charcoal, 30)
	system.plan_jobs()
	_check(_jobs(system, store, works, charcoal) == 20, "haulers are asked to bring charcoal (up to its room, 20)")


func _test_bread_is_eaten() -> void:
	var state := GameState.new(MapData.new(30, 20))
	var store := state.add_building(_storehouse, Vector2i(2, 2))
	store.storage.deposit(_res("bread"), 5)
	var finder := FoodFinder.new(state, PathfindingService.new(state, _terrain))
	var found := finder.find_nearest(Vector2i(10, 10))
	_check(finder.has_food() and not found.is_empty() and found["resource"] == _res("bread"), "hungry settlers find bread in the storehouse")


func _test_miner_trains_mining() -> void:
	var mining := _skills.find(&"mining")
	var state := GameState.new(MapData.new(30, 20))
	state.underground.amounts[Vector2i(10, 10)] = 100
	state.underground.kinds[Vector2i(10, 10)] = load("res://data/deposits/coal.tres")
	state.underground.reveal(&"coal")
	var system := WorkerSystem.new(state, PathfindingService.new(state, _terrain))
	var shaft := state.add_building(load("res://data/buildings/mine_shaft.tres"), Vector2i(10, 9))
	var miner := system.spawn_worker_at(_unit, shaft.entrance_cell())
	state.execute(AssignWorkerCommand.new(miner, shaft))
	system.tick(0.6)
	system.tick(12.0)
	_check(miner.skills.xp_of(mining) > 11.0, "a miner in the shaft now trains Mining")


func _check(condition: bool, message: String) -> void:
	if condition:
		print("  ok: " + message)
	else:
		_failures += 1
		printerr("  FAIL: " + message)

extends SceneTree
## Schooling and fine goods: a school's pupils (adults and children from age 6) learn its skill up
## to level 50, a library raises the cap of skills without a passion, a skilled smith makes fine
## tools, fine goods are taken first, and the save keeps the lesson and the fine tool.

var _failures: int = 0
var _tools: ToolDef = load("res://data/tools.tres")
var _clothing: ClothingDef = load("res://data/clothing.tres")
var _school: BuildingDef = load("res://data/buildings/school.tres")
var _library: BuildingDef = load("res://data/buildings/library.tres")
var _smithy: BuildingDef = load("res://data/buildings/smithy.tres")
var _unit: UnitDef = load("res://data/units/worker.tres")
var _terrain: TerrainCatalog = load("res://data/terrain_catalog.tres")
var _skills: SkillCatalog = load("res://data/skill_catalog.tres")


func _initialize() -> void:
	WorkerProfiles.neutral_stats = true
	_test_school()
	_test_library()
	_test_fine_goods()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _world() -> Array:
	var state := StateFactory.with_goods(MapData.new(20, 20), {})
	var rules := GameRulesDef.new()
	rules.tools = _tools
	rules.clothing = _clothing
	state.rules = rules
	return [state, WorkerSystem.new(state, PathfindingService.new(state, _terrain))]


func _test_school() -> void:
	var world := _world()
	var state: GameState = world[0]
	var system: WorkerSystem = world[1]
	var school := state.add_building(_school, Vector2i(4, 4))
	var farming := _skills.find(&"farming")
	for i in 3:
		system.spawn_worker_at(_unit, school.entrance_cell())
	var adult := system.workers[0]
	var child := system.workers[1]
	var baby := system.workers[2]
	child.age = 8
	baby.age = 3
	_check(state.execute(SetLessonCommand.new(school, farming)), "a lesson can be picked")
	state.assign_worker(adult, school)
	for i in 100:
		system.tick(0.5)
	_check(child.state == Worker.State.AT_SCHOOL, "the child goes to school by themself")
	_check(not baby.task is SchoolTask, "a small child stays out")
	var grown := adult.skills.xp_of(farming)
	_check(grown > 0.0 and child.skills.xp_of(farming) > grown * 1.3, "both learn, the child faster")
	child.skills.xp[farming.id] = 50 * farming.xp_per_level
	system.tick(0.5)
	system.tick(0.5)
	_check(not child.task is SchoolTask, "a child leaves at level 50")
	var full := adult.skills
	full.xp[farming.id] = 50 * farming.xp_per_level
	system.tick(5.0)
	_check(full.level(farming) == 50 and is_equal_approx(full.xp_of(farming), 50 * farming.xp_per_level),
			"school stops at level 50")
	var ctx := SaveContext.new()
	ctx.building_catalog = load("res://data/building_catalog.tres")
	var saved := SaveBuildingSerializer.write(state, system)
	var loaded := SaveBuildingSerializer.apply(saved, _world()[0], ctx)
	_check(loaded[0].lesson == farming, "the save keeps the lesson")


func _test_library() -> void:
	var world := _world()
	var state: GameState = world[0]
	var system: WorkerSystem = world[1]
	system.spawn_worker_at(_unit, Vector2i(2, 2))
	var worker := system.workers[0]
	var farming := _skills.find(&"farming")
	worker.skills.passions.clear()
	_check(worker.skills.cap(farming) == 100, "no passion: cap 100")
	var library := state.add_building(_library, Vector2i(8, 8))
	system.tick(0.1)
	_check(worker.skills.cap(farming) == 125, "a library raises it to 125")
	state.remove_building(library)
	system.tick(0.1)
	_check(worker.skills.cap(farming) == 100, "gone with the library")


func _test_fine_goods() -> void:
	var world := _world()
	var state: GameState = world[0]
	var system: WorkerSystem = world[1]
	var smithy := state.add_building(_smithy, Vector2i(4, 4))
	system.spawn_worker_at(_unit, smithy.entrance_cell())
	var smith := system.workers[0]
	state.assign_worker(smith, smithy)
	smith.skills.xp[smith.current_skill().id] = 60 * smith.current_skill().xp_per_level
	smithy.storage.add_produced(load("res://data/resources/wood.tres"), 5)
	smithy.storage.add_produced(load("res://data/resources/stone.tres"), 5)
	for i in 200:
		system.tick(0.5)
	var fine := _tools.fine_resource
	_check(smithy.storage.available_to_take(fine) + state.stockpile.total(fine) > 0, "a skilled smith makes fine tools")
	state.stockpile.add({fine: 1, _clothing.fine_resource: 1} as Dictionary[ResourceDef, int])
	smith.tool_left = 0
	ToolSystem.replace_worn(system.workers, state.stockpile)
	_check(smith.tool_fine and smith.tool_left == _tools.fine_work_days, "a fine tool is taken first")
	_check(is_equal_approx(smith.tool_work_multiplier(), _tools.fine_work_multiplier), "and works faster")
	smith.clothes_left = 0
	ClothingSystem.dress(system.workers, state.stockpile)
	_check(smith.clothes_left == _clothing.fine_wear_days, "fine clothes last longer")
	_check(SaveWorkerSerializer.write_workers(system, state)[0]["tool_fine"], "the save keeps the fine tool")


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		print("FAILED: ", what)

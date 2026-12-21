extends SceneTree
## Builder's workshop: builders leave the workshop for the nearest construction site that has
## all its materials, build 1.5x as fast, several work on one site (up to max_builders) and
## their work adds up, sites still waiting for materials are skipped, and when the site is
## finished or demolished the builders go back to the workshop. Builders train Building.
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_builders.gd

const STEP := 0.05

var _failures: int = 0
var _workshop: BuildingDef = load("res://data/buildings/workshop.tres")
var _house: BuildingDef = load("res://data/buildings/house.tres")
var _builder: ProfessionDef = load("res://data/professions/builder.tres")
var _building_skill: SkillDef = load("res://data/skills/building.tres")
var _unit: UnitDef = load("res://data/units/worker.tres")
var _terrain: TerrainCatalog = load("res://data/terrain_catalog.tres")


func _initialize() -> void:
	WorkerProfiles.neutral_stats = true   # random traits would change the numbers
	_test_definitions()
	_test_builder_builds_and_returns()
	_test_two_builders_are_faster()
	_test_max_builders()
	_test_waits_for_materials()
	_test_demolished_site_sends_builders_home()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


class World:
	var state: GameState
	var service: PathfindingService
	var system: WorkerSystem
	var workshop: PlacedBuilding


func _make_world() -> World:
	var world := World.new()
	world.state = GameState.new(MapData.new(30, 20))
	world.service = PathfindingService.new(world.state, _terrain)
	world.system = WorkerSystem.new(world.state, world.service)
	world.workshop = world.state.add_building(_workshop, Vector2i(2, 2))
	return world


## A builder assigned to the workshop while standing at its door.
func _builder_in(world: World) -> Worker:
	var worker := world.system.spawn_worker_at(_unit, world.workshop.entrance_cell())
	world.state.execute(AssignWorkerCommand.new(worker, world.workshop))
	return worker


## A house construction site; with `stocked` all its materials are already delivered.
func _site(world: World, cell: Vector2i, stocked: bool = true, type: BuildingDef = _house) -> PlacedBuilding:
	var site := world.state.add_construction_site(type, cell)
	if stocked:
		for resource in type.cost:
			site.storage.deposit(resource, type.cost[resource])
	return site


func _run(world: World, done: Callable, seconds: float) -> float:
	var passed := 0.0
	while not done.call() and passed < seconds:
		world.system.tick(STEP)
		world.system.move_workers(STEP)
		passed += STEP
	return passed


func _test_definitions() -> void:
	_check(_workshop.display_name == "Builder's workshop", "the workshop is now the Builder's workshop")
	_check(_workshop.worker_slots == 2 and _workshop.required_profession == _builder, "it has 2 builder slots")
	_check(_workshop.work is BuildSitesWork, "its work is building sites")
	_check(is_equal_approx(_builder.work_speed, 1.5), "builders work 1.5x as fast (data/professions/builder.tres)")
	_check(_house.max_builders >= 2, "a house site takes more than one builder")


func _test_builder_builds_and_returns() -> void:
	var world := _make_world()
	var worker := _builder_in(world)
	var site := _site(world, Vector2i(12, 4))
	_run(world, func() -> bool: return worker.is_building(), 30.0)
	_check(worker.is_building() and worker.building_site() == site, "the builder walks to the stocked site and builds")
	_check(is_equal_approx(worker.work_speed_multiplier(), 1.5), "at 1.5x speed")
	_run(world, func() -> bool: return not site.is_under_construction(), 30.0)
	_check(not site.is_under_construction(), "the site is finished")
	_check(worker.skills.xp_of(_building_skill) > 0.0, "the builder trained Building")
	_run(world, func() -> bool: return worker.state == Worker.State.AT_WORKPLACE, 30.0)
	_check(worker.state == Worker.State.AT_WORKPLACE, "and goes back into the workshop")


## Seconds of building (from the first builder starting to the site being done).
func _build_time(builders: int) -> float:
	var world := _make_world()
	var team: Array[Worker] = []
	for i in builders:
		team.append(_builder_in(world))
	var site := _site(world, Vector2i(12, 4))
	_run(world, func() -> bool: return team.all(func(w: Worker) -> bool: return w.is_building()), 30.0)
	return _run(world, func() -> bool: return not site.is_under_construction(), 60.0)


func _test_two_builders_are_faster() -> void:
	var one := _build_time(1)
	var two := _build_time(2)
	print("  build time: one builder %.2f s, two builders %.2f s (house needs %.0f s of work)" % [one, two, _house.build_time_seconds])
	_check(one > 0.0 and two > 0.0, "(setup) both sites got built")
	_check(two < one * 0.7, "two builders on one site finish it clearly sooner")
	_check(one < _house.build_time_seconds, "one builder is faster than the plain build time (1.5x)")


func _test_max_builders() -> void:
	var world := _make_world()
	var solo := _house.duplicate() as BuildingDef
	solo.max_builders = 1
	var first := _builder_in(world)
	var second := _builder_in(world)
	var site := _site(world, Vector2i(12, 4), true, solo)
	_run(world, func() -> bool: return first.is_building() or second.is_building(), 30.0)
	_run(world, func() -> bool: return false, 1.0)
	_check(WorkerSystem.builders_at(world.system.workers, site) == 1, "a site with max_builders 1 gets only one builder")
	_check(world.workshop.status == "No sites to build", "the other one stays in and the workshop says so (\"%s\")" % world.workshop.status)


func _test_waits_for_materials() -> void:
	var world := _make_world()
	var worker := _builder_in(world)
	var site := _site(world, Vector2i(12, 4), false)
	_run(world, func() -> bool: return false, 3.0)
	_check(worker.building_site() == null, "a site still waiting for materials is not taken")
	for resource in _house.cost:
		site.storage.deposit(resource, _house.cost[resource])
	_run(world, func() -> bool: return worker.building_site() == site, 5.0)
	_check(worker.building_site() == site, "once the materials are in, the builder goes")


func _test_demolished_site_sends_builders_home() -> void:
	var world := _make_world()
	var worker := _builder_in(world)
	var site := _site(world, Vector2i(12, 4))
	_run(world, func() -> bool: return worker.is_building(), 30.0)
	world.state.remove_building(site)
	_check(worker.building_site() == null, "demolishing the site stops its builder")
	_run(world, func() -> bool: return worker.state == Worker.State.AT_WORKPLACE, 30.0)
	_check(worker.state == Worker.State.AT_WORKPLACE, "who walks back to the workshop")


func _check(condition: bool, label: String) -> void:
	print(("PASS: " if condition else "FAIL: ") + label)
	if not condition:
		_failures += 1

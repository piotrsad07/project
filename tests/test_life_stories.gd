extends SceneTree
## Ambitions, craft rivals, young settlers who seek their fortune and the wandering master:
## their rules, the held bed, the save round trip and the questions in the game.
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_life_stories.gd

var _failures: int = 0
var _house: BuildingDef = load("res://data/buildings/house.tres")
var _woodcutter: BuildingDef = load("res://data/buildings/woodcutter.tres")
var _storehouse: BuildingDef = load("res://data/buildings/storehouse.tres")
var _unit: UnitDef = load("res://data/units/worker.tres")
var _terrain: TerrainCatalog = load("res://data/terrain_catalog.tres")
var _bread: ResourceDef = load("res://data/resources/bread.tres")
var _woodcutting: SkillDef = load("res://data/skills/woodcutting.tres")


class World:
	extends RefCounted
	var state: GameState
	var system: WorkerSystem
	var social: SocialSystem
	var stories: LifeStories
	var house: PlacedBuilding


func _initialize() -> void:
	WorkerProfiles.neutral_stats = true
	_test_ambitions()
	_test_craft_rivals()
	_test_journey()
	_test_master()
	await _test_in_game()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _world() -> World:
	var world := World.new()
	world.state = GameState.new(MapData.new(40, 30))
	world.state.rules = load("res://data/game_rules.tres")
	world.system = WorkerSystem.new(world.state, PathfindingService.new(world.state, _terrain))
	world.social = SocialSystem.new(load("res://data/social.tres"), world.state, world.system)
	world.stories = LifeStories.new(world.state, world.system, world.social, _unit)
	world.house = world.state.add_building(_house, Vector2i(8, 4))
	return world


func _spawn(world: World, gender: Worker.Gender, home: PlacedBuilding = null, age: int = 30) -> Worker:
	var worker := world.system.spawn_worker_at(_unit, Vector2i(2, 16), gender)
	worker.age = age
	worker.home = home
	return worker


func _test_ambitions() -> void:
	var world := _world()
	var worker := _spawn(world, Worker.Gender.MALE, world.house)
	var child := _spawn(world, Worker.Gender.MALE, null, 5)
	worker.skills.passions = {_woodcutting.id: _unit.passions.find(&"interested")}
	world.stories.ambitions.assign_missing()
	_check(worker.ambition != &"" and child.ambition == &"", "adults dream, children not yet")
	var first := worker.ambition
	worker.ambition = &""
	world.stories.ambitions.ensure(worker)
	_check(worker.ambition == first, "the same settler and map give the same dream")
	_check(first != &"home_by_water", "no water dream on a map without water")
	worker.ambition = &"master_craft"
	worker.ambition_skill = _woodcutting.id
	world.stories.ambitions.on_new_day()
	_check(not worker.ambition_done, "not mastered yet")
	worker.skills.xp[_woodcutting.id] = 30 * _woodcutting.xp_per_level
	world.stories.ambitions.on_new_day()
	_check(worker.ambition_done and worker.skills.passions[_woodcutting.id].id == &"burning", "mastered: the passion burns")
	world.system.happiness.refresh()
	_check(worker.happiness_reasons.any(func(r: HappinessReason) -> bool: return r.text == "A dream come true"), "happier for good")
	_check(world.stories.ambitions.describe(worker) == "Dream come true: Mastering Woodcutting", "the panel line")


func _test_craft_rivals() -> void:
	var world := _world()
	var work := world.state.add_building(_woodcutter, Vector2i(14, 4))
	var other := world.state.add_building(_woodcutter, Vector2i(20, 4))
	var first := _spawn(world, Worker.Gender.MALE)
	var second := _spawn(world, Worker.Gender.MALE)
	var rivalry := world.stories.rivalry
	_check(not rivalry.can_be_rivals(first, second), "no trade, no rivals")
	world.state.execute(AssignWorkerCommand.new(first, work))
	world.state.execute(AssignWorkerCommand.new(second, other))
	_check(rivalry.can_be_rivals(first, second), "same trade in two huts")
	rivalry.def = rivalry.def.duplicate() as RivalryDef
	rivalry.def.chance_per_day = 1.0
	rivalry.def.boil_chance_per_day = 0.0
	rivalry.on_new_day()
	_check(first.rival_id == second.settler_id and is_equal_approx(first.rivalry_work_factor, 1.05), "rivals work faster")
	world.state.execute(UnassignWorkerCommand.new(second))
	_check(is_equal_approx(first.rivalry_work_factor, 1.0), "no bonus while one is away from the trade")
	rivalry.def.chance_per_day = 0.0
	rivalry.on_new_day()
	_check(first.rival_id == 0 and second.rival_id == 0, "leaving the trade ends it")
	world.state.execute(AssignWorkerCommand.new(second, other))
	rivalry.start(first, second)
	rivalry.def.boil_chance_per_day = 1.0
	rivalry.on_new_day()
	_check(first.rival_id == 0 and world.social.are_rivals(first, second), "boiling over is an ordinary feud")


func _test_journey() -> void:
	var world := _world()
	var young := _spawn(world, Worker.Gender.FEMALE, world.house, 18)
	var friend := _spawn(world, Worker.Gender.MALE, null, 40)
	var journey := world.stories.journey
	_check(journey.can_ask(young) and not journey.can_ask(friend), "only the young and single ask")
	journey.ask(young)
	_check(world.state.execute(AskToStayCommand.new(world.stories)), "asked to stay")
	_check(journey.asker() == null and young.moments.size() == 1, "they stay, a little less happy")
	journey.ask(young)
	var number := young.settler_id
	var name_before := young.display_name
	_check(world.state.execute(BlessJourneyCommand.new(world.stories)), "blessed")
	_check(world.system.workers == [friend] and journey.away == young, "they are gone from the village")
	_check(world.system.family.is_away(number) and not world.system.family.is_alive(number), "away, not dead")
	journey.on_new_day()
	_check(journey.away != null, "still away the next day")
	journey.return_day = world.state.clock.day()
	journey.left_day = world.state.clock.day() - 24
	journey.on_new_day()
	_check(journey.away == null and world.system.worker_by_id(number) == young, "home under the same number")
	_check(young.age == 20 and young.display_name.begins_with(young.first_name), "two years older")
	_check(not world.system.family.is_away(number) and world.system.family.record(number)["id"] == number, "one family record")
	_check(name_before != "" and young.home != null, "with a bed again")


func _test_master() -> void:
	var world := _world()
	var work := world.state.add_building(_woodcutter, Vector2i(14, 4))
	var store := world.state.add_building(_storehouse, Vector2i(20, 10))
	var worker := _spawn(world, Worker.Gender.MALE, world.house)
	world.state.execute(AssignWorkerCommand.new(worker, work))
	var master := world.stories.master
	master.ask(_woodcutting)
	_check(world.state.execute(AcceptMasterCommand.new(world.stories)), "taken in")
	_check(master.house == world.house and world.house.guests == 1, "holds a bed")
	_check(world.system.has_free_bed(world.house, false) == false, "nobody else gets it")
	_check(worker.lesson_skill == _woodcutting.id and is_equal_approx(worker.lesson_multiplier, 1.5), "teaching")
	world.state.stockpile.add({_bread: 2})
	var before := world.state.stockpile.total(_bread)
	master.on_new_day()
	_check(before == 2 and world.state.stockpile.total(_bread) == 0 and master.phase == MasterSystem.Phase.STAYING, "eats from the stores")
	master.on_new_day()
	_check(master.phase == MasterSystem.Phase.NONE and world.house.guests == 0, "leaves when there is no food")
	_check(worker.lesson_multiplier == 1.0 and store != null, "the lessons end")


func _test_in_game() -> void:
	var scene := load("res://scenes/Main.tscn") as PackedScene
	var main := scene.instantiate()
	main.process_mode = Node.PROCESS_MODE_DISABLED
	root.add_child(main)
	await process_frame
	var stories: LifeStories = main.stories
	var workers: Array[Worker] = main.worker_system.workers
	_check(workers.all(func(w: Worker) -> bool: return w.ambition != &""), "founders have dreams")
	var young := workers[0]
	young.age = 18
	stories.journey.ask(young)
	main.popups.show_due_question()
	_check(main.open_scroll() == main.question_scroll, "the question unrolls")
	main.question_scroll.yes_button().pressed.emit()
	_check(stories.journey.away == young and main.open_scroll() == null, "blessing sends them off")
	stories.master.ask(_woodcutting)
	stories.rivalry.start(workers[0], workers[1])
	young.health = 40
	young.bleed_hours = 5
	young.ill_days = 2
	young.scars.assign([&"cut_cheek"])
	young.tool_left = 0
	young.clothes_left = 7
	var ctx: SaveContext = main.saves.make_save_context()
	var session := GameSession.new()
	session.state = main.game_state
	session.settings = main._map_view.settings
	session.worker_system = main.worker_system
	session.path_wear = main.path_wear
	session.social = main.social
	session.stories = stories
	var saved: Dictionary = JSON.parse_string(JSON.stringify(SaveLoadService.to_dictionary(session, ctx)))
	var loaded := SaveLoadService.from_dictionary(saved, ctx)
	_check(loaded != null, "the save loads: %s" % SaveLoadService.last_error)
	if loaded == null:
		return
	var back := loaded.stories.journey.away
	_check(back != null and back.settler_id == young.settler_id and back.display_name == young.display_name \
			and back.ambition == young.ambition, "who is away is saved")
	_check(back != null and back.health == 40 and back.bleed_hours == 5 and back.ill_days == 2 and back.scars == young.scars \
			and back.tool_left == 0 and back.clothes_left == 7, "with their wounds and gear")
	_check(loaded.worker_system.family.is_away(young.settler_id), "and still counts as away")
	_check(loaded.stories.master.phase == MasterSystem.Phase.ASKING, "the master's question is saved")
	_check(loaded.worker_system.workers[0].rival_id == workers[0].rival_id, "rivalries are saved")
	_check(loaded.stories.rivalry.rival_of(loaded.worker_system.workers[0]) != null, "with both sides")
	saved.erase("stories")
	_check(SaveLoadService.from_dictionary(saved, ctx) != null, "a save without stories loads")


func _check(condition: bool, what: String) -> void:
	if not condition:
		_failures += 1
		print("FAIL: ", what)

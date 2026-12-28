extends SceneTree
## Word about strangers, the village speaker and the quarrels the player judges: their rules,
## the save round trip and the screens in the game.
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_village_voices.gd

var _failures: int = 0
var _house: BuildingDef = load("res://data/buildings/house.tres")
var _unit: UnitDef = load("res://data/units/worker.tres")
var _terrain: TerrainCatalog = load("res://data/terrain_catalog.tres")
var _hard_worker: TraitDef = load("res://data/traits/hard_worker.tres")
var _cheerful: TraitDef = load("res://data/traits/cheerful.tres")


class World:
	extends RefCounted
	var state: GameState
	var system: WorkerSystem
	var social: SocialSystem
	var stories: LifeStories
	var population: PopulationSystem
	var house: PlacedBuilding


func _initialize() -> void:
	WorkerProfiles.neutral_stats = true
	_test_road_word()
	_test_speaker()
	_test_quarrels()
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
	world.population = PopulationSystem.new(load("res://data/population.tres"), world.state, world.system,
			_unit, func() -> float: return 100.0)
	world.house = world.state.add_building(_house, Vector2i(8, 4))
	return world


func _spawn(world: World, age: int = 30) -> Worker:
	var worker := world.system.spawn_worker_at(_unit, Vector2i(2, 16))
	worker.age = age
	return worker


func _wait_at_door(world: World) -> void:
	var person := world.system.make_newcomer(_unit, world.house)
	world.state.stranger = Stranger.new(person, 1)


func _test_road_word() -> void:
	var world := _world()
	var word := world.state.road_word
	_wait_at_door(world)
	world.state.execute(TurnAwayStrangerCommand.new())
	_check(word.score == -1, "turning someone away costs a point")
	_wait_at_door(world)
	world.state.execute(WelcomeStrangerCommand.new(world.system))
	_check(word.score == 0, "a welcome earns it back")
	for i in 9:
		word.welcomed()
	_check(word.score == 5, "the score stops at the limit")
	_check(is_equal_approx(word.arrival_chance(0.3), 0.36), "a good name brings more strangers")
	for i in 6:
		word.on_new_day()
	_check(word.score == 4, "it fades a step in six days")
	# No bed: turning them away is not held against the village.
	var full := _world()
	_wait_at_door(full)
	full.house.guests = full.house.type.adult_beds
	full.state.execute(TurnAwayStrangerCommand.new())
	_check(full.state.road_word.score == 0, "no penalty without a free bed")
	var person := world.system.make_newcomer(_unit, world.house)
	person.skills.passions.clear()
	WorkerProfiles.add_passion(person, 3, RandomNumberGenerator.new())
	_check(person.skills.passions.size() == 1, "a passion can be added")
	WorkerProfiles.add_passion(person, 1, RandomNumberGenerator.new())
	_check(person.skills.passions.size() == 1, "never past the limit")


func _test_speaker() -> void:
	var world := _world()
	var people: Array[Worker] = []
	for i in 5:
		people.append(_spawn(world, 20 + i))
	var speaker := world.stories.speaker
	speaker.choose()
	_check(speaker.speaker() == null, "five grown-ups are too few")
	people.append(_spawn(world, 25))
	people[1].traits.assign([_hard_worker, _cheerful])
	world.social.add_affinity(people[1], people[0], 30.0)
	speaker.on_new_day()
	_check(speaker.speaker() == null, "no speaker in the first year")
	world.state.speaker.year = 0
	speaker.on_new_day()
	_check(speaker.speaker() == people[0] or speaker.speaker() == people[1], "the one with a friend is chosen")
	_check(speaker.speaker() == people[1], "the older friend wins the tie")
	_check(is_equal_approx(world.state.effects.bonus(Stats.WORK_SPEED), 0.03), "a hard worker speeds the village")
	_check(world.state.speaker.happiness == 3, "a cheerful speaker cheers everyone")
	world.system.happiness.refresh()
	_check(people[3].happiness_reasons.any(func(r: HappinessReason) -> bool: return r.points == 3 and r.text.contains("speaker")),
			"the cheer is a happiness reason")
	people.append(_spawn(world, 25))
	world.system.remove_worker(people[1])
	_check(speaker.speaker() != null and speaker.speaker() != people[1], "a new speaker takes over at once")
	_check(is_equal_approx(world.state.effects.bonus(Stats.WORK_SPEED), 0.0), "the old speaker's effect ends")


func _test_quarrels() -> void:
	var world := _world()
	var first := _spawn(world)
	var second := _spawn(world)
	var quarrels := world.stories.quarrels
	quarrels.on_new_day()
	_check(quarrels.pair().is_empty(), "no feud, no quarrel")
	world.social.add_affinity(first, second, -20.0)
	quarrels.on_new_day()
	_check(quarrels.pair().size() == 2, "a feud comes before you")
	_check(not world.state.execute(JudgeQuarrelCommand.new(world.stories, 99)), "only the two can win")
	_check(world.state.execute(JudgeQuarrelCommand.new(world.stories, second.settler_id)), "you can side with one")
	_check(not world.social.are_rivals(first, second), "the feud ends")
	_check(is_equal_approx(world.social.bond_of(first, second).score, -5.0), "just short of a feud")
	_check(second.moments.size() == 1 and second.moments[0]["points"] == 5, "the winner is pleased")
	_check(first.moments.size() == 1 and first.moments[0]["points"] == -8, "the loser remembers")
	_check(first.moments[0]["until_hours"] > second.moments[0]["until_hours"], "and remembers longer")
	# The same two wait twelve days; unanswered, a quarrel lapses after two.
	var later := _world()
	var a := _spawn(later)
	var b := _spawn(later)
	later.social.add_affinity(a, b, -20.0)
	later.stories.quarrels.on_new_day()
	var saved := later.state.quarrel.to_dictionary()
	later.state.quarrel.read(JSON.parse_string(JSON.stringify(saved)))
	_check(later.stories.quarrels.pair().size() == 2, "a waiting quarrel survives saving")
	later.stories.quarrels.on_new_day()
	later.stories.quarrels.on_new_day()
	_check(later.stories.quarrels.pair().is_empty() and later.social.are_rivals(a, b), "left alone, they stay rivals")
	later.state.clock.total_hours += 6 * 24
	later.stories.quarrels.on_new_day()
	_check(later.stories.quarrels.pair().is_empty(), "not the same two again so soon")
	later.state.clock.total_hours += 6 * 24
	later.stories.quarrels.on_new_day()
	_check(later.stories.quarrels.pair().size() == 2, "they may after twelve days")
	later.system.remove_worker(a)
	_check(later.state.quarrel.first_id == 0, "nobody is judged who is gone")


func _test_in_game() -> void:
	var main: Node = (load("res://scenes/Main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	var workers: Array[Worker] = main.worker_system.workers
	main.social.add_affinity(workers[0], workers[1], -60.0)
	main.stories.quarrels.on_new_day()
	_check(not main.stories.quarrels.pair().is_empty(), "the village has a quarrel")
	main.popups.show_question(VillageNeeds.QUARREL_KEY)
	_check(main.question_scroll.is_open(), "the quarrel parchment opens")
	main.question_scroll.stay_out_button().pressed.emit()
	_check(not main.question_scroll.is_open() and main.stories.quarrels.pair().is_empty(), "staying out closes it")
	main.game_state.road_word.welcomed()
	var ctx: SaveContext = main.saves.make_save_context()
	var taken: Array[Dictionary] = []
	main.saves.save_paused_free(func(session: GameSession) -> bool:
		taken.append(SaveLoadService.to_dictionary(session, ctx))
		return true)
	var data := taken[0]
	var loaded := SaveLoadService.from_dictionary(JSON.parse_string(JSON.stringify(data)), ctx)
	_check(loaded != null and loaded.state.road_word.score == 1, "the word on the road is saved")
	data.erase("road_word")
	data.erase("speaker")
	data.erase("quarrel")
	loaded = SaveLoadService.from_dictionary(JSON.parse_string(JSON.stringify(data)), ctx)
	_check(loaded != null and loaded.state.road_word.score == 0 and loaded.state.speaker.settler_id == 0,
			"an older save loads with none of it")
	main.queue_free()


func _check(ok: bool, what: String) -> void:
	if ok:
		return
	_failures += 1
	print("FAIL: ", what)

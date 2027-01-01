extends SceneTree
## The stranger at the gate: they wait instead of joining, welcome and turn away, giving up,
## no free bed, the house being demolished, the save round trip, and the parchment in the game.
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_stranger.gd

var _failures: int = 0
var _house: BuildingDef = load("res://data/buildings/house.tres")
var _unit: UnitDef = load("res://data/units/worker.tres")
var _terrain: TerrainCatalog = load("res://data/terrain_catalog.tres")


class World:
	extends RefCounted
	var state: GameState
	var system: WorkerSystem
	var population: PopulationSystem
	var house: PlacedBuilding
	var joined: int = 0


func _initialize() -> void:
	_test_waiting_and_welcome()
	_test_turn_away_and_giving_up()
	_test_no_bed_and_demolished()
	await _test_in_game()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _world() -> World:
	var world := World.new()
	world.state = GameState.new(MapData.new(30, 20))
	world.state.rules = load("res://data/game_rules.tres")
	world.system = WorkerSystem.new(world.state, PathfindingService.new(world.state, _terrain))
	var def := load("res://data/population.tres").duplicate() as PopulationDef
	def.newcomer_chance_per_day = 2.0   # certain, also after a refusal lowers the odds
	def.birth_chance_per_day = 0.0
	world.population = PopulationSystem.new(def, world.state, world.system, _unit, func() -> float: return 1000.0)
	world.population.newcomer_arrived.connect(func(_who: Worker) -> void: world.joined += 1)
	world.house = world.state.add_building(_house, Vector2i(8, 4))
	return world


func _test_waiting_and_welcome() -> void:
	var world := _world()
	world.population.on_new_day()
	var stranger := world.state.stranger
	_check(stranger != null and world.system.workers.is_empty(), "a stranger waits and is not a settler yet")
	var person := stranger.person
	_check(person.display_name != "" and person.home == world.house and stranger.days_left == 2, "they have a name, a door and 2 days")
	_check(not person.skills.passions.is_empty(), "they have passions to show")
	_check(StrangerScroll.passion_skills(person).size() == person.skills.passions.size(), "one row per passion")
	_check(world.system.workers_of(world.house).is_empty(), "they take no bed yet")
	_check(world.state.execute(WelcomeStrangerCommand.new(world.system)), "welcome works")
	_check(world.state.stranger == null and world.system.workers == [person] and world.joined == 1, "they join and count as arrived")
	_check(person.settler_id > 0 and person.home == world.house, "with a number and the house")
	_check(not world.state.execute(WelcomeStrangerCommand.new(world.system)), "nobody left to welcome")


func _test_turn_away_and_giving_up() -> void:
	var world := _world()
	var left: Array = []
	world.state.stranger_left.connect(func(_who: Worker, turned_away: bool) -> void: left.append(turned_away))
	world.population.on_new_day()
	_check(world.state.execute(TurnAwayStrangerCommand.new()), "turn away works")
	_check(world.state.stranger == null and world.system.workers.is_empty() and left == [true], "they are gone")
	world.population.on_new_day()
	var first := world.state.stranger.person
	world.population.on_new_day()
	_check(world.state.stranger.person == first and world.state.stranger.days_left == 1, "only one waits at a time")
	world.population.on_new_day()
	_check(world.state.stranger == null and left == [true, false], "after 2 days they move on")


func _test_no_bed_and_demolished() -> void:
	var world := _world()
	world.population.on_new_day()
	var man := world.system.spawn_worker_at(_unit, Vector2i(2, 16), Worker.Gender.MALE)
	var woman := world.system.spawn_worker_at(_unit, Vector2i(3, 16), Worker.Gender.FEMALE)
	world.system.settle_homeless()
	_check(man.home == world.house and woman.home == world.house, "(setup) the beds are taken")
	_check(not world.state.execute(WelcomeStrangerCommand.new(world.system)), "no free bed: can't welcome")
	var second := world.state.add_building(_house, Vector2i(14, 4))
	_check(world.state.execute(WelcomeStrangerCommand.new(world.system)), "another free bed will do")
	_check(world.system.workers_of(second).size() == 1, "they sleep in the other house")
	var other := _world()
	other.population.on_new_day()
	other.state.remove_building(other.house)
	_check(other.state.stranger == null, "no house left: they move on")


## The whole game: the note, the parchment, the figure and a save round trip.
func _test_in_game() -> void:
	var main: Node = (load("res://scenes/Main.tscn") as PackedScene).instantiate()
	main.set("autosave_def", AutosaveDef.new())
	root.add_child(main)
	await process_frame
	var state: GameState = main.game_state
	var system: WorkerSystem = main.worker_system
	# Three houses: the four homeless founders fill two of them.
	var house: PlacedBuilding = null
	for i in 3:
		var spot: Variant = state.find_building_spot(_house, Vector2i(int(state.map.width / 2.0), int(state.map.height / 2.0)))
		house = state.add_building(_house, spot as Vector2i)
	var person := system.make_newcomer(_unit, house)
	state.stranger = Stranger.new(person, 2)
	state.stranger_changed.emit()
	_check(main.stranger_view.is_shown(), "the figure stands at the door")
	var lines: Array = main.village_needs.lines().filter(func(line: VillageNeeds.Line) -> bool: return line.key == VillageNeeds.STRANGER_KEY)
	_check(lines.size() == 1, "the Village needs note mentions them")
	main.popups.show_stranger()
	_check(main.stranger_scroll.is_open() and state.clock.paused, "the parchment opens and pauses the game")
	_check(not main.stranger_scroll.welcome_button().disabled, "welcome is offered")
	main.stranger_scroll.close()
	_check(state.stranger != null and not state.clock.paused, "closing it leaves them waiting")
	var session := GameSession.new()
	session.settings = main.get_node("MapView").settings
	session.state = state
	session.pathfinding = main.pathfinding
	session.worker_system = system
	session.path_wear = main.path_wear
	session.hunger_system = main.hunger_system
	session.social = main.social
	session.warmth_system = main.warmth_system
	var ctx: SaveContext = main.saves.make_save_context()
	var data: Dictionary = JSON.parse_string(JSON.stringify(SaveLoadService.to_dictionary(session, ctx)))
	var loaded := SaveLoadService.from_dictionary(data, ctx)
	var waiting := loaded.state.stranger if loaded != null else null
	_check(waiting != null and waiting.days_left == 2, "the stranger is saved")
	if waiting != null:
		var copy := waiting.person
		_check(copy.display_name == person.display_name and copy.age == person.age and copy.gender == person.gender, "same name, age and gender")
		_check(StrangerScroll.passion_skills(copy) == StrangerScroll.passion_skills(person) and copy.traits == person.traits, "same traits and passions")
		_check(loaded.worker_system.workers.size() == system.workers.size(), "still not a settler after loading")
	data.erase("stranger")
	var older := SaveLoadService.from_dictionary(data, ctx)
	_check(older != null and older.state.stranger == null, "a save without the entry loads")
	main.popups.show_stranger()
	var before := system.workers.size()
	main.stranger_scroll.welcome_button().pressed.emit()
	_check(system.workers.size() == before + 1 and not main.stranger_scroll.is_open(), "the button lets them in and closes")
	_check(not main.stranger_view.is_shown(), "the figure is gone")
	main.free()


func _check(condition: bool, label: String) -> void:
	print(("PASS: " if condition else "FAIL: ") + label)
	if not condition:
		_failures += 1

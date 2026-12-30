extends SceneTree
## Things from elsewhere (WorldEvents): rumours, war prices, the lord's messenger, the levy,
## the chronicle of elsewhere and saving.
## Run from the project folder:
##   bash .claude/scripts/godot_locked.sh --headless -s res://tests/test_world_events.gd

var _failures: int = 0
var _unit: UnitDef = load("res://data/units/worker.tres")
var _terrain: TerrainCatalog = load("res://data/terrain_catalog.tres")
var _tools: ResourceDef = load("res://data/resources/tools.tres")
var _wood: ResourceDef = load("res://data/resources/wood.tres")


class World:
	extends RefCounted
	var state: GameState
	var system: WorkerSystem
	var stories: LifeStories
	var events: WorldEvents


func _initialize() -> void:
	WorkerProfiles.neutral_stats = true
	_test_rumours()
	_test_war()
	_test_lord()
	_test_chronicle()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _world() -> World:
	var world := World.new()
	var settings := load("res://data/default_map_settings.tres").duplicate() as MapSettings
	world.state = GameState.new(MapGenerator.generate(settings))
	world.state.rules = load("res://data/game_rules.tres")
	world.state.clock = GameClock.new(load("res://data/game_clock.tres"))
	world.state.map_settings = settings
	world.system = WorkerSystem.new(world.state, PathfindingService.new(world.state, _terrain))
	world.stories = LifeStories.new(world.state, world.system, null, _unit)
	world.events = world.stories.world
	world.events.def = world.events.def.duplicate()
	world.events.rng.seed = 5
	return world


func _messages(world: World) -> String:
	return "\n".join(world.state.messages.entries.map(func(e: MessageEntry) -> String: return e.text))


func _test_rumours() -> void:
	var world := _world()
	var places := world.state.region.places
	world.stories.region.add_news("raid", places[0].id, "Bandits robbed %s" % places[0].name, false)
	_check(not _messages(world).contains("Bandits"), "quiet news is not told")
	world.events.def.wrong_chance = 0.0
	_check(world.events.rumour("Somebody") == "Bandits robbed %s" % places[0].name, "a true rumour tells the news")
	_check(_messages(world).contains("Somebody says"), "a rumour reaches the messages")
	world.events.def.wrong_chance = 1.0
	for i in 20:
		_check(world.events.rumour("Somebody") != "Bandits robbed %s" % places[0].name, "a wrong rumour is not the truth")
	world.state.nature.set_travellers_closed(true)
	_check(world.events.rumour("Somebody").is_empty(), "no rumours while travellers are turned away")


func _test_war() -> void:
	var world := _world()
	var state := world.state
	var places := state.region.places
	_check(Market.price_factor(state, _tools) == 1.0, "peace: normal prices")
	world.events.start_war(places[0], places[1], 8)
	_check(Market.price_factor(state, _tools) == world.events.def.war_price, "war: tools cost more")
	_check(Market.price_factor(state, _wood) == 1.0, "war: wood does not")
	_check(not _messages(world).contains("war"), "nobody announces a war")
	world.events.step_in(true)
	_check(state.region.war.is_empty() and Market.price_factor(state, _tools) == 1.0, "the lord can force a peace")
	world.events.start_war(places[0], places[1], 8)
	state.region.war["until"] = state.clock.day()
	world.events.on_new_day()
	_check(state.region.war.is_empty(), "a war ends")


func _test_lord() -> void:
	var world := _world()
	var state := world.state
	world.events.on_new_day()
	var first := state.region.lord
	_check(not first.is_empty() and state.region.notices.is_empty(), "the first lord is simply there")
	var days := world.events.keep_days()
	_check(days >= 2 and days <= 6, "the keep is a few days away")
	world.events.new_lord()
	_check(state.region.lord != first and state.region.toll > 0.0, "a new lord sets their toll at once")
	_check(not _messages(world).contains("messenger"), "the word has not arrived yet")
	var came: Array[String] = []
	world.events.messenger_came.connect(func(text: String) -> void: came.append(text))
	for i in days:
		state.clock.advance(state.clock.def.hours_per_day * state.clock.def.seconds_per_game_hour)
		world.events.def.law_chance = 0.0
		world.events.def.war_chance = 0.0
		world.events.on_new_day()
	_check(came.size() == 1 and came[0].contains(state.region.lord), "the messenger arrives after the journey")
	var saved: Variant = JSON.parse_string(JSON.stringify(state.region.to_dictionary()))
	var copy := RegionState.new()
	copy.read(saved)
	_check(copy.lord == state.region.lord and is_equal_approx(copy.toll, state.region.toll), "the lord is saved")


func _test_chronicle() -> void:
	var world := _world()
	var state := world.state
	world.events.def.war_chance = 0.0
	world.events.def.wedding_chance = 0.0
	state.treasury.add(50)
	state.region.tax = 20
	world.events.on_new_day()
	world.stories.region.add_news("raid", 1, "Bandits robbed somebody", false)
	var year := state.clock.year()
	while state.clock.year() == year:
		state.clock.advance(state.clock.def.hours_per_day * state.clock.def.seconds_per_game_hour)
	world.events.on_new_day()
	_check(state.treasury.silver == 30, "the yearly tax is taken")
	_check(state.region.annals.size() == 1 and state.region.annals[0]["lines"].has("Bandits robbed somebody"), "the year is written")
	_check(WorldEvents.arrived_annals(state).is_empty(), "it has not arrived yet")
	year = state.clock.year()
	while state.clock.year() == year:
		state.clock.advance(state.clock.def.hours_per_day * state.clock.def.seconds_per_game_hour)
	_check(WorldEvents.arrived_annals(state).size() == 1, "it arrives a year late")


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failures += 1
		printerr("FAIL: %s" % what)

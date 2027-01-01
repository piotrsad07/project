extends SceneTree
## Neighbours' opinions: trade, help, a closed road, village raids, war, paying for peace and saving.
## Run from the project folder:
##   bash .claude/scripts/godot_locked.sh --headless -s res://tests/test_neighbour_opinion.gd

var _failures: int = 0
var _unit: UnitDef = load("res://data/units/worker.tres")
var _numbers: RegionDef = load("res://data/region.tres")


class World:
	var state: GameState
	var system: WorkerSystem
	var stories: LifeStories


func _initialize() -> void:
	WorkerProfiles.neutral_stats = true
	_test_standing()
	_test_trade_and_road()
	_test_raids()
	_test_peace_and_save()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _world(people: int = 0) -> World:
	var world := World.new()
	var settings := load("res://data/default_map_settings.tres").duplicate() as MapSettings
	world.state = GameState.new(MapGenerator.generate(settings))
	world.state.rules = load("res://data/game_rules.tres")
	world.state.clock = GameClock.new(load("res://data/game_clock.tres"))
	world.state.map_settings = settings
	var paths := PathfindingService.new(world.state, load("res://data/terrain_catalog.tres"))
	world.system = WorkerSystem.new(world.state, paths)
	world.stories = LifeStories.new(world.state, world.system, null, _unit)
	world.system.raids.rng.seed = 3
	for i in people:
		world.system.spawn_worker_at(_unit, world.state.map.rect().get_center())
		world.system.workers[i].age = 25
	return world


func _day(world: World, day: int) -> void:
	world.state.clock.total_hours = float(world.state.clock.def.hours_per_day * (day - 1) + 10)


func _test_standing() -> void:
	var world := _world()
	var place := world.state.region.places[0]
	world.state.region.request = {"place": place.id, "good": "wood", "amount": 15}
	RegionSystem.change_opinion(world.state, place, -3)
	_check(_numbers.opinion_word(place.opinion) == "Hostile" and not world.state.region.request.is_empty(), "hostile")
	RegionSystem.change_opinion(world.state, place, -20)
	_check(place.opinion == _numbers.opinion_min and _numbers.at_war(place.opinion), "war, with a floor")
	_check(world.state.region.request.is_empty(), "a village at war asks for nothing")
	_check(Market.neighbour_favour(world.state) < 0.0, "a foe worsens prices")
	RegionSystem.change_opinion(world.state, place, 20)
	_check(place.opinion == _numbers.opinion_max and Market.neighbour_favour(world.state) > 0.0, "friends better them")
	var market := world.state.rules.market
	world.state.market.haggle = market.haggle_best
	world.state.market.haggle_day = world.state.clock.day()
	_check(Market.sell_share(market, world.state) <= Market.buy_share(market, world.state), "never sells dearer than it buys")


func _test_trade_and_road() -> void:
	var world := _world()
	var state := world.state
	var every := state.rules.market.every_days
	_day(world, every)
	var place := RegionSystem.stop_of(state, RegionSystem.trader_on(state, every, every))
	place.opinion = _numbers.raid_opinion
	RegionSystem.reward_trade(state, every, _numbers.trade_min_silver - 1)
	_check(place.opinion == _numbers.raid_opinion, "a small deal does nothing")
	RegionSystem.reward_trade(state, every, _numbers.trade_min_silver)
	RegionSystem.reward_trade(state, every, _numbers.trade_min_silver)
	_check(place.opinion == _numbers.raid_opinion + 1, "trade pleases even a hostile village, once a day")
	state.region.trade_day = 0
	place.opinion = _numbers.war_opinion
	RegionSystem.reward_trade(state, every, 500)
	_check(place.opinion == _numbers.war_opinion, "no trade with a village at war")
	place.opinion = 0
	state.nature.travellers_closed = true
	state.nature.plague_days = 2
	world.stories.region._season_step()
	_check(place.opinion == 0, "closing the road in a plague is forgiven")
	state.nature.plague_days = 0
	state.nature.plague_gate_days = 2
	world.stories.region._season_step()
	state.nature.plague_gate_days = 0
	state.nature.plague_route.append(place.id)
	world.stories.region._season_step()
	_check(place.opinion == 0, "nor when a plague only threatens")
	state.nature.plague_route.clear()
	world.stories.region._season_step()
	_check(place.opinion == -1, "a closed road is not")


func _test_raids() -> void:
	var world := _world(6)
	var state := world.state
	var raids := world.system.raids
	var place := state.region.places[0]
	place.opinion = _numbers.war_opinion
	for day in range(raids.def.from_day, raids.def.from_day + 40):
		_day(world, day)
		raids.on_new_day()
		if raids.raid != null:
			break
	_check(raids.raid != null and raids.raid.place == place.id, "the village sends raiders")
	_check(raids.raid.kinds.size() >= _numbers.war_raid_size_min, "more of them at war")
	var again := Raid.from_dictionary(JSON.parse_string(JSON.stringify(raids.raid.to_dictionary())))
	_check(again.place == place.id, "who sent them is saved")
	raids.raid.stage = Raid.Stage.ATTACKING
	var jailed := state.bandits.prisoners.size()
	world.system.combat.enemy_beaten.emit(null)
	_check(state.bandits.prisoners.size() == jailed, "no prisoners from a village")
	var ended := raids.raid
	raids._on_battle_ended({"loaded": 0})
	_check(place.opinion == _numbers.war_opinion + 1, "driving them off helps")
	raids.raid = ended
	raids._on_battle_ended({"loaded": 2})
	_check(place.opinion == _numbers.war_opinion + 1, "losing does not")
	raids.raid = ended
	place.opinion = 0
	raids.arrive()
	_check(raids.raid == null and not world.system.combat.is_fighting(), "raiders turn back after peace")
	raids.raid = ended
	place.opinion = _numbers.war_opinion
	place.people = 0
	raids.arrive()
	_check(raids.raid == null and not world.system.combat.is_fighting(), "a dead village's raiders turn back")
	place.people = 10
	raids.raid = ended
	var centre := state.map.rect().get_center()
	world.system.combat.start_raid(ended.kinds, Vector2i(0, centre.y), centre)
	_check(world.system.combat.is_fighting(), "the raiders are on the map")
	state.treasury.add(_numbers.peace_price_war)
	_check(state.execute(PayForPeaceCommand.new(place.id)), "peace bought mid-raid")
	var enemies := world.system.combat.enemies()
	_check(enemies.all(func(e: Combatant) -> bool: return e.fleeing), "they run off")
	world.system.combat.retreat()
	_check(raids.raid == null and place.opinion == _numbers.peace_opinion, "no reward for a fight peace ended")


func _test_peace_and_save() -> void:
	var world := _world()
	var state := world.state
	var place := state.region.places[0]
	place.opinion = _numbers.war_opinion
	var command := PayForPeaceCommand.new(place.id)
	_check(not state.execute(command), "peace needs silver")
	state.treasury.add(_numbers.peace_price_war)
	_check(state.execute(command) and place.opinion == _numbers.peace_opinion and state.treasury.silver == 0, "bought")
	_check(not state.execute(PayForPeaceCommand.new(place.id)), "nothing left to buy")
	state.region.trade_day = 9
	var saved := {"region": state.region.to_dictionary(), "raids": {"raid": {"place": place.id}}}
	_check(SaveValidator.is_well_formed(saved), "a good save passes")
	saved["raids"]["raid"]["place"] = "x"
	_check(not SaveValidator.is_well_formed(saved), "a bad raid sender does not")
	var copy := RegionState.new()
	copy.read(JSON.parse_string(JSON.stringify(state.region.to_dictionary())))
	_check(copy.trade_day == 9 and copy.places[0].opinion == place.opinion, "saved")


func _check(passed: bool, what: String) -> void:
	if not passed:
		_failures += 1
		print("FAIL: " + what)

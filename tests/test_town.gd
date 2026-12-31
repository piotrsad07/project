extends SceneTree
## A scripted village grows from the first day to a Town in the real game, building the newest
## workplaces on the way, then the Town's own buildings. Slow: about five minutes.
## Run: bash .claude/scripts/godot_locked.sh --headless -s res://tests/test_town.gd

const TownVillage = preload("res://tests/town_village.gd")
const SEED := 3
## Seasons the village gets to become a Town, then to finish the Town's buildings.
const MAX_SEASONS_TO_TOWN := 24
const MAX_SEASONS_AFTER := 6

var _failures: int = 0


func _initialize() -> void:
	var village := TownVillage.new()
	await village.start(self, SEED, false, true)
	var state := village.state
	var season_hours := float(state.clock.def.hours_per_day * state.clock.def.season_catalog.days_per_year()) / 4.0

	for season in MAX_SEASONS_TO_TOWN:
		if village.is_town():
			break
		village.play(season_hours)
		print("season %d: %s, %d settlers | %s" % [season + 1, state.ranks.current_id,
				village.system.workers.size(), state.ranks.goal_text(village.system)])
	_check(village.is_town(), "the village became a Town %s" % state.ranks.goal_text(village.system))
	for id in ["tavern", "well", "orchard", "apiary", "chandler"]:
		_check(_finished(village, id), "it built the %s" % id)

	if village.is_town():
		_grant_hall(village)
		# No more raids: they would carry off the materials just granted.
		village.system.raids.def = village.system.raids.def.duplicate()
		village.system.raids.def.chance = 0.0
		for season in MAX_SEASONS_AFTER:
			village.play(season_hours)
			if ["great_hall", "statue", "bard_stage"].all(func(id: String) -> bool: return _finished(village, id)):
				break
		for id in ["great_hall", "statue", "bard_stage"]:
			_check(_finished(village, id), "it built the %s" % id)
	print(village.summary())
	_check(village.stuck_reports.is_empty(), "nobody stuck on one task %s" % str(village.stuck_reports.slice(0, 5)))
	village.close()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


## The one helping hand: two free large storehouses and the materials of the Town's buildings the
## scripted player can't make (it has no sawmill, brickworks, glassworks or stonemason). The
## settlers still carry the goods and build. The statue is already in its plan.
func _grant_hall(village: TownVillage) -> void:
	var store: BuildingDef = load("res://data/buildings/large_storehouse.tres")
	var added := 0
	village.state.research.done.append(&"great_stores")   # what unlocks the large storehouse
	var middle := village.state.buildings[0].grid_position
	for radius in range(4, 30):
		for dy in range(-radius, radius + 1):
			for dx in range(-radius, radius + 1):
				var cell := middle + Vector2i(dx, dy)
				if added < 2 and village.state.can_place(store, cell) and village._has_room(store, cell):
					village.state.add_building(store, cell)
					added += 1
	_check(added == 2, "found room for the two storehouses")
	var goods: Dictionary[ResourceDef, int] = {}
	for id in ["great_hall", "statue"]:
		var type: BuildingDef = load("res://data/buildings/%s.tres" % id)
		for resource in type.cost:
			goods[resource] = goods.get(resource, 0) + type.cost[resource]
	var command := AddResourcesCommand.new(goods)
	village.state.execute(command)
	_check(goods.keys().all(func(r: ResourceDef) -> bool: return command.stored.get(r, 0) == goods[r]),
			"all the materials fit")
	village._plan.insert(village._next, "great_hall")


func _finished(village: TownVillage, id: String) -> bool:
	return village.state.buildings.any(func(b: PlacedBuilding) -> bool:
		return String(b.type.id) == id and not b.is_under_construction())


func _check(condition: bool, message: String) -> void:
	print("%s: %s" % ["PASS" if condition else "FAIL", message])
	if not condition:
		_failures += 1

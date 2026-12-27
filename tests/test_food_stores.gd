extends SceneTree
## Salt, cold stores (ice house, cold cave, cellar) and the common pot.

var _failed := 0


func _init() -> void:
	var rules: GameRulesDef = load("res://data/game_rules.tres")
	var life: LifeDef = rules.life
	var storehouse: BuildingDef = load("res://data/buildings/storehouse.tres")
	var meat: ResourceDef = load("res://data/resources/meat.tres")
	var bread: ResourceDef = load("res://data/resources/bread.tres")
	var salt: ResourceDef = load("res://data/resources/salt.tres")
	var wood: ResourceDef = load("res://data/resources/wood.tres")

	var state := GameState.new(MapData.new(30, 30))
	state.rules = rules
	var store := state.add_building(storehouse, Vector2i(2, 2))

	store.storage.deposit(meat, 100)
	store.storage.deposit(bread, 100)
	store.storage.deposit(salt, 10)
	Spoilage.on_new_day(state, life)
	_check(state.stockpile.total(meat) == 100, "salt saves all 5 rotting meat (%d left)" % state.stockpile.total(meat))
	_check(state.stockpile.total(salt) == 8, "2 salt for 5 meat (%d left)" % state.stockpile.total(salt))
	_check(state.stockpile.total(bread) == 95, "bread takes no salt")
	state.stockpile.spend({salt: 8} as Dictionary[ResourceDef, int])
	Spoilage.on_new_day(state, life)
	_check(state.stockpile.total(meat) == 95, "no salt, meat rots")

	var cellar: BuildingDef = load("res://data/buildings/cellar.tres")
	var ice: BuildingDef = load("res://data/buildings/ice_house.tres")
	var cave: BuildingDef = load("res://data/buildings/cold_cave.tres")
	_check(not state.can_place(ice, Vector2i(14, 14)), "no ice house without water")
	_check(not state.can_place(cave, Vector2i(20, 20)), "no cold cave without a mountain")
	state.map.set_tile(17, 14, MapData.Tile.WATER)
	state.map.set_tile(20, 19, MapData.Tile.MOUNTAIN)
	_check(state.can_place(ice, Vector2i(14, 14)), "an ice house by water")
	_check(state.can_place(cave, Vector2i(20, 20)), "a cold cave by a mountain")

	state.add_building(cellar, Vector2i(10, 2))
	var one := Spoilage.rate(state, life)
	state.add_building(cellar, Vector2i(14, 2))
	_check(is_equal_approx(Spoilage.rate(state, life), one), "a second cellar adds nothing")
	state.add_building(ice, Vector2i(14, 14))
	state.add_building(cave, Vector2i(20, 20))
	_check(is_equal_approx(Spoilage.rate(state, life), 0.05 * 0.4 * 0.5 * 0.6), "each kind of cold store helps")

	var system := WorkerSystem.new(state, PathfindingService.new(state, load("res://data/terrain_catalog.tres")))
	for i in 5:
		system.spawn_worker_at(load("res://data/units/worker.tres"), Vector2i(8 + i, 9))
	state.life.charter.append(&"common_pot")
	_check(is_equal_approx(system.life.hunger_multiplier(), 1.0), "a pot without firewood stays cold")
	store.storage.deposit(wood, 10)
	_check(is_equal_approx(system.life.hunger_multiplier(), 0.8), "a lit pot makes food go further")
	system.life.tick(0.1)
	state.clock.total_hours += 24.0
	system.life.tick(0.1)
	_check(state.stockpile.total(wood) == 8, "5 settlers burn 2 wood a day (%d left)" % state.stockpile.total(wood))

	print("FAILED: %d" % _failed if _failed > 0 else "test_food_stores PASSED")
	quit(1 if _failed > 0 else 0)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failed += 1
		print("FAIL: " + what)

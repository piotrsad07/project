extends SceneTree
## Checks the sacred grove: where a new game grows it, who may fell it, its reward, what
## disturbs it, and saving it.
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_sacred_grove.gd

var _failures: int = 0
var _settler: UnitDef = load("res://data/units/worker.tres")
var _grove_def: GroveDef = load("res://data/grove.tres")
var _rules: GameRulesDef = load("res://data/game_rules.tres")
const TREE_CELL := Vector2i(6, 6)
const OTHER_CELL := Vector2i(8, 6)


func _initialize() -> void:
	WorkerProfiles.neutral_stats = true
	_test_new_game_grows_one()
	_test_woodcutters_leave_it()
	_test_drag_protects_it()
	_test_felling()
	_test_reward_and_quiet()
	_test_healing()
	_test_save()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


## A grass map with a two-tree grove.
func _make_state() -> GameState:
	var map := MapData.new(20, 14)
	map.set_tile(TREE_CELL.x, TREE_CELL.y, MapData.Tile.TREE)
	map.set_tile(OTHER_CELL.x, OTHER_CELL.y, MapData.Tile.TREE)
	var state := GameState.new(map)
	state.rules = GameRulesDef.new()
	state.rules.grove = _grove_def
	var cells: Array[Vector2i] = [TREE_CELL, OTHER_CELL]
	state.grove.plant(cells)
	return state


func _make_system(state: GameState) -> WorkerSystem:
	var service := PathfindingService.new(state, load("res://data/terrain_catalog.tres"))
	return WorkerSystem.new(state, service)


func _test_new_game_grows_one() -> void:
	var settings: MapSettings = load("res://data/default_map_settings.tres")
	var start: StartSettings = load("res://data/start_settings.tres")
	for map_seed in [12345, 1, 2, 3, 4]:
		var copy := settings.duplicate() as MapSettings
		copy.map_seed = map_seed
		var first := _new_game(copy, start)
		var again := _new_game(copy, start)
		var trees := first.grove.cells()
		_check(trees.size() == SacredGrove.SHAPE.size(), "seed %d grows a grove" % map_seed)
		_check(trees == again.grove.cells(), "seed %d grows it in the same place" % map_seed)
		_check(trees.all(func(cell: Vector2i) -> bool: return first.map.get_tile(cell.x, cell.y) == MapData.Tile.TREE),
				"seed %d: the grove is made of trees" % map_seed)
		_check(first.grove.mood() == SacredGrove.Mood.PEACE, "seed %d: the grove starts at peace" % map_seed)


func _new_game(settings: MapSettings, start: StartSettings) -> GameState:
	var state := GameState.new(MapGenerator.generate(settings))
	state.map_settings = settings
	state.rules = _rules
	var service := PathfindingService.new(state, load("res://data/terrain_catalog.tres"))
	var system := WorkerSystem.new(state, service)
	StartSetup.place(state, system, service, start)
	return state


func _test_woodcutters_leave_it() -> void:
	var state := _make_state()
	var system := _make_system(state)
	var trees := system.workplaces.trees
	_check(not trees.is_node(TREE_CELL), "woodcutters don't see grove trees")
	state.map.set_tile(2, 2, MapData.Tile.TREE)
	_check(trees.is_node(Vector2i(2, 2)), "ordinary trees are still chopped")


func _test_drag_protects_it() -> void:
	var state := _make_state()
	state.map.set_tile(2, 2, MapData.Tile.TREE)
	var wide := MarkClearingCommand.new(Rect2i(0, 0, 20, 14))
	_check(state.execute(wide) and wide.count == 1 and wide.grove_skipped == 2, "a wide drag skips the grove")
	_check(not state.clearing.has(TREE_CELL), "no grove tree is marked")
	var again := MarkClearingCommand.new(Rect2i(0, 0, 20, 14))
	_check(state.execute(again) and again.unmarked and state.clearing.size() == 0, "the next wide drag unmarks")
	var only := MarkClearingCommand.new(Rect2i(TREE_CELL, Vector2i.ONE))
	_check(state.execute(only) and only.grove_marked == 1 and state.clearing.has(TREE_CELL),
			"a drag on grove trees alone marks them")


func _test_felling() -> void:
	var state := _make_state()
	var system := _make_system(state)
	var worker := system.add_restored_worker(_settler, "Tess", Vector2i(6, 8), null)
	state.execute(MarkClearingCommand.new(Rect2i(TREE_CELL, Vector2i.ONE)))
	TestHelpers.run_until(system, func() -> bool: return not state.grove.is_sacred(), 60.0)
	_check(not state.grove.is_sacred() and state.grove.mood() == SacredGrove.Mood.FELLED, "felling one ends it")
	_check(not state.grove.has(TREE_CELL) and state.grove.has(OTHER_CELL), "the other tree stays")
	var pile := state.building_at(TREE_CELL)
	var wood: ResourceDef = load("res://data/resources/wood.tres")
	var logs := 0 if pile == null else pile.storage.get_amount(wood)
	_check(logs + worker.carried_amount == 45, "a grove tree gives triple wood (got %d)" % (logs + worker.carried_amount))
	var reason := state.grove.happiness_reason()
	_check(reason != null and reason.points == -15, "the village mourns")
	state.clock.total_hours += 24.0 * _grove_def.felled_days
	_check(state.grove.happiness_reason() == null, "mourning ends")


func _test_reward_and_quiet() -> void:
	var state := _make_state()
	_check(state.grove.happiness_reason().points == 8, "a grove at peace gives +8")
	for i in _grove_def.mature_days:
		state.grove.on_new_day()
	_check(state.grove.is_mature() and state.grove.happiness_reason().points == 12, "after a year +12")
	var house: BuildingDef = load("res://data/buildings/house.tres")
	var built := state.add_building(house, Vector2i(10, 8))
	_check(state.grove.mood() == SacredGrove.Mood.DISTURBED, "a building 3 tiles off disturbs it")
	_check(state.grove.happiness_reason() == null and not state.grove.heals_extra_today(), "no reward then")
	var days := state.grove.days_at_peace
	state.grove.on_new_day()
	_check(state.grove.days_at_peace == days, "disturbed days don't count")
	state.remove_building(built)
	_check(state.grove.mood() == SacredGrove.Mood.PEACE, "removing it brings peace back")
	state.add_building(house, Vector2i(14, 9))
	_check(state.grove.mood() == SacredGrove.Mood.PEACE, "a building farther off is fine")


func _test_healing() -> void:
	var state := _make_state()
	_check(not state.grove.heals_extra_today(), "a young grove doesn't heal")
	state.grove.days_at_peace = _grove_def.mature_days
	var extra := 0
	for day in 8:
		state.clock.total_hours = 24.0 * day
		extra += 1 if state.grove.heals_extra_today() else 0
	_check(extra == 2, "one extra day of healing in every four")


func _test_save() -> void:
	var state := _make_state()
	state.grove.days_at_peace = 5
	var copy := _make_state()
	copy.grove.read(JSON.parse_string(JSON.stringify(state.grove.to_dictionary())))
	_check(copy.grove.days_at_peace == 5 and copy.grove.cells().size() == 2 and copy.grove.is_sacred(),
			"the grove survives a save")
	copy.grove.read({})
	_check(not copy.grove.exists() and copy.grove.happiness_reason() == null, "an old save has no grove")
	_check(SaveValidator.is_well_formed({"grove": state.grove.to_dictionary()}), "the save shape is accepted")


func _check(condition: bool, label: String) -> void:
	if not condition:
		_failures += 1
		print("FAIL: ", label)

extends SceneTree
## Checks the world made of cells (rules only, no scene): WorldMap (which cells are owned, which
## can be merged, L shapes), the merge milestones and food cost in GameRulesDef, and MergeCellCommand.
## Run from the project folder:
##   Godot_v4.8-stable_win64_console.exe --headless --path . -s res://tests/test_world_cells.gd

var _failures: int = 0
var _food: ResourceDef = load("res://data/resources/food.tres")


func _initialize() -> void:
	_test_start_cell_only()
	_test_neighbours_can_merge_but_not_diagonals()
	_test_l_shapes_are_allowed()
	_test_bounds_cover_all_cells()
	_test_milestones_and_cost()
	_test_command_needs_a_neighbour()
	_test_command_needs_population()
	_test_command_needs_food()
	_test_command_pays_and_merges()
	_test_milestones_grow_with_every_merge()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _test_start_cell_only() -> void:
	var world := WorldMap.new()
	_check(world.count() == 1 and world.owns(Vector2i.ZERO), "the world starts with the cell 0,0 only")
	_check(world.merges_done() == 0, "no merges yet")
	_check(world.mergeable_cells().size() == 4, "the four edge neighbours of the start can be merged")


func _test_neighbours_can_merge_but_not_diagonals() -> void:
	var world := WorldMap.new()
	_check(world.can_merge(Vector2i(1, 0)) and world.can_merge(Vector2i(0, -1)), "an edge neighbour can be merged")
	_check(not world.can_merge(Vector2i(1, 1)), "a diagonal cell can't be merged")
	_check(not world.can_merge(Vector2i(2, 0)), "a cell two steps away can't be merged")
	_check(not world.can_merge(Vector2i.ZERO), "an owned cell can't be merged again")


func _test_l_shapes_are_allowed() -> void:
	var world := WorldMap.new()
	world.merge(Vector2i(1, 0))
	_check(world.can_merge(Vector2i(1, 1)), "after merging east, the cell south of it can be merged (L shape)")
	_check(world.can_merge(Vector2i(0, 1)), "the cell south of the start can be merged too")
	world.merge(Vector2i(1, 1))
	_check(world.count() == 3 and world.merges_done() == 2, "three cells owned after two merges")


func _test_bounds_cover_all_cells() -> void:
	var world := WorldMap.new()
	world.merge(Vector2i(-1, 0))
	world.merge(Vector2i(-1, 1))
	_check(world.cell_bounds() == Rect2i(-1, 0, 2, 2), "the bounds hold every owned cell (including negative ones)")


func _test_milestones_and_cost() -> void:
	var rules := load("res://data/game_rules.tres") as GameRulesDef
	_check(rules.merge_food != null and rules.merge_food_cost > 0, "the game rules set a food cost for merging")
	_check(rules.merge_cost().get(rules.merge_food, 0) == rules.merge_food_cost, "merge_cost holds that food and amount")
	_check(rules.merge_population_needed(0) == rules.merge_population_milestones[0], "the first merge needs the first milestone")
	_check(rules.merge_population_needed(1) > rules.merge_population_needed(0), "the second merge needs more settlers")
	_check(rules.merge_population_needed(999) == rules.merge_population_milestones[rules.merge_population_milestones.size() - 1],
			"after the last milestone, merges keep needing the last number")


func _test_command_needs_a_neighbour() -> void:
	var state := _state(1000)
	_check(not state.execute(MergeCellCommand.new(Vector2i(2, 2), 999)), "a far cell is refused")
	_check(not state.execute(MergeCellCommand.new(Vector2i.ZERO, 999)), "an owned cell is refused")
	_check(state.world.count() == 1 and state.stockpile.total(_food) == 1000, "nothing was paid or merged")


func _test_command_needs_population() -> void:
	var state := _state(1000)
	var needed := state.rules.merge_population_needed(0)
	_check(not state.execute(MergeCellCommand.new(Vector2i(1, 0), needed - 1)), "too few settlers: refused")
	_check(state.world.count() == 1, "the world did not grow")


func _test_command_needs_food() -> void:
	var state := _state(state_cost() - 1)
	_check(not state.execute(MergeCellCommand.new(Vector2i(1, 0), 999)), "not enough food: refused")
	_check(state.world.count() == 1, "the world did not grow")


func _test_command_pays_and_merges() -> void:
	var state := _state(1000)
	var merged: Array[Vector2i] = []
	state.world.cell_merged.connect(func(cell: Vector2i) -> void: merged.append(cell))
	var needed := state.rules.merge_population_needed(0)
	_check(not state.execute(MergeCellCommand.new(Vector2i(1, 0), needed)), "unscouted land: refused")
	state.world.mark_scouted(Vector2i(1, 0))
	_check(state.execute(MergeCellCommand.new(Vector2i(1, 0), needed)), "enough settlers and food: merged")
	_check(state.world.owns(Vector2i(1, 0)), "the cell is owned now")
	_check(state.stockpile.total(_food) == 1000 - state_cost(), "the food was paid")
	_check(merged == [Vector2i(1, 0)], "cell_merged was sent once")


func _test_milestones_grow_with_every_merge() -> void:
	var state := _state(1000)
	var first := state.rules.merge_population_needed(0)
	var second := state.rules.merge_population_needed(1)
	state.world.mark_scouted(Vector2i(1, 0))
	state.world.mark_scouted(Vector2i(1, 1))
	state.execute(MergeCellCommand.new(Vector2i(1, 0), first))
	_check(not state.execute(MergeCellCommand.new(Vector2i(1, 1), first)), "the second merge needs the second milestone")
	_check(state.execute(MergeCellCommand.new(Vector2i(1, 1), second)), "with the second milestone it works (L shape)")


func state_cost() -> int:
	return (load("res://data/game_rules.tres") as GameRulesDef).merge_food_cost


## A game state with the real rules and `food` rations in stock.
func _state(food: int) -> GameState:
	var state := StateFactory.with_goods(MapData.new(8, 8), {_food: food})
	state.rules = load("res://data/game_rules.tres")
	return state


func _check(condition: bool, label: String) -> void:
	print(("PASS: " if condition else "FAIL: ") + label)
	if not condition:
		_failures += 1

extends SceneTree
## Parchment letters, rules only: the letter files, when a letter arrives, what an answer costs
## and gives, newcomers needing beds, overflow goods, village effects and the save round trip.
## Run: bash .claude/scripts/godot_locked.sh --headless -s res://tests/test_letters.gd

var _failures: int = 0
var _catalog: LetterCatalog = load("res://data/letter_catalog.tres")
var _wood: ResourceDef = load("res://data/resources/wood.tres")
var _stone: ResourceDef = load("res://data/resources/stone.tres")
var _bread: ResourceDef = load("res://data/resources/bread.tres")


func _initialize() -> void:
	_test_letter_files()
	_test_arrival_day_and_hour()
	_test_every_letter_before_repeats()
	_test_cost_and_reward()
	_test_cannot_afford()
	_test_newcomers_need_beds()
	_test_village_effect()
	_test_save_round_trip()
	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _check(condition: bool, message: String) -> void:
	print("%s: %s" % ["PASS" if condition else "FAIL", message])
	if not condition:
		_failures += 1


func _state(goods: Dictionary[ResourceDef, int] = {}) -> GameState:
	var map := MapData.new(20, 20)
	var state := StateFactory.with_goods(map, goods)
	state.clock = GameClock.new(load("res://data/game_clock.tres"))
	state.letters.catalog = _catalog
	state.letters.rng.seed = 1
	return state


func _set_time(state: GameState, day: int, hour: int) -> void:
	state.clock.total_hours = float((day - 1) * state.clock.def.hours_per_day + hour)


func _command(state: GameState, index: int) -> AnswerLetterCommand:
	var service := PathfindingService.new(state, load("res://data/terrain_catalog.tres"))
	var system := WorkerSystem.new(state, service)
	return AnswerLetterCommand.new(index, system, service, load("res://data/units/worker.tres"))


func _test_letter_files() -> void:
	_check(_catalog.letters.size() == 6, "there are six letters")
	var ids: Dictionary = {}
	for letter in _catalog.letters:
		ids[letter.id] = true
		var free := letter.choices.any(func(c: LetterChoiceDef) -> bool: return c.cost.is_empty() and c.newcomers == 0)
		var told := letter.choices.all(func(c: LetterChoiceDef) -> bool: return not c.story.is_empty() and not c.label.is_empty())
		_check(free and told and letter.choices.size() >= 2 and not letter.body.is_empty(),
				"%s has text, 2+ answers, a free one and a story for each" % letter.id)
	_check(ids.size() == _catalog.letters.size(), "letter ids are unique")


func _test_arrival_day_and_hour() -> void:
	var state := _state()
	_set_time(state, 2, 12)
	_check(not state.letters.update(state.clock), "no letter before day 3")
	_set_time(state, 3, 6)
	_check(not state.letters.update(state.clock), "no letter early in the morning")
	_set_time(state, 3, 22)
	_check(not state.letters.update(state.clock), "no letter at night")
	_set_time(state, 3, 9)
	_check(state.letters.update(state.clock) and state.letters.waiting() != null, "a letter arrives on day 3 at 09:00")
	_check(not state.letters.update(state.clock), "only one letter waits at a time")
	state.letters.close_waiting(3)
	_check(state.letters.next_day >= 7 and state.letters.next_day <= 9, "the next one is due 4 to 6 days later")


func _test_every_letter_before_repeats() -> void:
	var state := _state()
	var got: Dictionary = {}
	var day := 3
	var previous: StringName = &""
	var doubles := false
	for i in 18:
		_set_time(state, day, 10)
		state.letters.update(state.clock)
		doubles = doubles or state.letters.waiting_id == previous
		previous = state.letters.waiting_id
		if i < 6:
			got[previous] = true
		state.letters.close_waiting(day)
		day = state.letters.next_day
	_check(got.size() == 6, "all six letters come before any repeats")
	_check(not doubles, "the same letter never comes twice in a row")


func _test_cost_and_reward() -> void:
	var state := _state({_wood: 50})
	state.letters.waiting_id = &"peddlers_offer"
	var told: Array[String] = []
	state.letter_answered.connect(func(_l: LetterDef, c: LetterChoiceDef, _a: Array[Worker]) -> void: told.append(c.story))
	_check(state.execute(_command(state, 0)), "the peddler's stone can be bought")
	_check(state.stockpile.total(_wood) == 35 and state.stockpile.total(_stone) == 10, "15 wood paid, 10 stone received")
	_check(state.letters.waiting() == null and told.size() == 1, "the letter is put away and its story is told")
	_check(not state.execute(_command(state, 0)), "it can't be answered twice")


func _test_cannot_afford() -> void:
	var state := _state({_wood: 5})
	state.letters.waiting_id = &"peddlers_offer"
	var command := _command(state, 0)
	_check(not state.execute(command) and state.stockpile.total(_wood) == 5, "too little wood: nothing happens")
	_check(command.unavailable_reason(state, state.letters.waiting().choices[0]).contains("10 wood"), "the reason says what is short")
	_check(not state.execute(_command(state, 7)), "an answer that doesn't exist is refused")
	_check(state.execute(_command(state, 2)), "the free answer always works")

	# With no storehouse at all the reward waits in a pile on the ground.
	var bare := GameState.new(MapData.new(20, 20))
	bare.letters.catalog = _catalog
	var pile_type: BuildingDef = load("res://data/buildings/pile.tres")
	bare.add_pile(pile_type, Vector2i(3, 3), 0, {_bread: 10})
	bare.letters.waiting_id = &"old_mason"
	_check(bare.execute(_command(bare, 0)), "the mason can be fed from a pile")
	_check(bare.stockpile.total(_stone) == 20, "the stone lies in a new pile")


func _test_newcomers_need_beds() -> void:
	var state := _state()
	state.letters.waiting_id = &"family_asks"
	_check(not state.execute(_command(state, 0)), "a family can't come without free beds")
	state.add_building(load("res://data/buildings/house.tres"), Vector2i(5, 5))
	var command := _command(state, 0)
	_check(state.execute(command), "with a house they can")
	_check(command.arrived.size() == 2 and command.arrived.all(func(w: Worker) -> bool: return w.home != null), "both arrive and have a bed")


func _test_village_effect() -> void:
	var state := _state({_wood: 20})
	state.letters.waiting_id = &"fence_quarrel"
	state.execute(_command(state, 0))
	_check(is_equal_approx(state.effects.bonus(Stats.WORK_SPEED), 0.1), "a new fence: 10% faster work")
	var days := 3 * state.clock.def.hours_per_day
	_check(is_equal_approx(state.effects.until_hours(&"letter_fence_quarrel"), state.clock.total_hours + days), "for three days")


func _test_save_round_trip() -> void:
	var box := LetterBox.new()
	box.waiting_id = &"old_mason"
	box.next_day = 9
	box.seen = [&"old_mason", &"fence_quarrel"]
	var loaded := LetterBox.new()
	SaveLetterSerializer.apply(JSON.parse_string(JSON.stringify(SaveLetterSerializer.write(box))), loaded)
	_check(loaded.waiting_id == &"old_mason" and loaded.next_day == 9 and loaded.seen == box.seen, "the letter box survives saving")
	var old := LetterBox.new()
	SaveLetterSerializer.apply({}, old)
	_check(old.waiting_id == &"" and old.next_day == 0 and old.seen.is_empty(), "older saves load with an untouched box")

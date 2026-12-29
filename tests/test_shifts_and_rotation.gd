extends SceneTree
## Work hours (length and shift combine, commands, copy) and a farm's crop rotation rules.
## Run: godot --headless -s res://tests/test_shifts_and_rotation.gd

var _failures := 0


func _initialize() -> void:
	var def: DailyRoutineDef = load("res://data/daily_routine.tres")
	_check(def.hours_for(0, 0) == Vector3i(6, 20, 22), "normal hours")
	_check(def.hours_for(1, 1) == Vector3i(7, 24, 24), "long late shift")
	_check(def.hours_for(1, -1) == Vector3i(3, 20, 20), "long early shift")
	_check(def.hours_for(-1, 0) == Vector3i(7, 18, 22), "short day")

	var state := GameState.new(MapData.new(40, 40))
	state.clock = GameClock.new(load("res://data/game_clock.tres"))
	var routine := DailyRoutine.new(def, state, null, [] as Array[Worker])
	var worker := Worker.new(load("res://data/units/worker.tres"), null, Vector2i.ZERO)
	var place := PlacedBuilding.new(load("res://data/buildings/woodcutter.tres"), Vector2i.ZERO)
	worker.workplace = place
	place.hours_length = 1
	place.hours_shift = 1
	state.clock.total_hours = 23.0
	_check(state.clock.hour() == 23, "the clock reads 23")
	_check(routine.phase(worker) == DailyRoutine.Phase.WORK, "a long late shift works at 23")
	_check(routine.phase() == DailyRoutine.Phase.NIGHT, "the village is asleep at 23")

	var work: FarmWork = load("res://data/work/farm.tres")
	var farm := PlacedBuilding.new(load("res://data/buildings/farmhouse.tres"), Vector2i(5, 5))
	state.buildings.append(farm)
	_check(not SetRotationCommand.new(farm, [work.crops[0]]).is_valid(state), "one crop is no rotation")
	_check(state.execute(SetRotationCommand.new(farm, work.crops)), "all crops rotate")
	var season := load("res://data/seasons/spring.tres") as SeasonDef
	var cell := Vector2i(1, 1)
	var sown: Array[CropDef] = []
	for i in 4:
		sown.append(work.crop_to_plant(farm, cell, state.fields, season))
		state.fields._last_crop[cell] = sown[i].id
	var turns: Array[CropDef] = [work.crops[0], work.crops[1], work.crops[2], work.crops[0]]
	_check(sown == turns, "the crops take turns")
	_check(state.execute(SetCropCommand.new(farm, work.crops[0])) and farm.rotation.is_empty(), "one crop ends it")

	print("ALL TESTS PASSED" if _failures == 0 else "%d TEST(S) FAILED" % _failures)
	quit(1 if _failures > 0 else 0)


func _check(condition: bool, label: String) -> void:
	if not condition:
		_failures += 1
	print(("PASS: " if condition else "FAIL: ") + label)

extends SceneTree
## Pens: a herd comes with the pen, eats once a day, gives goods when tended, starves without
## feed, asks haulers for wheat, survives saving and goes with the pen.

var _failed := 0


func _init() -> void:
	WorkerProfiles.neutral_stats = true
	var coop: BuildingDef = load("res://data/buildings/chicken_coop.tres")
	var wheat: ResourceDef = load("res://data/resources/wheat.tres")
	var eggs: ResourceDef = load("res://data/resources/eggs.tres")
	var state := GameState.new(MapData.new(24, 24))
	var system := WorkerSystem.new(state, PathfindingService.new(state, load("res://data/terrain_catalog.tres")))
	var pen := state.add_building(coop, Vector2i(4, 4))
	var herd := pen.herd
	_check(herd != null and herd.count == 2, "the pen comes with two chickens")
	for name in ["chicken_coop", "sheep_pen", "cow_pen"]:
		var made: ResourceDef = (load("res://data/buildings/%s.tres" % name) as BuildingDef).output
		for warehouse in ["storehouse", "large_storehouse"]:
			var room: int = (load("res://data/buildings/%s.tres" % warehouse) as BuildingDef).storage.get(made, 0)
			_check(room > 0, "%s can keep %s" % [warehouse, made.id])

	system.plan_jobs()
	_check(pen.status == "No herder", "it says it needs a herder (%s)" % pen.status)
	var store := state.add_building(load("res://data/buildings/storehouse.tres"), Vector2i(12, 4))
	store.storage.deposit(wheat, 40)
	system.plan_jobs()
	_check(system.board.open_jobs().is_empty(), "no herder, no feed brought")
	var worker := system.spawn_worker_at(load("res://data/units/worker.tres"), Vector2i(8, 12))
	_check(state.execute(AssignWorkerCommand.new(worker, pen)), "a herder is assigned")
	system.plan_jobs()
	_check(not system.board.open_jobs().is_empty(), "feed is asked for")

	pen.storage.deposit(wheat, 10)
	herd.type = herd.type.duplicate()
	herd.type.breed_chance = 0.0
	herd.care = herd.type.care_seconds
	system.herds.new_day()
	_check(pen.storage.available_to_take(wheat) == 8, "two chickens eat two wheat")
	_check(pen.storage.available_to_take(eggs) == 4, "and lay four eggs (%d)" % pen.storage.available_to_take(eggs))
	system.herds.new_day()
	_check(pen.storage.available_to_take(eggs) == 4, "untended chickens give nothing")
	herd.care = herd.type.care_seconds / 2.0
	system.herds.new_day()
	_check(pen.storage.available_to_take(eggs) == 6, "half the care, half the eggs")

	herd.type.breed_chance = 1.0
	herd.care = 1.0
	system.herds.new_day()
	_check(herd.count == 3, "a fed herd breeds")

	pen.storage.remove_available(wheat, 100)
	for day in herd.type.starve_days:
		system.herds.new_day()
	_check(herd.count == 2 and pen.status == "Needs wheat", "a starved herd loses one (%d, %s)" % [herd.count, pen.status])

	herd.pending = 0.5
	var saved: Variant = JSON.parse_string(JSON.stringify(herd.to_dictionary()))
	var copy := Herd.new(coop.herd)
	copy.read(saved)
	_check(copy.count == 2 and is_equal_approx(copy.pending, 0.5), "the herd survives saving")
	_check(Herd.spots(pen, 4).all(func(at: Vector2) -> bool: return Rect2(4, 4, 3, 3).has_point(at)), "animals stand inside the pen")
	herd.care = herd.type.care_seconds
	pen.storage.deposit(wheat, 10)
	var eggs_before := pen.storage.available_to_take(eggs)
	var wheat_before := pen.storage.available_to_take(wheat)
	state.remove_building(pen)
	system.herds.new_day()
	_check(pen.storage.available_to_take(eggs) == eggs_before and pen.storage.available_to_take(wheat) == wheat_before,
			"a removed pen's herd no longer eats or lays")
	HerdSystem.lose_herd(pen)
	_check(herd.count == 0, "the herd can be lost")
	print("FAILED: %d" % _failed if _failed > 0 else "test_herds PASSED")
	quit(1 if _failed > 0 else 0)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failed += 1
		print("FAIL: " + what)

extends "res://tests/sweep_base.gd"
## Overnight sweep, storage and stockpile (the game's inventory): caps, conservation under many
## random moves (fixed seeds), full-store rejection and upgrade capacity changes.

const SEEDS := 40
const STEPS := 500

var _wood: ResourceDef = load("res://data/resources/wood.tres")
var _stone: ResourceDef = load("res://data/resources/stone.tres")


func _run() -> void:
	test("random_moves_keep_caps_and_conserve_goods", _fuzz_storage)
	test("zero_and_negative_requests_change_nothing", _bad_amounts)
	test("full_store_rejects_everything", _full)
	test("smaller_capacity_loses_nothing", _shrink)
	test("add_and_spend_conserve_across_warehouses", _fuzz_stockpile)
	test("spend_is_all_or_nothing", _all_or_nothing)


func _fuzz_storage() -> void:
	for seed_value in SEEDS:
		var rng := RandomNumberGenerator.new()
		rng.seed = seed_value
		var cap := rng.randi_range(1, 60)
		var store := BuildingStorage.new({_wood: cap} as Dictionary[ResourceDef, int])
		var inside := 0
		var takes: Array[int] = []
		var gives: Array[int] = []
		for step in STEPS:
			var amount := rng.randi_range(-3, 25)
			match rng.randi_range(0, 7):
				0:
					inside += store.deposit(_wood, amount)
				1:
					inside -= store.remove_available(_wood, amount)
				2:
					if store.reserve_take(_wood, amount):
						takes.append(amount)
				3:
					if store.reserve_space(_wood, amount):
						gives.append(amount)
				4:
					if not takes.is_empty():
						var taken: int = takes.pop_back()
						store.take_reserved(_wood, taken)
						inside -= taken
				5:
					if not takes.is_empty():
						store.cancel_reserved_take(_wood, takes.pop_back())
				6:
					if not gives.is_empty():
						var given: int = gives.pop_back()
						store.receive_reserved(_wood, given)
						inside += given
				7:
					if not gives.is_empty():
						store.cancel_reserved_space(_wood, gives.pop_back())
			var held := store.get_amount(_wood)
			if held != inside or held < 0 or held > cap or store.available_to_take(_wood) < 0 or store.free_space(_wood) < 0:
				check(false, "seed %d step %d cap %d: held %d expected %d available %d free %d" % [
						seed_value, step, cap, held, inside, store.available_to_take(_wood), store.free_space(_wood)])
				return


func _bad_amounts() -> void:
	var store := BuildingStorage.new({_wood: 10} as Dictionary[ResourceDef, int])
	store.deposit(_wood, 5)
	for amount in [0, -1, -1000000]:
		check(store.deposit(_wood, amount) == 0, "deposit %d" % amount)
		check(store.remove_available(_wood, amount) == 0, "remove %d" % amount)
		check(not store.reserve_take(_wood, amount), "reserve_take %d" % amount)
		check(not store.reserve_space(_wood, amount), "reserve_space %d" % amount)
	check(store.get_amount(_wood) == 5, "amount changed")
	check(store.deposit(_stone, 5) == 0, "held a resource it has no room for")


func _full() -> void:
	var store := BuildingStorage.new({_wood: 10} as Dictionary[ResourceDef, int])
	check(store.deposit(_wood, 25) == 10, "did not fill to the cap")
	check(store.deposit(_wood, 1) == 0, "went over the cap")
	check(not store.reserve_space(_wood, 1), "promised room in a full store")


func _shrink() -> void:
	var store := BuildingStorage.new({_wood: 50} as Dictionary[ResourceDef, int])
	store.deposit(_wood, 40)
	store.set_capacity({_wood: 10} as Dictionary[ResourceDef, int])
	check(store.get_amount(_wood) == 40 and store.free_space(_wood) == 0, "goods lost or negative room")
	check(store.remove_available(_wood, 100) == 40, "could not take the goods out")


func _warehouse(cap: int, at: int) -> PlacedBuilding:
	var type := BuildingDef.new()
	type.is_warehouse = true
	type.storage = {_wood: cap, _stone: cap} as Dictionary[ResourceDef, int]
	return PlacedBuilding.new(type, Vector2i(at, 0))


func _fuzz_stockpile() -> void:
	for seed_value in SEEDS:
		var rng := RandomNumberGenerator.new()
		rng.seed = seed_value
		var stockpile := StockpileService.new()
		for i in rng.randi_range(1, 4):
			stockpile.on_building_placed(_warehouse(rng.randi_range(0, 40), i * 4))
		var expected := 0
		for step in STEPS:
			var amount := rng.randi_range(0, 30)
			var goods := {_wood: amount} as Dictionary[ResourceDef, int]
			if rng.randi_range(0, 1) == 0:
				var left := stockpile.add(goods)
				expected += amount - left.get(_wood, 0)
			elif stockpile.spend(goods):
				expected -= amount
			if stockpile.total(_wood) != expected:
				check(false, "seed %d step %d: total %d expected %d" % [seed_value, step, stockpile.total(_wood), expected])
				return


func _all_or_nothing() -> void:
	var stockpile := StockpileService.new()
	stockpile.on_building_placed(_warehouse(20, 0))
	stockpile.add({_wood: 10, _stone: 3} as Dictionary[ResourceDef, int])
	check(not stockpile.spend({_wood: 5, _stone: 4} as Dictionary[ResourceDef, int]), "spent without enough stone")
	check(not stockpile.spend({_wood: -5} as Dictionary[ResourceDef, int]), "negative cost accepted")
	var negative := {_wood: -5} as Dictionary[ResourceDef, int]
	check(stockpile.add(negative) == negative, "negative add stored")
	check(stockpile.total(_wood) == 10 and stockpile.total(_stone) == 3, "totals changed")

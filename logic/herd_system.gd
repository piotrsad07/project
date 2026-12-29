class_name HerdSystem
extends RefCounted
## The rules of pens: herders look after the animals, and once a day the herd eats, gives its
## goods, breeds or starves. WorkerSystem owns it and ticks it.

var rng := RandomNumberGenerator.new()
var _state: GameState
var _system: WorkerSystem
var _last_day: int = 0
## Animals each meadow has already fed today.
var _grazed: Dictionary[PlacedBuilding, int] = {}


func _init(state: GameState, system: WorkerSystem) -> void:
	_state = state
	_system = system
	rng.randomize()
	state.building_removed.connect(lose_herd)
	system.worker_removed.connect(_on_worker_removed)


func tick(delta: float) -> void:
	for building in _state.buildings:
		if building.herd == null or building.is_under_construction() or _state.orders.is_stopped(building):
			continue
		for worker in _system.workers_inside(building):
			var progress := worker.work_progress(delta)
			if progress > 0.0:
				building.herd.care += progress
				building.herd.care_yield = maxf(building.herd.care_yield, worker.stat(Stats.YIELD))
	_update_riders()
	var day := _state.clock.day()
	if _last_day == 0:
		_last_day = day   # a new or loaded game: today isn't over yet
	while _last_day < day:
		_last_day += 1
		new_day()


## Riders give up horses that died, and walk while their horse is hungry.
func _update_riders() -> void:
	for worker in _system.workers:
		if worker.mount == null:
			continue
		var herd := worker.mount.herd
		if herd.riders.size() > herd.count:
			herd.remove_rider(worker)
		else:
			worker.refresh_move_speed()


func _on_worker_removed(worker: Worker) -> void:
	if worker.mount != null:
		worker.mount.herd.remove_rider(worker)


## One day passes for every pen.
func new_day() -> void:
	_grazed.clear()
	for building in _state.buildings:
		if building.herd != null and not building.is_under_construction():
			_feed_and_grow(building)


func _feed_and_grow(building: PlacedBuilding) -> void:
	var herd := building.herd
	var def := herd.type
	var fed := herd.count
	if def.feed != null and def.feed_per_day > 0:
		var grazing := _graze(building, herd.count)
		var from_store := mini(herd.count - grazing,
				int(float(building.storage.available_to_take(def.feed)) / def.feed_per_day))
		var eaten := building.storage.remove_available(def.feed, from_store * def.feed_per_day)
		_state.ledger.record(DailyLedger.USED, def.feed, eaten)
		fed = grazing + from_store
	var stopped := _state.orders.is_stopped(building)
	if not stopped:
		_give_product(building, fed)
	if fed < herd.count:
		herd.hungry_days += 1
		if herd.hungry_days >= def.starve_days:
			herd.hungry_days = 0
			herd.count -= 1
	else:
		herd.hungry_days = 0
		var tended := def.product == null or herd.care > 0.0
		if tended and not stopped and herd.count >= 2 and herd.count < def.max_count and rng.randf() < def.breed_chance:
			herd.count += 1
	_give_manure(building, fed)
	herd.care = 0.0
	herd.care_yield = 1.0
	update_status(building)


## Goods for the fed animals, less if the herder did not work long enough.
func _give_product(building: PlacedBuilding, fed: int) -> void:
	var herd := building.herd
	var def := herd.type
	if def.product == null or fed <= 0 or herd.care <= 0.0:
		return
	var tended := 1.0 if def.care_seconds <= 0.0 else minf(herd.care / def.care_seconds, 1.0)
	herd.pending += fed * def.product_per_day * tended * herd.care_yield
	var whole := floori(herd.pending)
	herd.pending -= whole
	var stored := building.storage.add_produced(def.product, whole)
	_state.ledger.record(DailyLedger.MADE, def.product, stored)
	var herders := _state.assigned_workers(building)
	var herder: Worker = null if herders.is_empty() else herders[_state.clock.day() % herders.size()]
	ProducedGoods.record(_state, building, herder, def.product, stored)


## Fed animals leave manure, herder or not.
func _give_manure(building: PlacedBuilding, fed: int) -> void:
	var herd := building.herd
	var manure := _state.fields.soil.manure
	if manure == null or herd.type.manure_per_day <= 0.0:
		return
	herd.manure_pending += fed * herd.type.manure_per_day
	var whole := floori(herd.manure_pending)
	herd.manure_pending -= whole
	var stored := building.storage.add_produced(manure, whole)
	_state.ledger.record(DailyLedger.MADE, manure, stored)
	ProducedGoods.record(_state, building, null, manure, stored)


## Meadows in reach of the pen that have grass this season.
func meadows_near(pen: PlacedBuilding) -> Array[PlacedBuilding]:
	var season := _state.clock.season()
	var result: Array[PlacedBuilding] = []
	for meadow in _state.buildings:
		if meadow.type.grazing_capacity > 0 and not meadow.is_under_construction() \
				and not meadow.type.rests_in_season(season) \
				and meadow.footprint_centre().distance_to(pen.footprint_centre()) <= meadow.type.graze_radius:
			result.append(meadow)
	return result


## How many of `animals` eat grass today; each meadow only feeds so many.
func _graze(pen: PlacedBuilding, animals: int) -> int:
	var fed := 0
	for meadow in meadows_near(pen):
		var room: int = meadow.type.grazing_capacity - _grazed.get(meadow, 0)
		var taken := mini(room, animals - fed)
		if taken > 0:
			_grazed[meadow] = _grazed.get(meadow, 0) + taken
			fed += taken
	return fed


## What is wrong with a pen, shown above it.
func update_status(building: PlacedBuilding) -> void:
	var herd := building.herd
	var text := ""
	if herd.count <= 0:
		text = "No animals"
	elif herd.type.product != null and _state.assigned_workers(building).is_empty():
		text = "No herder"
	elif herd.type.feed != null and building.storage.available_to_take(herd.type.feed) < herd.type.feed_per_day \
			and meadows_near(building).is_empty():
		text = "Needs " + herd.type.feed.display_name.to_lower()
	building.set_status(text)


## The pen's animals are gone: it was removed, or burned but still stands. Riders walk again.
static func lose_herd(building: PlacedBuilding) -> void:
	if building.herd == null:
		return
	building.herd.count = 0
	for worker in building.herd.riders.duplicate():
		building.herd.remove_rider(worker)
	building.herd.pending = 0.0

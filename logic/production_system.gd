class_name ProductionSystem
extends RefCounted
## Buildings that make things over time (with or without a recipe) and research study.
## WorkerSystem owns it and ticks it. No nodes.

var _state: GameState
var _system: WorkerSystem
var _timers: Dictionary[PlacedBuilding, float] = {}
## building -> batches credited so far (not saved)
var _turns: Dictionary[PlacedBuilding, int] = {}
## The dice for quality. Set rng.seed in tests.
var rng := RandomNumberGenerator.new()


func _init(state: GameState, system: WorkerSystem) -> void:
	_state = state
	_system = system
	rng.randomize()


## Drops the saved-up time of a building that is gone.
func forget(building: PlacedBuilding) -> void:
	_timers.erase(building)
	_turns.erase(building)


## Settlers sharing a workshop are credited with its batches in turn; null if nobody is inside.
func _next_maker(building: PlacedBuilding) -> Worker:
	var inside := _system.workers_inside(building)
	if inside.is_empty():
		return null
	var turn: int = _turns.get(building, 0)
	_turns[building] = turn + 1
	return inside[turn % inside.size()]


func _store_made(building: PlacedBuilding, maker: Worker, resource: ResourceDef, amount: int) -> void:
	var stored := building.storage.add_produced(resource, amount)
	_state.ledger.record(DailyLedger.MADE, resource, stored)
	ProducedGoods.record(_state, building, maker, resource, stored)


## Buildings with a `production` make `amount` of their `output` every `interval_seconds`.
## A building with worker slots only produces while assigned workers are inside; each one adds
## its own work speed (skill, traits, hunger) and trains its skill. A building with recipe
## `inputs` (sawmill) only works while all of them are inside and its output has room, and uses
## them up each cycle; otherwise its status says why and the timer waits.
func tick(delta: float) -> void:
	for building in _state.buildings:
		var def := building.type
		if def.has_bard and not building.is_under_construction() and not building.work_paused:
			for worker in _system.workers_inside(building):
				worker.work_progress(delta)   # playing trains Music
		var production := building.recipe()
		if building.is_under_construction() or def.output == null or production == null or production.interval_seconds <= 0.0:
			continue
		if _state.orders.is_stopped(building):
			building.set_stop_reason(_state.orders.stop_reason(building))
			continue   # the timer waits
		building.set_stop_reason("")
		if not def.rests_in.is_empty():
			var resting := def.rests_in_season(_state.clock.season())
			building.set_status(def.rest_status if resting else "")
			if resting:
				continue
		var has_recipe := not production.inputs.is_empty()
		if has_recipe:
			var blocked := recipe_status(building)
			building.set_status(_shown_status(building, blocked) if not _state.assigned_workers(building).is_empty() else "")
			if blocked != "":
				continue   # missing inputs or output full: the timer waits
		if not has_recipe and (def.hunts or def.requires_deposit != null):
			# Nothing is killed or dug while there is no room for it.
			if building.storage.free_space(building.output()) == 0:
				building.set_status("Output full")
				continue
			if building.status == "Output full":
				building.set_status("")
		if def.hunts and _system.life.def() != null:
			var near := _state.life.animals.any(building.is_in_work_area)
			building.set_status("" if near else "No game nearby")
			if not near:
				continue
		var season := _state.clock.season()
		var ice := def.ice_amount > 0 and season != null and season.freezes_water
		if def.ice_amount > 0:
			building.set_status("Ice fishing" if ice else "")
		var progress := delta
		if def.worker_slots > 0:
			progress = 0.0
			for worker in _system.workers_inside(building):
				progress += worker.work_progress(delta)
			if def.wind_driven and _state.rules != null:
				var weather := WeatherService.today(_state.rules.weather, _state.clock)
				progress *= 1.0 if weather == null else weather.wind
			if progress <= 0.0:
				continue   # nobody inside: the timer waits
		var timer: float = _timers.get(building, 0.0) + progress
		while timer >= production.interval_seconds:
			if has_recipe and not _use_inputs(building):
				break
			timer -= production.interval_seconds
			var amount := def.ice_amount if ice else production.amount
			if def.hunts and _system.life.def() != null:
				if not Wildlife.hunt_in(_state, building):
					break
				amount += _system.life.def().dog_hunt_bonus if _state.life.dogs > 0 else 0
			if def.requires_deposit != null and building.storage.free_space(building.output()) > 0:
				amount = _state.underground.draw(building.cells(), def.requires_deposit, mini(amount, building.storage.free_space(building.output())))
				building.set_status("" if amount > 0 else "Deposit empty")
			var made := building.output()
			var dish := Dishes.pick(_state, building, amount)
			if dish != null:
				_state.ledger.record(DailyLedger.USED, dish.ingredient,
						building.storage.remove_available(dish.ingredient, dish.ingredient_amount))
				made = dish.dish
			var maker := _next_maker(building)
			if made.has_quality and maker != null:
				var level := maker.skills.level(maker.current_skill())
				for i in amount:   # each item rolls its own quality
					_store_made(building, maker, QualityGoods.roll(made, level, rng), 1)
			else:
				_store_made(building, maker, made, amount)
			for extra in production.extra_amounts:
				_store_made(building, maker, extra, production.extra_amounts[extra])
		# If the store is full or the inputs ran out, don't save up time for a burst later.
		if building.storage.free_space(building.output()) == 0 or (has_recipe and recipe_status(building) != ""):
			timer = minf(timer, production.interval_seconds)
		_timers[building] = timer


## "Needs wood" becomes "Wood held in reserve" when the reserve is why nothing (the good or a
## stand-in) is being brought. A delivery already on the way keeps the plain text.
func _shown_status(building: PlacedBuilding, blocked: String) -> String:
	for resource in building.recipe().inputs:
		if blocked != "Needs " + resource.display_name.to_lower():
			continue
		var accepted: Array = [resource] + resource.substitutes
		if _system.board.claimed_jobs().any(func(job: Job) -> bool:
				return job.target == building and accepted.has(job.resource)):
			return blocked
		var held: ResourceDef = null
		for good: ResourceDef in accepted:
			if _state.reserves.spare(_state.stockpile, good) > 0:
				return blocked
			if held == null and _state.reserves.of(good) > 0 and _state.stockpile.total(good) > 0:
				held = good
		if held != null:
			return "%s held in reserve" % held.display_name
	return blocked


## Scholars inside add research points to the active research and train their skill.
## With nothing picked they just wait.
func study(delta: float) -> void:
	_state.research.start_next()   # a queued research may have been waiting for its goods
	for building in _state.buildings:
		var rate := building.type.research_per_second
		if rate <= 0.0 or building.is_under_construction():
			continue
		if _state.orders.is_stopped(building):
			continue
		var staffed := not _state.assigned_workers(building).is_empty()
		var waiting := ""
		if staffed and _state.research.active == null:
			if not _state.research.queue.is_empty():
				waiting = "Research waiting for goods"
			elif _state.research.has_open():
				waiting = "No research picked"
		building.set_status(waiting)
		for worker in _system.workers_inside(building):
			if _state.research.active == null:
				break
			_state.research.add_points(worker.work_progress(delta) * rate)


## Why a building with a recipe can't work right now: "Needs wood" (the first missing input),
## "Output full", or "" when it can.
static func recipe_status(building: PlacedBuilding) -> String:
	var production := building.recipe()
	for resource in production.inputs:
		if _inputs_inside(building, resource) < production.inputs[resource]:
			return "Needs " + resource.display_name.to_lower()
	for good in [building.output()] + QualityGoods.variants(building.output()):
		if building.storage.free_space(good) < production.amount:
			return "Output full"
	return ""


## Uses up one cycle's inputs. False (and nothing used) if the recipe can't run.
func _use_inputs(building: PlacedBuilding) -> bool:
	if recipe_status(building) != "":
		return false
	var inputs := building.recipe().inputs
	for resource in inputs:
		var left := inputs[resource]
		for accepted in [resource] + resource.substitutes:   # the real input first, then stand-ins
			var taken := building.storage.remove_available(accepted, left)
			_state.ledger.record(DailyLedger.USED, accepted, taken)
			left -= taken
	return true


## How much of an input is inside, counting its substitutes (coal + charcoal).
static func _inputs_inside(building: PlacedBuilding, resource: ResourceDef) -> int:
	var total := building.storage.available_to_take(resource)
	for accepted in resource.substitutes:
		total += building.storage.available_to_take(accepted)
	return total

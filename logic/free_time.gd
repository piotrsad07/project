class_name FreeTime
extends RefCounted
## The rules of free time (numbers: FreeTimeDef): which pastime a settler picks, what gardens
## give in autumn and the winter tales by the fire. Owned by DailyRoutine. No nodes.

var def: FreeTimeDef
var _routine: DailyRoutine
var _state: GameState
var _service: PathfindingService


func _init(free_def: FreeTimeDef, routine: DailyRoutine, state_of_game: GameState, path_service: PathfindingService) -> void:
	def = free_def
	_routine = routine
	_state = state_of_game
	_service = path_service
	_state.clock.day_changed.connect(func(_day: int) -> void: _on_new_day())


func state() -> FreeTimeState:
	return _state.free_time


## A pastime for this settler now, or null to go home.
func pastime_for(worker: Worker) -> PastimeTask:
	if worker.is_child():
		return null
	var bath := _bath_for(worker)
	if bath != null:
		return bath
	var resting := _routine.rest_day and _routine.phase() == DailyRoutine.Phase.WORK
	if not resting and (_routine.phase() != DailyRoutine.Phase.EVENING
			or _routine.rng.randf() >= def.pastime_chance):
		return null
	var spots := _spots(worker)
	if spots.is_empty():
		return null
	var kind: PastimeTask.Kind
	if spots.has(PastimeTask.Kind.GARDEN) and _needs_tending(worker.home) \
			and _routine.rng.randf() < def.garden_chance:
		kind = PastimeTask.Kind.GARDEN
	else:
		var favourite := _favourite(worker)
		if favourite >= 0 and spots.has(favourite):
			kind = favourite as PastimeTask.Kind
		else:
			kind = spots.keys()[_routine.rng.randi() % spots.size()]
	return PastimeTask.new(kind, spots[kind], _routine, _service)


## An evening bath for a settler who has not had one lately, or null.
func _bath_for(worker: Worker) -> PastimeTask:
	var life := _life()
	if life == null or life.bath_fuel == null or _routine.phase() != DailyRoutine.Phase.EVENING \
			or _state.life.bathed_since(worker.settler_id, _state.clock.day() - life.bath_every_days):
		return null
	for building in _state.buildings:
		if building.type.bath_seats <= 0 or building.is_under_construction() \
				or _state.stockpile.total(life.bath_fuel) < life.bath_fuel_amount:
			continue
		var door := building.entrance_cell()
		var taken := _routine.workers.filter(func(w: Worker) -> bool:
			var task := w.task as PastimeTask
			return task != null and task.kind == PastimeTask.Kind.BATHE and task.spot == door).size()
		if taken < building.type.bath_seats and _reaches(worker, door) and _routine.rng.randf() < life.bath_chance:
			return PastimeTask.new(PastimeTask.Kind.BATHE, door, _routine, _service)
	return null


## The bath's fire is fed from the stores. No wood left = a cold tub, no good from it.
func _bathe(worker: Worker) -> void:
	var life := _life()
	var cost: Dictionary[ResourceDef, int] = {life.bath_fuel: life.bath_fuel_amount}
	if not _state.stockpile.spend(cost):
		return
	_state.ledger.record(DailyLedger.USED, life.bath_fuel, life.bath_fuel_amount)
	_state.life.bathed[worker.settler_id] = _state.clock.day()
	_routine.bathed.emit(worker, life.bath_happiness)


func _life() -> LifeDef:
	return _state.rules.life if _state.rules != null else null


func on_pastime(worker: Worker, kind: PastimeTask.Kind) -> void:
	if kind == PastimeTask.Kind.WATCH:
		return
	if kind == PastimeTask.Kind.BATHE:
		_bathe(worker)
		return
	if kind == PastimeTask.Kind.GARDEN and worker.home != null:
		state().tend(worker.home, _state.clock.day(), _style_of(worker))
	_routine.pastime_enjoyed.emit(worker)


## Calls the listeners to a tale if it is a winter evening without one yet.
func tick() -> void:
	var season := _state.clock.season()
	if season == null or season.id != def.story_season_id or _routine.gathering != null \
			or _routine.phase() != DailyRoutine.Phase.EVENING or state().last_story_day == _state.clock.day():
		return
	state().last_story_day = _state.clock.day()
	var teller := _teller()
	if teller == null:
		return
	var listeners: Array[Worker] = []
	listeners.assign(_routine.workers.filter(func(w: Worker) -> bool: return w != teller))
	if listeners.is_empty():
		return
	var door := teller.home.entrance_cell()
	listeners.sort_custom(func(a: Worker, b: Worker) -> bool:
		if a.is_child() != b.is_child():
			return a.is_child()
		return (a.tile - door).length_squared() < (b.tile - door).length_squared())
	var tale := EveningGathering.new(teller.home, "Listening to a tale", "Going to hear a tale")
	tale.leader_id = teller.settler_id
	tale.leader_label = "Telling a tale"
	tale.guest_ids.append(teller.settler_id)
	for listener in listeners.slice(0, def.story_listeners):
		tale.guest_ids.append(listener.settler_id)
	var teller_id := teller.settler_id
	tale.on_arrival = func(guest: Worker) -> void: _hear(guest, teller_id)
	_routine.call_gathering(tale)


## The oldest grown-up with a house (an elder whenever the village has one), or null.
func _teller() -> Worker:
	var best: Worker = null
	for worker in _routine.workers:
		if not worker.is_child() and worker.home != null and (best == null or worker.age > best.age):
			best = worker
	return best


## A child at the fire may catch a passion: the teller's, or else any the child lacks.
func _hear(child: Worker, teller_id: int) -> void:
	var limit: int = _state.rules.passion_limit if _state.rules != null else 3
	if not child.is_child() or def.story_passion == null or state().inspired.has(child.settler_id) \
			or child.skills.passions.size() >= limit or _routine.rng.randf() >= def.story_passion_chance:
		return
	var teller: Worker = null
	for worker in _routine.workers:
		if worker.settler_id == teller_id:
			teller = worker
	if teller == null or child.type.skills == null:
		return
	var lacking: Array = child.type.skills.skills.filter(func(candidate: SkillDef) -> bool:
		return candidate.category != SkillDef.Category.COMBAT and not child.skills.passions.has(candidate.id))
	var shared := lacking.filter(func(candidate: SkillDef) -> bool: return teller.skills.passions.has(candidate.id))
	var choices := lacking if shared.is_empty() else shared
	if choices.is_empty():
		return
	var skill: SkillDef = choices[_routine.rng.randi() % choices.size()]
	child.skills.passions[skill.id] = def.story_passion
	state().inspired.append(child.settler_id)
	child.refresh_move_speed()
	child.state_changed.emit()
	if _state.chronicle != null:
		_state.chronicle.add(&"story", def.story_text.format({"name": child.display_name,
				"teller": teller.display_name, "skill": skill.display_name.to_lower()}), [child, teller])


## Kind -> the tile to do it on, for what this settler can do now.
func _spots(worker: Worker) -> Dictionary:
	var spots := {}
	if worker.home != null:
		var door := worker.home.entrance_cell()
		if _reaches(worker, door):
			spots[PastimeTask.Kind.CARVE] = door
		var plot: Variant = state().spot_for(worker.home)
		if plot != null and _reaches(worker, plot):
			spots[PastimeTask.Kind.GARDEN] = plot
	var shore: Variant = _shore_near(worker)
	if shore != null:
		spots[PastimeTask.Kind.FISH] = shore
	return spots


func _reaches(worker: Worker, cell: Vector2i) -> bool:
	return worker.tile == cell or not _service.find_path(worker.tile, cell).is_empty()


## The nearest tile beside water that the settler can walk to, or null.
func _shore_near(worker: Worker) -> Variant:
	var reach := def.fishing_reach
	var shores: Array[Vector2i] = []
	for y in range(worker.tile.y - reach, worker.tile.y + reach + 1):
		for x in range(worker.tile.x - reach, worker.tile.x + reach + 1):
			var cell := Vector2i(x, y)
			if not _state.is_on_map(cell) or _state.map.get_tile(x, y) == MapData.Tile.WATER \
					or not _service.is_walkable(cell):
				continue
			for side: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
				if _state.is_on_map(cell + side) and _state.map.get_tile(x + side.x, y + side.y) == MapData.Tile.WATER:
					shores.append(cell)
					break
	shores.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		return (a - worker.tile).length_squared() < (b - worker.tile).length_squared())
	for cell in shores.slice(0, 4):
		if _reaches(worker, cell):
			return cell
	return null


func _needs_tending(house: PlacedBuilding) -> bool:
	return state().garden_of(house).get("tended", 0) < def.garden_tends_needed


## The pastime the settler's strongest passion points to, or -1.
func _favourite(worker: Worker) -> int:
	var best := -1
	var best_rate := 0.0
	var likes := {&"woodcutting": PastimeTask.Kind.CARVE, &"craftsmanship": PastimeTask.Kind.CARVE,
			&"forestry": PastimeTask.Kind.CARVE, &"farming": PastimeTask.Kind.GARDEN,
			&"foraging": PastimeTask.Kind.GARDEN, &"healing": PastimeTask.Kind.GARDEN,
			&"fishing": PastimeTask.Kind.FISH}
	for id: StringName in likes:
		var passion: PassionDef = worker.skills.passions.get(id)
		if passion != null and passion.xp_multiplier > best_rate:
			best_rate = passion.xp_multiplier
			best = likes[id]
	return best


func _style_of(worker: Worker) -> StringName:
	var passions := worker.skills.passions
	if passions.has(&"healing") or passions.has(&"foraging"):
		return FreeTimeState.HERBS
	if passions.has(&"farming"):
		return FreeTimeState.VEGETABLES
	return FreeTimeState.FLOWERS


## Autumn: every well-tended garden gives its food, once a year.
func _on_new_day() -> void:
	state().prune()
	var season := _state.clock.season()
	if season == null or season.id != def.harvest_season_id or def.garden_yield == null:
		return
	var year := _state.clock.year()
	for garden: Dictionary in state().gardens.values():
		if garden["tended"] < def.garden_tends_needed or garden["harvest_year"] == year:
			continue
		var goods: Dictionary[ResourceDef, int] = {def.garden_yield: def.garden_yield_amount}
		var left := _state.stockpile.add_near(goods, garden["cell"])
		_state.ledger.record(DailyLedger.MADE, def.garden_yield,
				def.garden_yield_amount - left.get(def.garden_yield, 0))
		garden["tended"] = 0
		garden["harvest_year"] = year

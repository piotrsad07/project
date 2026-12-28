class_name VillageHearts
extends RefCounted
## The quieter side of village life: the dog that picks one settler, fears that time heals,
## lives owed, and the cheer of lamps and the night watch. WorkerSystem owns it.
## Numbers: LifeDef (GameRulesDef.life); without one nothing happens. No nodes.

var rng := RandomNumberGenerator.new()
var _state: GameState
var _system: WorkerSystem
## Lit lamps and whether a watch is out, gathered once per happiness refresh.
var _lamps: Array[PlacedBuilding] = []
var _watched := false


func _init(state: GameState, system: WorkerSystem) -> void:
	_state = state
	_system = system
	rng.randomize()
	state.clock.day_changed.connect(func(_day: int) -> void: on_new_day())
	system.fire.burning_down.connect(_on_burning_down)


func on_new_day() -> void:
	var life := _system.life.def()
	if life == null:
		return
	var day := _state.clock.day()
	var store := _state.life
	for id: int in store.fears.keys():
		if day >= store.fears[id]["until"] or _system.worker_by_id(id) == null:
			store.fears.erase(id)
	for id: int in store.bathed.keys():
		if _system.worker_by_id(id) == null:
			store.bathed.erase(id)
	_pick_dog_friend()


func _pick_dog_friend() -> void:
	var store := _state.life
	if store.dogs <= 0 or _system.workers.is_empty() \
			or (store.dog_friend != 0 and _system.worker_by_id(store.dog_friend) != null):
		return
	var friend := _system.workers[rng.randi() % _system.workers.size()]
	store.dog_friend = friend.settler_id
	_system.life.news.emit("The dog has taken to %s and follows them everywhere" % friend.display_name, friend)


## Gathers what every settler's happiness looks at. Call before add_reasons().
func prepare() -> void:
	_lamps.assign(_state.buildings.filter(func(building: PlacedBuilding) -> bool:
		return building.type.is_lamp and not building.is_under_construction() and _system.candles.has_light(building)))
	_watched = _system.routine != null and _system.routine.watch_posted()


func add_reasons(reasons: Array[HappinessReason], worker: Worker) -> void:
	var life := _system.life.def()
	if life == null:
		return
	var store := _state.life
	if _watched:
		reasons.append(HappinessReason.new("A watch stands guard", life.watch_happiness))
	if worker.home != null and _lamps.any(func(lamp: PlacedBuilding) -> bool:
			return Vector2(lamp.grid_position - worker.home.entrance_cell()).length() <= life.lamp_reach):
		reasons.append(HappinessReason.new("Lit streets", life.lamp_happiness))
	if store.dogs > 0 and store.dog_friend == worker.settler_id:
		reasons.append(HappinessReason.new("A loyal dog at their side", life.dog_friend_happiness))
	var fear := store.fear_of(worker.settler_id)
	if fear != "":
		reasons.append(HappinessReason.new(life.fear_names.get(fear, "Afraid"), life.fear_happiness))
	if store.debts.has(worker.settler_id):
		var saviour := _system.worker_by_id(store.debts[worker.settler_id])
		if saviour != null:
			reasons.append(HappinessReason.new("Owes their life to %s" % saviour.display_name, life.debt_happiness))


## Those who lose their home to fire are afraid of it for a while.
func _on_burning_down(building: PlacedBuilding) -> void:
	var life := _system.life.def()
	if life == null:
		return
	for worker in _system.workers_of(building):
		_state.life.frighten(worker.settler_id, "fire", _state.clock.day() + life.fear_days)

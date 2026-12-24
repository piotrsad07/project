class_name Weddings
extends RefCounted
## A couple who marry get a wedding: work ends early and the village gathers outside the Great
## Hall, else the tavern, else the couple's house. One wedding a day. No nodes.

var def: TiesDef
## May be null: then guests grow no closer.
var social: SocialSystem
var _state: GameState
var _system: WorkerSystem
## The wedding being held now, or null.
var _gathering: EveningGathering
var _couple := Vector2i.ZERO
var _day: int = 0
var _arrived: Array[Worker] = []


func _init(ties_def: TiesDef, state: GameState, system: WorkerSystem) -> void:
	def = ties_def
	_state = state
	_system = system
	system.family.married.connect(_on_married)


func is_on() -> bool:
	return _gathering != null


## Call once per simulation step.
func tick() -> void:
	var routine := _system.routine
	if routine == null:
		return
	if _gathering != null:
		if routine.gathering != _gathering:
			_finish()
		return
	_drop_broken()
	var today := _state.clock.day()
	var waiting := not _state.ties.weddings.is_empty() and _state.ties.last_wedding_day != today \
			and _has_place()
	var early := waiting or _state.ties.last_wedding_day == today
	routine.early_hours = def.wedding_hours_early if early else 0
	if waiting and routine.phase() == DailyRoutine.Phase.EVENING and _state.clock.hour() <= routine.def.work_end_hour:
		_start(routine)


## False while the first couple in line has nowhere to gather: no short day for nothing.
func _has_place() -> bool:
	var pair: Vector2i = _state.ties.weddings[0]
	return _place(_system.worker_by_id(pair.x), _system.worker_by_id(pair.y)) != null


func _on_married(woman: Worker, man: Worker) -> void:
	# The couples of the first day were married before the village began.
	if _state.clock.day() > 1:
		_state.ties.weddings.append(Vector2i(woman.settler_id, man.settler_id))


## Weddings whose bride or groom is gone, or with someone else now, are off.
func _drop_broken() -> void:
	for pair in _state.ties.weddings.duplicate():
		var woman := _system.worker_by_id(pair.x)
		if woman == null or woman.partner_id != pair.y or _system.worker_by_id(pair.y) == null:
			_state.ties.weddings.erase(pair)


func _start(routine: DailyRoutine) -> void:
	var pair: Vector2i = _state.ties.weddings[0]
	var woman := _system.worker_by_id(pair.x)
	var man := _system.worker_by_id(pair.y)
	var place := _place(woman, man)
	if place == null:
		return
	var wedding := EveningGathering.new(place, "At a wedding", "Going to a wedding")
	wedding.on_arrival = _welcome
	_arrived.clear()
	_gathering = wedding
	_couple = pair
	_day = _state.clock.day()
	if not routine.call_gathering(wedding):
		_gathering = null
		return
	var text := def.wedding_text.format({"place": place.display_name, "first": woman.display_name,
			"second": man.display_name})
	_state.chronicle.add(&"wedding", text, [woman, man])
	_state.messages.add(&"people", text, null, place)


func _welcome(guest: Worker) -> void:
	_arrived.append(guest)
	_system.happiness.add_moment(guest, "Wedding", def.wedding_points)
	_system.happiness.refresh()


## The evening is over (or the place is gone).
func _finish() -> void:
	_gathering = null
	_state.ties.weddings.erase(_couple)
	_state.ties.last_wedding_day = _day
	if social != null:
		social.add_group_affinity(_arrived.filter(func(w: Worker) -> bool: return _system.workers.has(w)),
				def.wedding_affinity)
	_arrived.clear()


func _place(woman: Worker, man: Worker) -> PlacedBuilding:
	var tavern: PlacedBuilding = null
	for building in _state.buildings:
		if building.is_under_construction():
			continue
		if building.type.is_great_hall:
			return building
		if tavern == null and building.type.seats > 0:
			tavern = building
	if tavern != null:
		return tavern
	return woman.home if woman.home != null else man.home

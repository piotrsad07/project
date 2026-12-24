class_name RivalrySystem
extends RefCounted
## Craft rivals: two in the same trade push each other on and both work a little faster, until
## a year has passed (respect) or it boils over into an ordinary feud (SocialSystem). Becoming
## friends or leaving the trade ends it too. Numbers: RivalryDef. No nodes.

var def: RivalryDef = load("res://data/rivalry.tres")
## The dice. Set rng.seed in tests.
var rng := RandomNumberGenerator.new()
var _state: GameState
var _system: WorkerSystem
var _social: SocialSystem


func _init(state: GameState, system: WorkerSystem, social: SocialSystem) -> void:
	_state = state
	_system = system
	_social = social
	rng.randomize()
	state.worker_assignment_changed.connect(func(_w: Worker, _b: PlacedBuilding) -> void: refresh())
	system.worker_removed.connect(_on_worker_removed)


func on_new_day() -> void:
	if _social == null:
		return
	for worker in _system.workers:
		var rival := rival_of(worker)
		if worker.rival_id != 0 and (rival == null or worker.settler_id < rival.settler_id):
			_spend_day(worker, rival)
	if rng.randf() < def.chance_per_day:
		_start_one()
	refresh()


## The craft rival, or null.
func rival_of(worker: Worker) -> Worker:
	return _system.worker_by_id(worker.rival_id) if worker.rival_id != 0 else null


func start(first: Worker, second: Worker) -> void:
	first.rival_id = second.settler_id
	second.rival_id = first.settler_id
	first.rival_since = _state.clock.day()
	second.rival_since = first.rival_since
	_tell(def.started_text, first, second)
	refresh()


func stop(first: Worker, second: Worker) -> void:
	for worker in [first, second]:
		if worker != null:
			worker.rival_id = 0
			worker.rivalry_work_factor = 1.0
			worker.state_changed.emit()


## Sets the work speed of every pair: faster only while both work in the trade.
func refresh() -> void:
	for worker in _system.workers:
		var rival := rival_of(worker)
		var on := rival != null and _trade(worker) != null and _trade(worker) == _trade(rival)
		worker.rivalry_work_factor = def.work_multiplier if on else 1.0


## True if these two could become craft rivals today.
func can_be_rivals(first: Worker, second: Worker) -> bool:
	if first == second or first.rival_id != 0 or second.rival_id != 0:
		return false
	if first.is_child() or second.is_child() or _trade(first) == null or _trade(first) != _trade(second):
		return false
	if _system.family.are_related(first, second) or first.partner_id == second.settler_id:
		return false
	if _social.are_friends(first, second) or _social.are_rivals(first, second):
		return false
	var skill := first.current_skill()
	return skill != null and absi(first.skills.level(skill) - second.skills.level(skill)) <= def.skill_gap


## The profession of their workplace (haulers without a workplace have no trade).
func _trade(worker: Worker) -> ProfessionDef:
	return worker.workplace.type.required_profession if worker.workplace != null else null


func _spend_day(worker: Worker, rival: Worker) -> void:
	if rival == null or _trade(worker) == null or _trade(worker) != _trade(rival) \
			or _social.are_friends(worker, rival) or _social.are_rivals(worker, rival):
		stop(worker, rival)
	elif rng.randf() < def.boil_chance_per_day:
		stop(worker, rival)
		var bond := _social.bond_of(worker, rival)
		var score := bond.score if bond != null else 0.0
		_social.add_affinity(worker, rival, _social.def.rival_score - score)
		# The feud itself goes into the chronicle with every other new feud.
		var words := {"first": worker.display_name, "second": rival.display_name}
		_state.messages.add(&"people", def.feud_text.format(words), worker)
	elif _state.clock.day() - worker.rival_since >= def.length_days:
		stop(worker, rival)
		_tell(def.respect_text, worker, rival)


func _start_one() -> void:
	var pairs: Array = []
	var workers := _system.workers
	for i in workers.size():
		for j in range(i + 1, workers.size()):
			if can_be_rivals(workers[i], workers[j]):
				pairs.append([workers[i], workers[j]])
	if not pairs.is_empty():
		var pair: Array = pairs[rng.randi_range(0, pairs.size() - 1)]
		start(pair[0], pair[1])


func _tell(line: String, first: Worker, second: Worker) -> void:
	var text := line.format({"first": first.display_name, "second": second.display_name})
	_state.chronicle.add(&"rivalry", text, [first, second])
	_state.messages.add(&"people", text, first)


func _on_worker_removed(worker: Worker) -> void:
	var rival := rival_of(worker)
	if worker.rival_id != 0:
		stop(worker, rival)

class_name Godparents
extends RefCounted
## Every child gets a grown friend of the parents as godparent. A newborn may pick up one of
## their passions, and an orphaned child moves into their house. No nodes.

## The dice. Set rng.seed in tests.
var rng := RandomNumberGenerator.new()
## May be null: then any grown-up can be chosen.
var social: SocialSystem
var def: TiesDef
var _state: GameState
var _system: WorkerSystem


func _init(ties_def: TiesDef, state: GameState, system: WorkerSystem) -> void:
	def = ties_def
	_state = state
	_system = system
	rng.randomize()


## Call when a new game day starts, after births.
func on_new_day() -> void:
	for child in _system.workers:
		if child.is_child() and child.godparent_id == 0:
			_assign(child, child.age == 0 and child.year_days == 0)
	take_in_orphans()


## A child with no parent left and no grown-up at home moves in with the godparent, if there is
## a free child bed there.
func take_in_orphans() -> void:
	for child in _system.workers:
		if not child.is_child() or child.mother_id == 0 or _system.worker_by_id(child.mother_id) != null \
				or _system.worker_by_id(child.father_id) != null or _has_adult(child.home):
			continue
		var godparent := _system.worker_by_id(child.godparent_id)
		if godparent == null or godparent.home == null or godparent.home == child.home \
				or not _system.has_free_bed(godparent.home, true):
			continue
		child.home = godparent.home
		child.home_chosen = false
		child.state_changed.emit()
		var text := def.orphan_text.format({"godparent": godparent.display_name, "child": child.display_name})
		_state.chronicle.add(&"godparent", text, [godparent, child])
		_state.messages.add(&"people", text, child)


func _has_adult(house: PlacedBuilding) -> bool:
	return house != null and _system.workers_of(house).any(func(w: Worker) -> bool: return not w.is_child())


func _assign(child: Worker, newborn: bool) -> void:
	var godparent := _choose(child)
	if godparent == null:
		return
	child.godparent_id = godparent.settler_id
	if not newborn:
		return
	_pass_passion(godparent, child)
	_state.chronicle.add(&"godparent", def.godparent_text.format(
			{"godparent": godparent.display_name, "child": child.display_name}), [godparent, child])


## The parents' closest friend, else any grown-up who isn't family; null if there is none.
func _choose(child: Worker) -> Worker:
	var others: Array[Worker] = []
	var best: Worker = null
	var best_score := 0.0
	var parents: Array[Worker] = []
	for id in [child.mother_id, child.father_id]:
		var parent := _system.worker_by_id(id)
		if parent != null:
			parents.append(parent)
	for other in _system.workers:
		if other.is_child() or _system.family.are_related(child, other):
			continue
		others.append(other)
		if social == null:
			continue
		for parent in parents:
			if social.are_friends(parent, other) and social.bond_of(parent, other).score > best_score:
				best = other
				best_score = social.bond_of(parent, other).score
	if best != null or others.is_empty():
		return best
	return others[rng.randi_range(0, others.size() - 1)]


func _pass_passion(godparent: Worker, child: Worker) -> void:
	var limit: int = _state.rules.passion_limit if _state.rules != null else 3
	var lacking: Array = godparent.skills.passions.keys().filter(
			func(key: StringName) -> bool: return not child.skills.passions.has(key))
	if lacking.is_empty() or child.skills.passions.size() >= limit or rng.randf() >= def.godparent_passion_chance:
		return
	var id: StringName = lacking[rng.randi_range(0, lacking.size() - 1)]
	child.skills.passions[id] = godparent.skills.passions[id]
	child.refresh_move_speed()
	child.state_changed.emit()

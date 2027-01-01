class_name SocialSystem
extends RefCounted
## Friendships and feuds. Once per game day settlers who share a house or a workplace grow
## closer or further apart. Friends at one workplace work faster, rivals slower, and a man and a
## woman who are friends move in together when a house has room. Numbers: SocialDef. No nodes.

enum Kind { FRIENDS, RIVALS, COUPLE }

## Two settlers became friends, rivals or a couple (`kind` is a Kind).
signal bond_formed(first: Worker, second: Worker, kind: Kind)

var def: SocialDef
## The dice. Set rng.seed in tests.
var rng := RandomNumberGenerator.new()
var _state: GameState
var _system: WorkerSystem
## Key: the two settler ids, smaller first.
var _bonds: Dictionary[Vector2i, Bond] = {}


func _init(social_def: SocialDef, state: GameState, system: WorkerSystem) -> void:
	def = social_def
	_state = state
	_system = system
	system.combat.social = self
	rng.randomize()
	# Connected after WorkerSystem, so the worker's new workplace is already set.
	state.worker_assignment_changed.connect(func(_w: Worker, _b: PlacedBuilding) -> void: refresh_work_factors())
	state.feast_held.connect(_on_feast_held)


## Evenings at the tavern bring settlers together. Call once with the game's DailyRoutine.
func connect_routine(routine: DailyRoutine) -> void:
	if routine != null:
		routine.tavern_visited.connect(_on_tavern_visited)


## Call when a new game day starts.
func on_new_day() -> void:
	var workers := _system.workers
	for i in workers.size():
		for j in range(i + 1, workers.size()):
			if _share_a_place(workers[i], workers[j]):
				_spend_day(workers[i], workers[j])
	_move_couples_in()
	refresh_work_factors()


## Brings two settlers closer (positive) or further apart (negative). Also for taverns, feasts
## and letters.
func add_affinity(first: Worker, second: Worker, amount: float) -> void:
	if first == second:
		return
	var bond := _bond_between(first, second)
	_change_score(bond, first, second, amount)
	refresh_work_factors()


func _on_feast_held(settlers: Array[Worker]) -> void:
	for i in settlers.size():
		for j in range(i + 1, settlers.size()):
			_change_score(_bond_between(settlers[i], settlers[j]), settlers[i], settlers[j], def.feast_affinity)
	refresh_work_factors()


## Every pair in a group grows closer (a feast, a wedding).
func add_group_affinity(settlers: Array, amount: float) -> void:
	for i in settlers.size():
		for j in range(i + 1, settlers.size()):
			_change_score(_bond_between(settlers[i], settlers[j]), settlers[i], settlers[j], amount)
	refresh_work_factors()


func _on_tavern_visited(visitor: Worker, tavern: PlacedBuilding) -> void:
	for other in _system.workers:
		if other != visitor and other.state == Worker.State.AT_TAVERN and other.indoor_building() == tavern:
			add_affinity(visitor, other, def.tavern_affinity)


## Parents and children, brothers and sisters (also half ones). They never pair up.
static func are_family(first: Worker, second: Worker) -> bool:
	if first.settler_id in [second.mother_id, second.father_id] \
			or second.settler_id in [first.mother_id, first.father_id]:
		return true
	return (first.mother_id != 0 and first.mother_id == second.mother_id) \
			or (first.father_id != 0 and first.father_id == second.father_id)


## The bond of two settlers, or null if they never met.
func bond_of(first: Worker, second: Worker) -> Bond:
	return _bonds.get(_key(first, second))


func are_friends(first: Worker, second: Worker) -> bool:
	var bond := bond_of(first, second)
	return bond != null and bond.score >= def.friend_score


func are_rivals(first: Worker, second: Worker) -> bool:
	var bond := bond_of(first, second)
	return bond != null and bond.score <= def.rival_score


## The closest friend, or null.
func best_friend(worker: Worker) -> Worker:
	var best: Worker = null
	for other in _system.workers:
		if other != worker and are_friends(worker, other):
			if best == null or bond_of(worker, other).score > bond_of(worker, best).score:
				best = other
	return best


## The worst rival, or null.
func worst_rival(worker: Worker) -> Worker:
	var worst: Worker = null
	for other in _system.workers:
		if other != worker and are_rivals(worker, other):
			if worst == null or bond_of(worker, other).score < bond_of(worker, worst).score:
				worst = other
	return worst


## The one line of the settler panel.
func describe(worker: Worker) -> String:
	var parts: Array[String] = []
	var friend := best_friend(worker)
	if friend != null:
		parts.append("Friend: %s." % friend.display_name)
	var rival := worst_rival(worker)
	if rival != null:
		parts.append("Feud with: %s." % rival.display_name)
	return " ".join(parts) if not parts.is_empty() else "No close friends or feuds yet"


## Sets every worker's work speed from the friends and rivals at their workplace.
func refresh_work_factors() -> void:
	for worker in _system.workers:
		var friend := false
		var rival := false
		for other in _system.workers:
			if other == worker or worker.workplace == null or other.workplace != worker.workplace:
				continue
			friend = friend or are_friends(worker, other)
			rival = rival or are_rivals(worker, other)
		worker.has_friend = best_friend(worker) != null
		worker.has_rival_at_work = rival
		var factor := def.friend_work_multiplier if friend else 1.0
		if rival:
			factor *= def.rival_work_multiplier
		worker.social_work_factor = factor


func to_array() -> Array:
	var result: Array = []
	for bond in _bonds.values():
		result.append(bond.to_dictionary())
	return result


func load_array(data: Array) -> void:
	_bonds.clear()
	for entry in data:
		if entry is Dictionary:
			var bond := Bond.from_dictionary(entry)
			_bonds[Vector2i(bond.first_id, bond.second_id)] = bond
	refresh_work_factors()


static func _key(first: Worker, second: Worker) -> Vector2i:
	return Vector2i(mini(first.settler_id, second.settler_id), maxi(first.settler_id, second.settler_id))


func _bond_between(first: Worker, second: Worker) -> Bond:
	var key := _key(first, second)
	if not _bonds.has(key):
		var bond := Bond.new(first.settler_id, second.settler_id)
		bond.chemistry = rng.randf_range(def.chemistry_min, def.chemistry_max)
		_bonds[key] = bond
	return _bonds[key]


static func _share_a_place(first: Worker, second: Worker) -> bool:
	return (first.home != null and first.home == second.home) \
			or (first.workplace != null and first.workplace == second.workplace)


func _spend_day(first: Worker, second: Worker) -> void:
	var bond := _bond_between(first, second)
	_change_score(bond, first, second, bond.chemistry + rng.randf_range(-def.daily_jitter, def.daily_jitter))


func _change_score(bond: Bond, first: Worker, second: Worker, amount: float) -> void:
	var was_friend := bond.score >= def.friend_score
	var was_rival := bond.score <= def.rival_score
	bond.score = clampf(bond.score + amount, -def.max_score, def.max_score)
	if not was_friend and bond.score >= def.friend_score:
		bond_formed.emit(first, second, Kind.FRIENDS)
		if first.home != null and first.home == second.home and _could_be_couple(first, second):
			bond_formed.emit(first, second, Kind.COUPLE)
	elif not was_rival and bond.score <= def.rival_score:
		bond_formed.emit(first, second, Kind.RIVALS)


func _could_be_couple(first: Worker, second: Worker) -> bool:
	if first.is_child() or second.is_child() or first.is_female() == second.is_female():
		return false
	return not _system.family.are_related(first, second)


## True if this settler already lives with an adult of the other gender who isn't family.
func _has_partner(worker: Worker) -> bool:
	if worker.home == null:
		return false
	for other in _system.workers_of(worker.home):
		if other != worker and _could_be_couple(worker, other):
			return true
	return false


func _move_couples_in() -> void:
	var workers := _system.workers
	for i in workers.size():
		for j in range(i + 1, workers.size()):
			var first := workers[i]
			var second := workers[j]
			if are_friends(first, second) and _could_be_couple(first, second) \
					and not _has_partner(first) and not _has_partner(second):
				_move_in_together(first, second)


## One moves into the other's house if nobody else (adult) lives there, else both move into a
## house with no adults and two adult beds. A lone parent never leaves their children.
func _move_in_together(first: Worker, second: Worker) -> void:
	if _can_host(first) and _can_leave(second):
		_move(second, first.home)
	elif _can_host(second) and _can_leave(first):
		_move(first, second.home)
	elif _can_leave(first) and _can_leave(second):
		var house := _empty_house()
		if house == null:
			return
		_move(first, house)
		_move(second, house)
	else:
		return
	_system.settle_homeless()
	bond_formed.emit(first, second, Kind.COUPLE)


func _adults_in(house: PlacedBuilding) -> int:
	return _system.workers_of(house).filter(func(w: Worker) -> bool: return not w.is_child()).size()


func _can_host(worker: Worker) -> bool:
	return worker.home != null and _adults_in(worker.home) == 1 and _system.has_free_bed(worker.home, false)


func _can_leave(worker: Worker) -> bool:
	if worker.home != null and worker.home_chosen:
		return false   # the player put them there
	if worker.home == null or _adults_in(worker.home) > 1:
		return true
	return _system.workers_of(worker.home).size() == 1


func _empty_house() -> PlacedBuilding:
	for building in _state.buildings:
		if building.type.is_house() and building.type.adult_beds - building.guests >= 2 \
				and _system.has_free_bed(building, false) and _adults_in(building) == 0:
			return building
	return null


func _move(worker: Worker, house: PlacedBuilding) -> void:
	worker.home = house
	worker.state_changed.emit()

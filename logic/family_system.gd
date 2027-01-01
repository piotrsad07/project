class_name FamilySystem
extends RefCounted
## Surnames, married couples and relatives, including those who have died. A man and a woman
## who share a house and aren't family become a couple, and she takes his surname. No nodes.

## A woman took her husband's surname. `old_name` is what she was called before.
signal married_name_taken(worker: Worker, old_name: String)

## A man and a woman have just married.
signal married(woman: Worker, man: Worker)

## The dice for surnames. Set rng.seed in tests.
var rng := RandomNumberGenerator.new()
var _state: GameState
var _system: WorkerSystem
## Dead settlers: settler_id -> {"id", "first", "surname", "epithet", "mother", "father", "partner"}.
var _departed: Dictionary[int, Dictionary] = {}


func _init(state: GameState, system: WorkerSystem) -> void:
	_state = state
	_system = system
	rng.randomize()


## A surname for a new settler of this kind: one nobody has had yet, while there are some.
func pick_surname(type: UnitDef) -> String:
	if type.surname_list == null or type.surname_list.names.is_empty():
		return ""
	var taken := {}
	for worker in _system.workers:
		taken[worker.surname] = true
	for gone in _departed.values():
		taken[gone["surname"]] = true
	var pool: Array[String] = []
	for surname in type.surname_list.names:
		if not taken.has(surname):
			pool.append(surname)
	if pool.is_empty():
		pool.assign(Array(type.surname_list.names))
	return pool[rng.randi_range(0, pool.size() - 1)]


## Changes any part of a settler's name. Open wishes follow the new name.
func change_name(worker: Worker, first_name: String, surname: String, epithet: String) -> void:
	worker.first_name = first_name
	worker.surname = surname
	worker.epithet = epithet
	_state.life.rename_wisher(worker.settler_id, worker.display_name)
	worker.state_changed.emit()


## Too close to marry or have children: see SocialSystem.are_family, plus grandparents and
## godparent with godchild.
func are_related(first: Worker, second: Worker) -> bool:
	return SocialSystem.are_family(first, second) or first.godparent_id == second.settler_id \
			or second.godparent_id == first.settler_id or second.settler_id in grandparents(first.settler_id) \
			or first.settler_id in grandparents(second.settler_id)


## Marries the men and women who share a house and are both free.
func update_couples() -> void:
	for house in _state.buildings:
		if not house.type.is_house():
			continue
		var residents := _system.workers_of(house)
		for woman in residents:
			if not _is_free_adult(woman) or not woman.is_female():
				continue
			for man in residents:
				if _is_free_adult(man) and not man.is_female() and not are_related(woman, man):
					_marry(woman, man)
					break


## True for an adult without a living husband or wife.
func _is_free_adult(worker: Worker) -> bool:
	if worker.is_child():
		return false
	return worker.partner_id == 0 or _system.worker_by_id(worker.partner_id) == null


func wed(first: Worker, second: Worker) -> void:
	if first.is_female():
		_marry(first, second)
	else:
		_marry(second, first)


func _marry(woman: Worker, man: Worker) -> void:
	woman.partner_id = man.settler_id
	man.partner_id = woman.settler_id
	if not man.surname.is_empty() and man.surname != woman.surname:
		var old_name := woman.display_name
		change_name(woman, woman.first_name, man.surname, woman.epithet)
		married_name_taken.emit(woman, old_name)
	married.emit(woman, man)


## "the Millers" when every adult in the house has the same surname, else "".
func house_family(house: PlacedBuilding) -> String:
	var surname := ""
	var adults := 0
	for worker in _system.workers_of(house):
		if worker.is_child():
			continue
		if worker.surname.is_empty() or (adults > 0 and worker.surname != surname):
			return ""
		surname = worker.surname
		adults += 1
	return "the %ss" % surname if adults > 0 else ""


## Keeps a settler's place in the family tree after they are gone.
func record_departed(worker: Worker) -> void:
	_departed[worker.settler_id] = _record_of(worker)


## Marks a departed record as away (seeking their fortune), not dead.
func mark_away(settler_id: int) -> void:
	if _departed.has(settler_id):
		_departed[settler_id]["away"] = true


## Somebody who died while away.
func mark_dead(settler_id: int) -> void:
	_departed.get(settler_id, {}).erase("away")


## True while this settler is away and will come home. They are not dead.
func is_away(settler_id: int) -> bool:
	return _departed.get(settler_id, {}).get("away", false)


## Drops the departed record of a settler who is back.
func forget_departed(settler_id: int) -> void:
	_departed.erase(settler_id)


## True if anyone, living, away or dead, was born to this settler. Cheaper than children().
func has_child(settler_id: int) -> bool:
	if _system.workers.any(func(w: Worker) -> bool: return w.mother_id == settler_id or w.father_id == settler_id):
		return true
	return _departed.values().any(func(gone: Dictionary) -> bool:
		return gone["mother"] == settler_id or gone["father"] == settler_id)


## Name and relatives of a settler, living or dead; empty if unknown.
func record(settler_id: int) -> Dictionary:
	var worker := _system.worker_by_id(settler_id)
	if worker != null:
		return _record_of(worker)
	return _departed.get(settler_id, {})


func is_alive(settler_id: int) -> bool:
	return _system.worker_by_id(settler_id) != null


## The full name of a relative: "Anna Miller", or "Anna Miller the Roadmaker".
func full_name(settler_id: int) -> String:
	var found := record(settler_id)
	if found.is_empty():
		return ""
	var parts: PackedStringArray = [found["first"], found["surname"], found["epithet"]]
	return " ".join(Array(parts).filter(func(part: String) -> bool: return not part.is_empty()))


func parents(settler_id: int) -> Array[int]:
	var result: Array[int] = []
	var found := record(settler_id)
	for key in ["mother", "father"]:
		if not found.is_empty() and found[key] != 0 and not record(found[key]).is_empty():
			result.append(found[key])
	return result


func grandparents(settler_id: int) -> Array[int]:
	var result: Array[int] = []
	for parent in parents(settler_id):
		result.append_array(parents(parent))
	return result


func partner(settler_id: int) -> int:
	var found := record(settler_id)
	if found.is_empty() or record(found["partner"]).is_empty():
		return 0
	return found["partner"]


## Brothers and sisters, also half ones.
func siblings(settler_id: int) -> Array[int]:
	var own := parents(settler_id)
	return _everyone().filter(func(other: int) -> bool:
		return other != settler_id and parents(other).any(func(parent: int) -> bool: return own.has(parent)))


func children(settler_id: int) -> Array[int]:
	return _everyone().filter(func(other: int) -> bool: return parents(other).has(settler_id))


## The godparent's id, living or dead; 0 if none or unknown.
func godparent(settler_id: int) -> int:
	var id: int = record(settler_id).get("godparent", 0)
	return id if not record(id).is_empty() else 0


func godchildren(settler_id: int) -> Array[int]:
	return _everyone().filter(func(other: int) -> bool: return record(other).get("godparent", 0) == settler_id)


## The name of the heirloom this settler holds, or "".
func heirloom_name(settler_id: int) -> String:
	var worker := _system.worker_by_id(settler_id)
	return worker.heirloom.get("name", "") if worker != null else ""


func departed_to_array() -> Array:
	return _departed.values()


func reserve_names(names: NamePool) -> void:
	for entry in _departed.values():
		names.reserve(str(entry.get("first", "")))


func load_departed(entries: Variant) -> void:
	if not entries is Array:
		return
	for entry in entries:
		if not entry is Dictionary:
			continue
		var settler_id := int(entry.get("id", 0))
		_departed[settler_id] = {"id": settler_id,
			"first": str(entry.get("first", "")), "surname": str(entry.get("surname", "")),
			"epithet": str(entry.get("epithet", "")), "mother": int(entry.get("mother", 0)),
			"father": int(entry.get("father", 0)), "partner": int(entry.get("partner", 0)),
			"godparent": int(entry.get("godparent", 0))}
		if entry.get("away", false) == true:
			_departed[settler_id]["away"] = true


func _record_of(worker: Worker) -> Dictionary:
	return {"id": worker.settler_id, "first": worker.first_name, "surname": worker.surname,
		"epithet": worker.epithet, "mother": worker.mother_id, "father": worker.father_id,
		"partner": worker.partner_id, "godparent": worker.godparent_id}


## Every settler id, living and dead, oldest first.
func _everyone() -> Array[int]:
	var result: Array[int] = []
	for worker in _system.workers:
		result.append(worker.settler_id)
	for settler_id in _departed:
		result.append(settler_id)
	result.sort()
	return result

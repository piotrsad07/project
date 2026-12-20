class_name WorkerProfiles
extends RefCounted
## Rolls who a new worker is: gender, age and traits, from the numbers in its UnitDef
## (min_age, max_age, female_chance, traits, min_traits, max_traits). Also picks the right name
## list for a gender, and guesses the gender of a worker from an old save that has none.


## Gives the worker a random gender, age and traits. Pass a seeded rng in tests.
static func roll(worker: Worker, rng: RandomNumberGenerator) -> void:
	var unit := worker.type
	worker.gender = Worker.Gender.FEMALE if rng.randf() < unit.female_chance else Worker.Gender.MALE
	worker.age = rng.randi_range(mini(unit.min_age, unit.max_age), maxi(unit.min_age, unit.max_age))
	worker.traits = roll_traits(unit, rng)


## Between min_traits and max_traits different traits from the unit's catalog.
static func roll_traits(unit: UnitDef, rng: RandomNumberGenerator) -> Array[TraitDef]:
	var result: Array[TraitDef] = []
	if unit.traits == null or unit.traits.traits.is_empty():
		return result
	var pool: Array[TraitDef] = unit.traits.traits.duplicate()
	var low := mini(unit.min_traits, unit.max_traits)
	var count := mini(rng.randi_range(low, maxi(unit.min_traits, unit.max_traits)), pool.size())
	for i in count:
		result.append(pool.pop_at(rng.randi_range(0, pool.size() - 1)))
	return result


## The names for this gender: the female list for women if the unit has one, else name_list.
static func name_list_for(unit: UnitDef, gender: Worker.Gender) -> NameListDef:
	if gender == Worker.Gender.FEMALE and unit.female_name_list != null:
		return unit.female_name_list
	return unit.name_list


## For saves made before genders: a name from the female list (ignoring "II", "III") = a woman.
static func guess_gender(unit: UnitDef, worker_name: String) -> Worker.Gender:
	if unit.female_name_list == null:
		return Worker.Gender.MALE
	var first_word := worker_name.get_slice(" ", 0)
	return Worker.Gender.FEMALE if first_word in unit.female_name_list.names else Worker.Gender.MALE

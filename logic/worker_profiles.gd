class_name WorkerProfiles
extends RefCounted
## Rolls who a new worker is: gender, age and traits, from the numbers in its UnitDef
## (min_age, max_age, female_chance, traits, min_traits, max_traits). Also picks the right name
## list for a gender, and guesses the gender of a worker from an old save that has none.


## Tests set this so random traits and passions do not change speed, carry or experience numbers
## (the dice are still rolled, so seeded names stay the same). Never set it in the game.
static var neutral_stats: bool = false


## Gives the worker a random gender, age, traits and passions. Pass a seeded rng in tests.
static func roll(worker: Worker, rng: RandomNumberGenerator, passion_limit: int = 3) -> void:
	var unit := worker.type
	worker.gender = Worker.Gender.FEMALE if rng.randf() < unit.female_chance else Worker.Gender.MALE
	worker.age = rng.randi_range(mini(unit.min_age, unit.max_age), maxi(unit.min_age, unit.max_age))
	worker.traits = roll_traits(unit, rng)
	worker.skills.passions = roll_passions(unit, passion_limit, rng)
	if neutral_stats:
		worker.traits.clear()
		worker.skills.passions.clear()


## Between min_traits and max_traits different traits from the unit's catalog.
static func roll_traits(unit: UnitDef, rng: RandomNumberGenerator) -> Array[TraitDef]:
	var result: Array[TraitDef] = []
	if unit.traits == null or unit.traits.traits.is_empty():
		return result
	var pool: Array[TraitDef] = unit.traits.traits.duplicate()
	var low := mini(unit.min_traits, unit.max_traits)
	var count := mini(rng.randi_range(low, maxi(unit.min_traits, unit.max_traits)), pool.size())
	for i in count:
		if pool.is_empty():
			break
		var picked: TraitDef = pool.pop_at(rng.randi_range(0, pool.size() - 1))
		result.append(picked)
		pool = pool.filter(func(other: TraitDef) -> bool: return other.id != picked.opposite)
	return result


## Between 1 and `limit` different job or general skills get a passion from the unit's catalog
## (weighted by roll_weight). Combat skills get none. Empty if the unit has no skills or passions.
static func roll_passions(unit: UnitDef, limit: int, rng: RandomNumberGenerator) -> Dictionary[StringName, PassionDef]:
	var result: Dictionary[StringName, PassionDef] = {}
	if unit.skills == null or unit.passions == null or unit.passions.passions.is_empty() or limit <= 0:
		return result
	var pool: Array[SkillDef] = []
	for skill in unit.skills.skills:
		if skill.category != SkillDef.Category.COMBAT:
			pool.append(skill)
	var count := mini(rng.randi_range(1, limit), pool.size())
	for i in count:
		var skill: SkillDef = pool.pop_at(rng.randi_range(0, pool.size() - 1))
		result[skill.id] = _pick_passion(unit.passions.passions, rng)
	return result


## Gives one more passion in a job or general skill, up to `limit` passions.
static func add_passion(worker: Worker, limit: int, rng: RandomNumberGenerator) -> void:
	var unit := worker.type
	if unit.skills == null or unit.passions == null or unit.passions.passions.is_empty() \
			or worker.skills.passions.size() >= limit:
		return
	var pool := unit.skills.skills.filter(func(skill: SkillDef) -> bool:
		return skill.category != SkillDef.Category.COMBAT and not worker.skills.passions.has(skill.id))
	if not pool.is_empty():
		var skill: SkillDef = pool[rng.randi_range(0, pool.size() - 1)]
		worker.skills.passions[skill.id] = _pick_passion(unit.passions.passions, rng)


## A child's passions: up to `limit` skills, picked at random from the skills either parent has a
## passion for; when both parents have one for the same skill, the child gets one of the two.
static func inherit_passions(mother: Worker, father: Worker, limit: int, rng: RandomNumberGenerator) -> Dictionary[StringName, PassionDef]:
	var options: Dictionary[StringName, Array] = {}
	for parent in [mother, father]:
		for skill_id in parent.skills.passions:
			if not options.has(skill_id):
				options[skill_id] = []
			options[skill_id].append(parent.skills.passions[skill_id])
	var skill_ids: Array = options.keys()
	var result: Dictionary[StringName, PassionDef] = {}
	while result.size() < limit and not skill_ids.is_empty():
		var skill_id: StringName = skill_ids.pop_at(rng.randi_range(0, skill_ids.size() - 1))
		var choices: Array = options[skill_id]
		result[skill_id] = choices[rng.randi_range(0, choices.size() - 1)]
	return result


static func _pick_passion(options: Array[PassionDef], rng: RandomNumberGenerator) -> PassionDef:
	var total := 0.0
	for option in options:
		total += option.roll_weight
	var pick := rng.randf() * total
	for option in options:
		pick -= option.roll_weight
		if pick < 0.0:
			return option
	return options[options.size() - 1]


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

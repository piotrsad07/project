extends "res://tests/sweep_base.gd"
## Overnight sweep, letters and research (the game's dialogue and quests): valid ids, no
## dangling references and every letter and research reachable.

var _letters: LetterCatalog = load("res://data/letter_catalog.tres")
var _research: ResearchCatalog = load("res://data/research_catalog.tres")
var _resources: ResourceCatalog = load("res://data/resource_catalog.tres")
var _buildings: BuildingCatalog = load("res://data/building_catalog.tres")


func _run() -> void:
	test("every_letter_file_is_listed_once", _letter_files)
	test("letter_choices_are_well_formed", _letter_choices)
	test("every_letter_eventually_arrives", _letters_arrive)
	test("out_of_range_answers_are_refused", _bad_answers)
	test("every_research_file_is_listed_once", _research_files)
	test("research_references_exist", _research_references)
	test("every_research_can_be_finished", _research_reachable)


func _files(folder: String) -> Array:
	return Array(DirAccess.get_files_at(folder)).filter(func(f: String) -> bool: return f.ends_with(".tres"))


func _check_ids(items: Array, folder: String) -> void:
	var ids := {}
	for item in items:
		check(item != null and item.id != &"" and not ids.has(item.id), "missing, empty or repeated id in " + folder)
		ids[item.id] = true
	check(items.size() == _files(folder).size(), "%d listed, %d files in %s" % [items.size(), _files(folder).size(), folder])


func _letter_files() -> void:
	_check_ids(_letters.letters, "res://data/letters")


func _letter_choices() -> void:
	for letter in _letters.letters:
		check(not letter.title.is_empty() and not letter.body.is_empty(), "%s has no text" % letter.id)
		check(letter.choices.size() >= 2 and letter.choices.size() <= 3, "%s: %d choices" % [letter.id, letter.choices.size()])
		var free := false
		for choice in letter.choices:
			check(choice != null and not choice.label.is_empty(), "%s: empty choice" % letter.id)
			free = free or (choice.cost.is_empty() and choice.newcomers == 0)
			for amounts in [choice.cost, choice.reward]:
				for resource: ResourceDef in amounts:
					check(resource != null and _resources.find(resource.id) == resource, "%s: unknown resource" % letter.id)
					check(amounts[resource] > 0, "%s: amount %d" % [letter.id, amounts[resource]])
			if choice.effect_stat != &"":
				check(choice.effect_stat in VillageEffects.SUPPORTED_STATS and choice.effect_days > 0,
						"%s: effect '%s' for %d days does nothing" % [letter.id, choice.effect_stat, choice.effect_days])
		check(free, "%s has no free answer" % letter.id)


func _letters_arrive() -> void:
	for seed_value in 20:
		var box := LetterBox.new()
		box.rng.seed = seed_value
		box.catalog = _letters
		var clock := GameClock.new(load("res://data/game_clock.tres"))
		var seen := {}
		for hour in 24 * 200:
			clock.total_hours = hour
			if box.update(clock):
				seen[box.waiting_id] = true
				box.close_waiting(clock.day())
		check(seen.size() == _letters.letters.size(), "seed %d: only %d letters arrived" % [seed_value, seen.size()])


func _bad_answers() -> void:
	var state := GameState.new(MapData.new(10, 10))
	state.letters.catalog = _letters
	for index in [-1, 99]:
		state.letters.waiting_id = _letters.letters[0].id
		check(not state.execute(AnswerLetterCommand.new(index, null, null, null)), "answer %d accepted" % index)
	state.letters.waiting_id = &"no_such_letter"
	check(state.letters.waiting() == null, "unknown letter is waiting")
	check(not state.execute(AnswerLetterCommand.new(0, null, null, null)), "answered an unknown letter")


func _research_files() -> void:
	_check_ids(_research.researches, "res://data/research")


func _research_references() -> void:
	var yields: Array[StringName] = []
	for file in _files("res://data/deposits"):
		yields.append((load("res://data/deposits/" + file) as DepositDef).yields.id)
	for research in _research.researches:
		check(research.points > 0.0, "%s needs no points" % research.id)
		for before in research.prerequisites:
			check(before != null and before in _research.researches, "%s: unlisted prerequisite" % research.id)
		for building in research.unlocks_buildings:
			check(building != null and _buildings.find(building.id) != null, "%s unlocks a building not in the catalog" % research.id)
		for resource: ResourceDef in research.cost:
			check(_resources.find(resource.id) == resource and research.cost[resource] > 0, "%s: bad cost" % research.id)
		for material in research.reveals_materials:
			check(material in yields, "%s reveals unknown material %s" % [research.id, material])


func _research_reachable() -> void:
	# Two cultures close each other for good, so study in both orders and join the results.
	var reached: Array[StringName] = []
	var backwards: Array[ResearchDef] = _research.researches.duplicate()
	backwards.reverse()
	for order: Array[ResearchDef] in [_research.researches, backwards]:
		var done: Array[StringName] = []
		for round_index in order.size():
			for research in order:
				if UnlockTree.is_available(research, done):
					done.append(research.id)
		reached.append_array(done)
	var locked := _research.researches.filter(func(r: ResearchDef) -> bool: return not r.id in reached)
	check(locked.is_empty(), "locked forever: %s" % str(locked.map(func(r: ResearchDef) -> StringName: return r.id)))

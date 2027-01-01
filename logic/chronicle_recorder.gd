class_name ChronicleRecorder
extends RefCounted
## Listens to the game and writes births, newcomers, coming of age, first harvests, first jobs
## skill milestones, feasts and answered letters into the chronicle, and (see connect_features)
## friendships, cold homes and the first tavern evening. Sentences: ChronicleDef. No nodes.

var def: ChronicleDef
var _state: GameState


func _init(chronicle_def: ChronicleDef, state: GameState, system: WorkerSystem, population: PopulationSystem) -> void:
	def = chronicle_def
	_state = state
	population.child_born.connect(_on_child_born)
	population.newcomer_arrived.connect(_on_newcomer)
	state.stranger_left.connect(_on_stranger_left)
	population.came_of_age.connect(_on_came_of_age)
	state.fields.crop_harvested.connect(_on_harvest)
	state.worker_assignment_changed.connect(_on_assignment)
	system.worker_levelled_up.connect(_on_level_up)
	system.life.died.connect(_on_death)
	system.combat.died.connect(_on_death)
	system.family.married_name_taken.connect(_on_married_name)
	system.earned.name_earned.connect(_on_name_earned)
	state.feast_held.connect(_on_feast)
	state.letter_answered.connect(_on_letter)
	state.ranks.promoted.connect(_on_promoted)
	state.grove.felled.connect(_on_grove_felled)
	state.grove.matured.connect(_on_grove_matured)
	system.fire.fire_started.connect(_on_fire)
	system.fire.fire_put_out.connect(_on_fire_out)
	system.fire.building_burned.connect(_on_burned)


## The features a game may run without; any of them may be null.
func connect_features(social: SocialSystem, warmth: WarmthSystem, routine: DailyRoutine) -> void:
	if social != null:
		social.bond_formed.connect(_on_bond)
	if warmth != null:
		warmth.homes_went_cold.connect(_on_cold)
	if routine != null:
		routine.tavern_visited.connect(_on_tavern)


## The one line a new game starts with, about all the first settlers.
func record_founding(founders: Array[Worker], text: String = "") -> void:
	if founders.is_empty():
		return
	var names := PackedStringArray()
	for worker in founders:
		names.append(worker.display_name)
	var listed := names[0]
	if names.size() > 1:
		listed = "%s and %s" % [", ".join(names.slice(0, -1)), names[-1]]
	_state.chronicle.add(&"founding", (def.founding_text if text.is_empty() else text).format({"names": listed}), founders)


## Writes down when sickness comes and whom it takes.
func connect_illness(illness: IllnessSystem) -> void:
	illness.fell_ill.connect(func(worker: Worker, first: bool) -> void:
		if first:
			_state.chronicle.add(&"illness", illness.def.outbreak_text.format({"name": worker.display_name}), [worker]))
	illness.died.connect(_on_death)
	illness.life_saved.connect(func(saved: Worker, healer: Worker) -> void:
		_state.chronicle.add(&"story", "%s pulled %s through a grave fever." % [healer.display_name, saved.display_name], [saved, healer]))


func _on_married_name(worker: Worker, old_name: String) -> void:
	var words := {"old": old_name, "surname": worker.surname}
	_state.chronicle.add(&"name", def.married_name_text.format(words), [worker])


func _on_name_earned(worker: Worker, old_name: String) -> void:
	var words := {"old": old_name, "name": worker.display_name}
	_state.chronicle.add(&"name", def.earned_name_text.format(words), [worker])


func _on_child_born(child: Worker, mother: Worker, father: Worker) -> void:
	var words := {"name": child.display_name, "mother": mother.display_name, "father": father.display_name}
	_state.chronicle.add(&"birth", def.birth_text.format(words), [child, mother, father])


func _on_newcomer(worker: Worker) -> void:
	_state.chronicle.add(&"newcomer", def.newcomer_text.format({"name": worker.display_name}), [worker])


func _on_stranger_left(person: Worker, turned_away: bool) -> void:
	var text := def.turned_away_text if turned_away else def.moved_on_text
	_state.chronicle.add(&"stranger", text.format({"name": person.display_name}), [])


func _on_came_of_age(worker: Worker) -> void:
	_state.chronicle.add(&"of_age", def.of_age_text.format({"name": worker.display_name}), [worker])


func _on_harvest(_cell: Vector2i, crop: CropDef, farmer: Worker) -> void:
	var year := _state.clock.year()
	var key := "%s:%d" % [crop.id, year]
	if farmer == null or _state.chronicle.recorded_harvests.has(key):
		return
	_state.chronicle.recorded_harvests[key] = true
	var words := {"name": farmer.display_name, "crop": crop.display_name.to_lower(), "year": year}
	_state.chronicle.add(&"first_harvest", def.harvest_text.format(words), [farmer])


func _on_assignment(worker: Worker, building: PlacedBuilding) -> void:
	if building == null or building.type.required_profession == null:
		return
	if _state.chronicle.has_entry(&"first_job", worker.settler_id):
		return
	var words := {"name": worker.display_name, "job": building.type.required_profession.display_name.to_lower()}
	_state.chronicle.add(&"first_job", def.first_job_text.format(words), [worker])


func _on_level_up(worker: Worker, skill: SkillDef, reached: int) -> void:
	if not def.story_skill_levels.has(reached):
		return
	var words := {"name": worker.display_name, "level": reached, "skill": skill.display_name}
	_state.chronicle.add(&"skill", def.skill_text.format(words), [worker])


func _on_death(worker: Worker, line: String) -> void:
	_state.chronicle.add(&"death", line, [worker])


func _on_feast(settlers: Array[Worker]) -> void:
	_state.chronicle.add(&"feast", def.feast_text, settlers)


func _on_promoted(rank: RankDef) -> void:
	_state.chronicle.add(&"rank", def.rank_text.format({"rank": rank.display_name, "village": _state.identity.village_name}))


func _on_grove_felled() -> void:
	_state.chronicle.add(&"grove", def.grove_felled_text)


func _on_grove_matured() -> void:
	_state.chronicle.add(&"grove", def.grove_matured_text)


func _on_letter(_letter: LetterDef, choice: LetterChoiceDef, arrived: Array[Worker]) -> void:
	if not choice.story.is_empty():
		_state.chronicle.add(&"letter", choice.story, arrived)


func _on_bond(first: Worker, second: Worker, kind: SocialSystem.Kind) -> void:
	var texts := {
		SocialSystem.Kind.FRIENDS: def.friends_text,
		SocialSystem.Kind.RIVALS: def.rivals_text,
		SocialSystem.Kind.COUPLE: def.couple_text,
	}
	var text: String = texts[kind]
	var words := {"first": first.display_name, "second": second.display_name}
	_state.chronicle.add(&"bond", text.format(words), [first, second])


func _on_cold(_count: int) -> void:
	for entry in _state.chronicle.entries:
		if entry.kind == &"cold" and _state.clock.day() - entry.day < def.cold_repeat_days:
			return
	_state.chronicle.add(&"cold", def.cold_text)


func _on_tavern(worker: Worker, _tavern: PlacedBuilding) -> void:
	for entry in _state.chronicle.entries:
		if entry.kind == &"tavern":
			return
	_state.chronicle.add(&"tavern", def.tavern_text.format({"name": worker.display_name}), [worker])


## Only the first building of a blaze; the ones it spreads to are told if they burn down.
func _on_fire(building: PlacedBuilding, spread: bool) -> void:
	if not spread:
		_state.chronicle.add(&"fire", def.fire_text.format({"building": building.display_name}))


func _on_fire_out(building: PlacedBuilding) -> void:
	_state.chronicle.add(&"fire_out", def.fire_out_text.format({"building": building.display_name}))


func _on_burned(building: PlacedBuilding) -> void:
	_state.chronicle.add(&"burned", def.burned_text.format({"building": building.display_name}))

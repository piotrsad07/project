class_name MessageRecorder
extends RefCounted
## Listens to the game and turns what happens into news for the message log. No nodes.

var _log: MessageLog


func _init(state: GameState, system: WorkerSystem, population: PopulationSystem,
		illness: IllnessSystem, chronicle_def: ChronicleDef) -> void:
	_log = state.messages
	system.life.news.connect(func(text: String, who: Worker) -> void: _log.add(&"village", text, who))
	system.life.died.connect(_on_old_age_death)
	system.combat.died.connect(func(who: Worker, line: String) -> void: _log.add(&"death", line, who))
	population.stranger_arrived.connect(func(who: Worker) -> void:
		_log.add(&"stranger", "%s waits at the gate" % who.display_name))
	population.newcomer_arrived.connect(func(who: Worker) -> void:
		_log.add(&"newcomer", "%s has arrived" % who.display_name, who))
	population.child_born.connect(func(who: Worker, _mother: Worker, _father: Worker) -> void:
		_log.add(&"birth", "%s was born" % who.display_name, who))
	illness.fell_ill.connect(func(who: Worker, _first: bool) -> void:
		_log.add(&"illness", illness.def.fell_ill_text.format({"name": who.display_name}), who))
	illness.died.connect(func(who: Worker, line: String) -> void: _log.add(&"death", line, who))
	illness.life_saved.connect(func(saved: Worker, healer: Worker) -> void:
		_log.add(&"village", "%s owes %s their life" % [saved.display_name, healer.display_name], saved))
	illness.debt_repaid.connect(func(saved: Worker, healer: Worker) -> void:
		_log.add(&"village", "%s sat up with %s and repaid a life owed" % [saved.display_name, healer.display_name], saved))
	system.fire.fire_started.connect(func(where: PlacedBuilding, spread: bool) -> void:
		var text := "The fire spreads to %s!" if spread else "Fire at %s!"
		_log.add(&"fire", text % where.display_name, null, where))
	system.fire.fire_put_out.connect(func(where: PlacedBuilding) -> void:
		_log.add(&"fire", "The fire at %s is out" % where.display_name, null, where))
	system.fire.building_burned.connect(func(where: PlacedBuilding) -> void:
		_log.add(&"fire", "%s burned down" % where.display_name, null, where))
	system.worker_levelled_up.connect(func(who: Worker, skill: SkillDef, reached: int) -> void:
		_log.add(&"skill", WorkerText.level_up_message(who, skill, reached), who))
	system.earned.name_earned.connect(func(who: Worker, old_name: String) -> void:
		_log.add(&"name", chronicle_def.earned_name_text.format({"old": old_name, "name": who.display_name}), who))
	state.grove.felled.connect(func() -> void:
		_log.add(&"village", "The sacred grove was felled. Its blessing is gone"))
	state.grove.matured.connect(func() -> void:
		_log.add(&"village", "The sacred grove has stood a year. The sick mend faster"))
	state.construction_finished.connect(func(building: PlacedBuilding, _site: ConstructionSite) -> void:
		if not building.type.drag_line:   # a wall is dozens of pieces
			_log.add(&"built", "%s is finished" % building.display_name, null, building))
	state.research.completed.connect(func(research: ResearchDef) -> void:
		_log.add(&"research", "Research done: %s" % research.display_name))
	state.ranks.promoted.connect(func(rank: RankDef) -> void:
		_log.add(&"rank", "%s is now a %s! See the Village scroll." % [state.identity.village_name, rank.display_name]))
	state.letter_answered.connect(func(_letter: LetterDef, choice: LetterChoiceDef, arrived: Array[Worker]) -> void:
		if not choice.story.is_empty():
			_log.add(&"letter", choice.story)
		for who in arrived:
			_log.add(&"newcomer", "%s has arrived" % who.display_name, who))


## Also logs the food running low, as the village needs note sees it.
func connect_needs(needs: VillageNeeds) -> void:
	needs.food_ran_low.connect(func(text: String) -> void: _log.add(&"food_low", text))


## A death from old age is already logged as village news: only give that line its kind.
func _on_old_age_death(who: Worker, line: String) -> void:
	if not _log.entries.is_empty() and _log.entries[-1].text == line:
		_log.entries[-1].kind = &"death"
	else:
		_log.add(&"death", line, who)

class_name AnswerLetterCommand
extends Command
## "Give this answer to the waiting letter." Pays the cost, hands out the reward, lets the
## newcomers in and sends GameState.letter_answered.

var choice_index: int
## The settlers who joined, filled in by apply().
var arrived: Array[Worker] = []
var _system: WorkerSystem
var _pathfinding: PathfindingService
var _unit: UnitDef


func _init(index: int, system: WorkerSystem, pathfinding: PathfindingService, unit: UnitDef) -> void:
	choice_index = index
	_system = system
	_pathfinding = pathfinding
	_unit = unit


func is_valid(state: GameState) -> bool:
	var choice := _choice(state)
	return choice != null and unavailable_reason(state, choice).is_empty()


## Why this answer can't be given right now ("" if it can).
func unavailable_reason(state: GameState, choice: LetterChoiceDef) -> String:
	var missing := state.stockpile.missing(choice.cost)
	if not missing.is_empty():
		return "Needs %s more" % StockpileService.describe(missing)
	if choice.newcomers > _free_beds(state):
		return "Not enough free beds (build another house)"
	return ""


func apply(state: GameState) -> void:
	var letter := state.letters.waiting()
	var choice := _choice(state)
	state.stockpile.spend(choice.cost)
	_give(state, choice.reward)
	_let_in(state, choice.newcomers)
	_add_effect(state, letter, choice)
	state.letters.remember(letter.id, state.clock.day(), choice.label, choice.story)
	state.letters.close_waiting(state.clock.day())
	state.letter_answered.emit(letter, choice, arrived)


func _add_effect(state: GameState, letter: LetterDef, choice: LetterChoiceDef) -> void:
	if choice.effect_stat == &"" or choice.effect_days <= 0:
		return
	var hours := float(choice.effect_days * state.clock.def.hours_per_day)
	state.add_village_effect(StringName("letter_%s" % letter.id), choice.effect_stat, choice.effect_amount, hours)


func _choice(state: GameState) -> LetterChoiceDef:
	var letter := state.letters.waiting()
	if letter == null or choice_index < 0 or choice_index >= letter.choices.size():
		return null
	return letter.choices[choice_index]


## Goods go to the storehouses; the rest lies in a pile near the middle of the village.
func _give(state: GameState, reward: Dictionary[ResourceDef, int]) -> void:
	if reward.is_empty():
		return
	var leftover := state.stockpile.add(reward)
	var type := state.letters.catalog.overflow_pile
	if leftover.is_empty() or type == null:
		return
	var spot: Variant = state.find_building_spot(type, _village_cell(state))
	if spot != null:
		state.add_pile(type, spot as Vector2i, 0, leftover)


func _village_cell(state: GameState) -> Vector2i:
	if not state.buildings.is_empty():
		return state.buildings[0].entrance_cell()
	return Vector2i(int(state.map.width / 2.0), int(state.map.height / 2.0))


## Finished houses with an open entrance and a free adult bed, one entry per free bed.
func _bed_houses(state: GameState) -> Array[PlacedBuilding]:
	var beds: Array[PlacedBuilding] = []
	for house in state.buildings:
		if not _system.has_free_bed(house, false) or not _pathfinding.is_entrance_open(house):
			continue
		var adults := _system.workers_of(house).filter(func(w: Worker) -> bool: return not w.is_child())
		for i in house.type.adult_beds - house.guests - adults.size():
			beds.append(house)
	return beds


func _free_beds(state: GameState) -> int:
	return _bed_houses(state).size()


func _let_in(state: GameState, count: int) -> void:
	for i in count:
		var beds := _bed_houses(state)
		if beds.is_empty():
			return
		var worker := _system.spawn_worker(_unit, beds[0])
		if worker != null:
			arrived.append(worker)

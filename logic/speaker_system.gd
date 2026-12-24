class_name SpeakerSystem
extends RefCounted
## Each new year the village picks its speaker: the grown-up with the most friends and fewest
## feuds (the older one on a tie). Their traits colour the year. Numbers: SpeakerDef. No nodes.

const WORK_EFFECT := &"speaker_work"
const MOVE_EFFECT := &"speaker_move"
const HUNGER_EFFECT := &"speaker_hunger"
## Longer than any game: the effect ends when the speaker changes.
const LASTS_HOURS := 1.0e9

var def: SpeakerDef = load("res://data/speaker.tres")
var _state: GameState
var _system: WorkerSystem
var _social: SocialSystem


func _init(state: GameState, system: WorkerSystem, social: SocialSystem) -> void:
	_state = state
	_system = system
	_social = social
	system.worker_removed.connect(_on_worker_removed)


func on_new_day() -> void:
	if _social != null and _state.clock.year() > _state.speaker.year:
		choose()


## The speaker, or null.
func speaker() -> Worker:
	return _system.worker_by_id(_state.speaker.settler_id) if _state.speaker.settler_id != 0 else null


## Picks a speaker now. With too few grown-ups there is none, and the village tries again.
func choose() -> void:
	var adults := _system.workers.filter(func(worker: Worker) -> bool: return not worker.is_child())
	if _social == null or adults.size() < def.min_adults:
		_apply(null)
		return
	var best: Worker = adults[0]
	for worker: Worker in adults:
		if _ranks_above(worker, best):
			best = worker
	_state.speaker.year = _state.clock.year()
	_apply(best)
	var text := def.chosen_text.format({"name": best.display_name})
	_state.chronicle.add(&"speaker", text, [best])
	_state.messages.add(&"village", text, best)


func _ranks_above(first: Worker, second: Worker) -> bool:
	var a := _standing(first)
	var b := _standing(second)
	return a > b or (a == b and first.age > second.age)


## Friends minus feuds among those who live here.
func _standing(worker: Worker) -> int:
	var total := 0
	for other in _system.workers:
		if other == worker:
			continue
		if _social.are_friends(worker, other):
			total += 1
		elif _social.are_rivals(worker, other):
			total -= 1
	return total


func _apply(chosen: Worker) -> void:
	var now := _state.speaker
	now.settler_id = chosen.settler_id if chosen != null else 0
	now.work_speed = 0.0
	now.move_speed = 0.0
	now.hunger_drain = 0.0
	now.happiness = 0
	if chosen != null:
		for item in chosen.traits:
			now.work_speed += def.work_speed.get(item.id, 0.0)
			now.move_speed += def.move_speed.get(item.id, 0.0)
			now.hunger_drain += def.hunger_drain.get(item.id, 0.0)
			now.happiness += def.happiness.get(item.id, 0)
	_set_effect(WORK_EFFECT, Stats.WORK_SPEED, now.work_speed)
	_set_effect(MOVE_EFFECT, Stats.MOVE_SPEED, now.move_speed)
	_set_effect(HUNGER_EFFECT, Stats.HUNGER_DRAIN, now.hunger_drain)


func _set_effect(id: StringName, stat: StringName, amount: float) -> void:
	if is_zero_approx(amount):
		_state.effects.remove(id)
	else:
		_state.add_village_effect(id, stat, amount, LASTS_HOURS)


## The speaker died or left: someone else takes over at once.
func _on_worker_removed(worker: Worker) -> void:
	if worker.settler_id != _state.speaker.settler_id:
		return
	choose()
	if _state.speaker.settler_id == 0:
		_state.speaker.year = _state.clock.year() - 1

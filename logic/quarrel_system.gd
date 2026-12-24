class_name QuarrelSystem
extends RefCounted
## Two grown-ups in a feud (craft feuds too) sometimes ask the player to judge. Siding with one
## ends the feud for now: the winner is pleased, the loser remembers. Numbers: QuarrelDef.
## No nodes.

var def: QuarrelDef = load("res://data/quarrel.tres")
## The dice. Set rng.seed in tests.
var rng := RandomNumberGenerator.new()
var _state: GameState
var _system: WorkerSystem
var _social: SocialSystem


func _init(state: GameState, system: WorkerSystem, social: SocialSystem) -> void:
	_state = state
	_system = system
	_social = social
	rng.randomize()
	system.worker_removed.connect(_on_worker_removed)


func on_new_day() -> void:
	if _social == null:
		return
	if _state.quarrel.first_id != 0:
		_wait_another_day()
	elif _state.clock.day() >= _state.quarrel.next_day:
		_bring_one()


## The two waiting for a judgement, or [] (also once their feud has ended by itself).
func pair() -> Array[Worker]:
	var result: Array[Worker] = []
	if _social == null or _state.quarrel.first_id == 0:
		return result
	var first := _system.worker_by_id(_state.quarrel.first_id)
	var second := _system.worker_by_id(_state.quarrel.second_id)
	if first != null and second != null and _social.are_rivals(first, second):
		result.assign([first, second])
	return result


## Puts these two before the player.
func raise(first: Worker, second: Worker) -> void:
	var waiting := _state.quarrel
	var today := _state.clock.day()
	waiting.first_id = first.settler_id
	waiting.second_id = second.settler_id
	waiting.days_left = def.wait_days
	waiting.next_day = today + def.every_days
	waiting.pair_days[_key(first, second)] = today + def.pair_days


## Sides with `winner_id` (0 = stay out of it). Use JudgeQuarrelCommand.
func judge(winner_id: int) -> void:
	var two := pair()
	_state.quarrel.clear()
	if two.is_empty() or winner_id == 0:
		return
	var winner := two[0] if two[0].settler_id == winner_id else two[1]
	var loser := two[1] if winner == two[0] else two[0]
	var hours := float(_state.clock.def.hours_per_day)
	_system.happiness.add_moment(winner, def.won_text.format({"other": loser.display_name}),
			def.winner_points, def.winner_days * hours)
	_system.happiness.add_moment(loser, def.lost_text.format({"other": winner.display_name}),
			def.loser_points, def.loser_days * hours)
	_social.add_affinity(winner, loser, def.closeness_after - _social.bond_of(winner, loser).score)
	_system.happiness.refresh()
	var text := def.judged_text.format({"winner": winner.display_name, "loser": loser.display_name})
	_state.chronicle.add(&"quarrel", text, [winner, loser])
	_state.messages.add(&"people", text, loser)


func _wait_another_day() -> void:
	var two := pair()
	_state.quarrel.days_left -= 1
	if two.is_empty():
		_state.quarrel.clear()
	elif _state.quarrel.days_left <= 0:
		_state.quarrel.clear()
		var words := {"first": two[0].display_name, "second": two[1].display_name}
		_state.messages.add(&"people", def.lapsed_text.format(words), two[0])


func _bring_one() -> void:
	var today := _state.clock.day()
	var candidates: Array = []
	var workers := _system.workers
	for i in workers.size():
		for j in range(i + 1, workers.size()):
			var first := workers[i]
			var second := workers[j]
			if first.is_child() or second.is_child() or not _social.are_rivals(first, second):
				continue
			if today >= int(_state.quarrel.pair_days.get(_key(first, second), 0)):
				candidates.append([first, second])
	if candidates.is_empty():
		return
	var chosen: Array = candidates[rng.randi_range(0, candidates.size() - 1)]
	raise(chosen[0], chosen[1])
	_state.messages.add(&"people", "%s and %s want your judgement" % [chosen[0].display_name, chosen[1].display_name], chosen[0])


static func _key(first: Worker, second: Worker) -> String:
	return "%d:%d" % [mini(first.settler_id, second.settler_id), maxi(first.settler_id, second.settler_id)]


func _on_worker_removed(worker: Worker) -> void:
	if worker.settler_id in [_state.quarrel.first_id, _state.quarrel.second_id]:
		_state.quarrel.clear()

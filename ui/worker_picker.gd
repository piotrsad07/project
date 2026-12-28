class_name WorkerPicker
extends OptionButton
## A drop-down of everyone who could work in a building, best skill first (WorkerRanking).
## Choosing one assigns them with AssignWorkerCommand; someone with another job moves.
## The list is filled again each time it opens.

const PROMPT := "Pick worker..."

var _state: GameState
var _system: WorkerSystem
var _building: PlacedBuilding


func _init(state: GameState, system: WorkerSystem, building: PlacedBuilding) -> void:
	_state = state
	_system = system
	_building = building
	focus_mode = Control.FOCUS_NONE
	fit_to_longest_item = false
	clip_text = true
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fill()
	get_popup().about_to_popup.connect(fill)
	item_selected.connect(_on_picked)


func fill() -> void:
	clear()
	add_item(PROMPT)
	for worker in WorkerRanking.candidates(_state, _system.workers, _building):
		_add_worker(worker)
		set_item_metadata(item_count - 1, worker)
	disabled = item_count == 1


## One line, with the flame of their passion for this work at its left.
func _add_worker(worker: Worker) -> void:
	var row := line(_state, worker, _building)
	var skill := WorkerRanking.skill_for(worker, _building)
	var passion := worker.skills.special_passion(skill) if skill != null else null
	if passion == null or passion.icon == null:
		add_item(row)
		return
	add_icon_item(passion.icon, row)
	set_item_tooltip(item_count - 1, "%s: %s" % [skill.display_name, PassionIcon.describe(passion)])


## E.g. "Aldric · Woodcutting 3 · Hauler".
static func line(state: GameState, worker: Worker, building: PlacedBuilding) -> String:
	var parts: PackedStringArray = [worker.display_name]
	var skill := WorkerRanking.skill_for(worker, building)
	if skill != null:
		parts.append("%s %d" % [skill.display_name, worker.skills.level(skill)])
	parts.append("free" if state.workplace_of(worker) == null else WorkerText.profession_name(worker))
	return " · ".join(parts)


func _on_picked(index: int) -> void:
	if index > 0:
		_state.execute(AssignWorkerCommand.new(get_item_metadata(index) as Worker, _building))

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
		add_item(line(_state, worker, _building))
		set_item_metadata(item_count - 1, worker)
	disabled = item_count == 1


## E.g. "Aldric · Woodcutting 3 (Burning) · Hauler".
static func line(state: GameState, worker: Worker, building: PlacedBuilding) -> String:
	var parts: PackedStringArray = [worker.display_name]
	var skill := WorkerRanking.skill_for(worker, building)
	if skill != null:
		var text := "%s %d" % [skill.display_name, worker.skills.level(skill)]
		var passion := worker.skills.passion_of(skill)
		if passion != null and passion != worker.skills.base_passion:
			text += " (%s)" % passion.display_name
		parts.append(text)
	parts.append("free" if state.workplace_of(worker) == null else worker.profession_name())
	return " · ".join(parts)


func _on_picked(index: int) -> void:
	if index > 0:
		_state.execute(AssignWorkerCommand.new(get_item_metadata(index) as Worker, _building))

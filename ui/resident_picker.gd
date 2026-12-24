class_name ResidentPicker
extends OptionButton
## A house's drop-down of settlers who can move into a free bed (SetHomeCommand).

const PROMPT := "Move someone in..."
const FULL_PROMPT := "No free adult bed: swap from a settler's panel"
const NOBODY_PROMPT := "Nobody to move in"

## A move left children behind (the message to show).
signal notice(message: String)

var _state: GameState
var _system: WorkerSystem
var _house: PlacedBuilding


func _init(state: GameState, system: WorkerSystem, house: PlacedBuilding) -> void:
	_state = state
	_system = system
	_house = house
	focus_mode = Control.FOCUS_NONE
	fit_to_longest_item = false
	clip_text = true
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	item_selected.connect(choose)
	get_popup().about_to_popup.connect(fill)
	fill()


func fill() -> void:
	clear()
	var movers := HomeChoices.movers_into(_system, _house)
	var empty_prompt := NOBODY_PROMPT if _system.has_free_bed(_house, false) else FULL_PROMPT
	add_item(empty_prompt if movers.is_empty() else PROMPT)
	for worker in movers:
		add_item("%s (%s)" % [worker.display_name, SettlerList.cell(worker, SettlerList.Column.HOME)])
		set_item_metadata(item_count - 1, worker)
	disabled = item_count == 1


func choose(index: int) -> void:
	if index <= 0 or index >= item_count:
		return
	var command := SetHomeCommand.new(_system, get_item_metadata(index) as Worker, _house)
	if _state.execute(command) and not command.children_left.is_empty():
		notice.emit(HomeChoices.children_left_text(command.children_left))

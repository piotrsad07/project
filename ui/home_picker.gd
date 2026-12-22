class_name HomePicker
extends OptionButton
## A drop-down of houses a settler can move to; choosing one runs SetHomeCommand.

const PROMPT := "Move to another home..."

## A move left children behind (the message to show).
signal notice(message: String)

var _state: GameState
var _system: WorkerSystem
var _worker: Worker


func _init() -> void:
	focus_mode = Control.FOCUS_NONE
	fit_to_longest_item = false
	clip_text = true
	item_selected.connect(choose)


func setup(state: GameState, system: WorkerSystem) -> void:
	_state = state
	_system = system
	get_popup().about_to_popup.connect(fill)


func show_worker(worker: Worker) -> void:
	_worker = worker
	fill()


## Rebuilds the list (left alone while it is open).
func fill() -> void:
	if _worker == null or _state == null:
		return
	clear()
	add_item(PROMPT)
	for choice in HomeChoices.for_worker(_state, _system, _worker):
		add_item(line(choice))
		set_item_metadata(item_count - 1, choice)
	disabled = item_count == 1


## "House 2 (free bed)", "House 3: swap with Anna Miller".
func line(choice: Dictionary) -> String:
	var house: PlacedBuilding = choice["house"]
	var other: Worker = choice["swap_with"]
	if other == null:
		return "%s (free bed)" % house.display_name
	if _worker.home == null:
		return "%s: take the bed of %s" % [house.display_name, other.display_name]
	return "%s: swap with %s" % [house.display_name, other.display_name]


func choose(index: int) -> void:
	if index <= 0 or index >= item_count:
		return
	var choice: Dictionary = get_item_metadata(index)
	var command := SetHomeCommand.new(_system, _worker, choice["house"], choice["swap_with"])
	if _state.execute(command) and not command.children_left.is_empty():
		notice.emit(HomeChoices.children_left_text(command.children_left))
	fill()

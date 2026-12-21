class_name JobsPanel
extends ParchmentScroll
## The Jobs tab: every worker with its profession and what it is doing, and every building
## with worker slots, where workers can be assigned (nearest free one, or picked by name)
## and unassigned. Open and close it with the Jobs button or the J key.
## Changes go through AssignWorkerCommand and UnassignWorkerCommand. The list is rebuilt when
## workers or buildings come and go; a worker's line just changes text when its state changes.

const PICK_PROMPT := "Pick worker..."

## The mouse is over a workplace name (null = no longer over one).
signal building_hovered(building: PlacedBuilding)
## The mouse is over a worker's name (null = no longer over one).
signal worker_hovered(worker: Worker)
## A workplace name was clicked.
signal building_clicked(building: PlacedBuilding)
## A worker's name was clicked.
signal worker_clicked(worker: Worker)

## What the mouse is over now, so "nothing" is only sent when something was hovered.
var _hovered_building: PlacedBuilding
var _hovered_worker: Worker

var _state: GameState
var _system: WorkerSystem
## Every profession, for the "how many of each" line (optional).
var _professions: ProfessionCatalog
## The label showing each worker's line, so it can be updated without a rebuild.
var _worker_labels: Dictionary[Worker, Label] = {}


func _ready() -> void:
	super()
	opened.connect(refresh)
	closed.connect(_clear_hover)


## Connects the panel to the game. Call once, after the WorkerSystem exists.
func setup(state: GameState, system: WorkerSystem, professions: ProfessionCatalog = null) -> void:
	_state = state
	_system = system
	_professions = professions
	state.building_placed.connect(_on_change.unbind(1))
	state.building_removed.connect(_on_change.unbind(1))
	state.construction_finished.connect(_on_change.unbind(2))
	state.worker_assignment_changed.connect(_on_change.unbind(2))
	system.worker_spawned.connect(_on_worker_spawned)
	system.worker_removed.connect(_on_change.unbind(1))
	for worker in system.workers:
		worker.state_changed.connect(_update_worker_label.bind(worker))
	refresh()



## Builds all rows again from the game state.
func refresh() -> void:
	if _state == null:
		return
	_clear_hover()
	for child in content().get_children():
		content().remove_child(child)
		child.queue_free()
	_worker_labels.clear()
	_add_heading("Workers (%d)" % _system.workers.size())
	if _professions != null:
		_add_label(profession_counts(_system.workers, _professions), &"ParchmentMutedLabel")
	for worker in _system.workers:
		var label := _add_label("")
		_make_worker_hoverable(label, worker)
		_worker_labels[worker] = label
		_update_worker_label(worker)
	_add_heading("Workplaces")
	var any := false
	for building in _state.buildings:
		if building.type.worker_slots > 0 and not building.is_under_construction():
			_add_building_rows(building)
			any = true
	if not any:
		_add_label("No buildings with worker slots yet.", &"ParchmentMutedLabel")


## How many workers have each profession in the catalog, e.g. "Hauler 1 · Woodcutter 1".
## Follows the catalog's order, so a new profession shows up without code changes.
static func profession_counts(workers: Array[Worker], catalog: ProfessionCatalog) -> String:
	var parts: PackedStringArray = []
	for profession in catalog.professions:
		var count := workers.filter(func(w: Worker) -> bool: return w.profession() == profession).size()
		parts.append("%s %d" % [profession.display_name, count])
	return " · ".join(parts)


## One line per worker: "Aldric: Woodcutter, Working inside, Woodcutting 1 (40%)".
static func worker_line(worker: Worker) -> String:
	var line := "%s: %s, %s" % [worker.display_name, worker.profession_name(), worker.state_text()]
	var skill := worker.skill_text()
	if skill != "":
		line += ", " + skill
	if worker.get("hunger_def") != null:
		line += ", Hunger %d" % int(round(worker.hunger))
		if worker.hunger < worker.hunger_def.eat_below:
			line += " (hungry)"
	return line


func _add_building_rows(building: PlacedBuilding) -> void:
	var assigned := _state.assigned_workers(building)
	var header := _add_label("%s  %d/%d" % [building.display_name, assigned.size(), building.type.worker_slots])
	_make_hoverable(header, _hover_building.bind(building), building_clicked.emit.bind(building))
	for worker in assigned:
		var row := _add_row()
		var name_label := Label.new()
		name_label.theme_type_variation = &"ParchmentLabel"
		name_label.text = "  " + worker.display_name
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(name_label)
		_make_worker_hoverable(name_label, worker)
		_make_button(row, "Unassign").pressed.connect(_unassign.bind(worker))
	for i in _state.free_slots(building):
		var row := _add_row()
		_make_button(row, "Auto-assign").pressed.connect(_auto_assign.bind(building))
		row.add_child(_make_picker(building))


func _make_worker_hoverable(label: Label, worker: Worker) -> void:
	_make_hoverable(label, _hover_worker.bind(worker), worker_clicked.emit.bind(worker))


## Makes a label react to the mouse: `on_hover` is called with true when the mouse enters and
## false when it leaves, `on_click` when the left button (select_building) is pressed on it.
func _make_hoverable(label: Label, on_hover: Callable, on_click: Callable) -> void:
	label.mouse_filter = Control.MOUSE_FILTER_STOP
	label.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	label.mouse_entered.connect(on_hover.bind(true))
	label.mouse_exited.connect(on_hover.bind(false))
	label.gui_input.connect(_on_label_input.bind(label, on_click))


func _on_label_input(event: InputEvent, label: Label, on_click: Callable) -> void:
	if event.is_action_pressed("select_building"):
		on_click.call()
		label.accept_event()


func _hover_building(entered: bool, building: PlacedBuilding) -> void:
	_hovered_building = building if entered else null
	building_hovered.emit(_hovered_building)


func _hover_worker(entered: bool, worker: Worker) -> void:
	_hovered_worker = worker if entered else null
	worker_hovered.emit(_hovered_worker)


## Tells listeners nothing is hovered any more (rows that are freed never send mouse_exited).
func _clear_hover() -> void:
	if _hovered_building != null:
		_hovered_building = null
		building_hovered.emit(null)
	if _hovered_worker != null:
		_hovered_worker = null
		worker_hovered.emit(null)


## A drop-down of free workers by name; choosing one assigns it.
func _make_picker(building: PlacedBuilding) -> OptionButton:
	var picker := OptionButton.new()
	picker.theme_type_variation = &"ParchmentOptionButton"
	picker.focus_mode = Control.FOCUS_NONE
	picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	picker.add_item(PICK_PROMPT)
	var free := _free_workers()
	for worker in free:
		picker.add_item(worker.display_name)
		picker.set_item_metadata(picker.item_count - 1, worker)
	picker.disabled = free.is_empty()
	picker.item_selected.connect(_on_picked.bind(picker, building))
	return picker


## Workers with no workplace, sorted by name.
func _free_workers() -> Array[Worker]:
	var free: Array[Worker] = _system.workers.filter(func(w: Worker) -> bool: return _state.workplace_of(w) == null)
	free.sort_custom(func(a: Worker, b: Worker) -> bool: return a.display_name < b.display_name)
	return free


func _auto_assign(building: PlacedBuilding) -> void:
	var worker := _system.best_free_worker(building)
	if worker != null:
		_state.execute(AssignWorkerCommand.new(worker, building))


func _on_picked(index: int, picker: OptionButton, building: PlacedBuilding) -> void:
	if index <= 0:
		return
	var worker := picker.get_item_metadata(index) as Worker
	_state.execute(AssignWorkerCommand.new(worker, building))


func _unassign(worker: Worker) -> void:
	_state.execute(UnassignWorkerCommand.new(worker))


func _on_worker_spawned(worker: Worker) -> void:
	worker.state_changed.connect(_update_worker_label.bind(worker))
	_on_change()


## Rebuilt at the end of the frame, so several changes at once cause one rebuild (and a button
## is never freed while its own `pressed` signal is still running).
func _on_change() -> void:
	refresh.call_deferred()


func _update_worker_label(worker: Worker) -> void:
	var label: Label = _worker_labels.get(worker)
	if label != null and is_instance_valid(label):
		label.text = worker_line(worker)


func _add_heading(text: String) -> void:
	_add_label(text, &"ParchmentHeadingLabel")


func _add_label(text: String, variation: StringName = &"ParchmentLabel") -> Label:
	var label := Label.new()
	label.theme_type_variation = variation
	label.text = text
	# Without wrapping, a long line stretches the whole sheet past the scroll's edges.
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content().add_child(label)
	return label


func _add_row() -> HBoxContainer:
	var row := HBoxContainer.new()
	content().add_child(row)
	return row


func _make_button(parent: Control, text: String) -> Button:
	var button := Button.new()
	button.theme_type_variation = &"ParchmentButton"
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	parent.add_child(button)
	return button

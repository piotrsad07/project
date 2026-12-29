class_name JobsPanel
extends ParchmentScroll
## The Jobs tab: every worker with its profession and what it is doing, and every building
## with worker slots, where workers can be assigned (nearest free one, or picked from a list
## sorted by skill) and unassigned. Each grown settler has buttons for their helping priorities
## and a Swap button: press it on one settler, then "Swap with" on another to trade their jobs.
## Flames show who has a passion for which work. Open and close it with the Jobs button or J.
## Changes go through AssignWorkerCommand, UnassignWorkerCommand, SwapJobsCommand
## and SetWorkPriorityCommand. The settlers' rows are made once and kept, so opening the tab again
## is quick with a big village; the workplaces are rebuilt when workers or buildings change.

const PRIORITY_NAMES: Array[String] = ["Build", "Haul", "Clear"]
const SWAP_TEXT := "Swap"
const SWAP_WITH_TEXT := "Swap with"
const SWAP_CANCEL_TEXT := "Cancel"
const PICKED_TEXT := " · picked to swap"
## Column widths of the settlers' table (the name column takes the rest). The order is
## Settler, Hunger, Traits, Build, Haul, Clear, Swap.
const ROW_GAP := 2
const HUNGER_WIDTH := 56.0
const TRAITS_WIDTH := 230.0
const LEVEL_WIDTH := 52.0
const SWAP_WIDTH := 92.0
const SHOW_ROLES_TEXT := "Show all roles"
const HIDE_ROLES_TEXT := "Hide empty roles"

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
## The name under the mouse (only a settler's own line survives a refresh).
var _hovered_label: Label

var _state: GameState
var _system: WorkerSystem
## Every profession, for the "how many of each" line (optional).
var _professions: ProfessionCatalog
## The label showing each worker's name, so it can be updated without a rebuild.
var _worker_labels: Dictionary[Worker, Label] = {}
## Each settler's priority buttons, in WorkPriorities.Kind order.
var _priority_buttons: Dictionary[Worker, Array] = {}
## The kept top part of the list: its heading lines and one block of rows per settler.
var _people: VBoxContainer
var _people_heading: Label
## The "Everyone" priority buttons, in WorkPriorities.Kind order.
var _everyone_buttons: Array[Button] = []
var _roles: HFlowContainer
var _show_all_roles: bool = false
## The detail line under each settler's name, and their hunger bar.
var _detail_labels: Dictionary[Worker, Label] = {}
var _hunger_bars: Dictionary[Worker, ProgressBar] = {}
var _blocks: Dictionary[Worker, VBoxContainer] = {}
## What each block was made from (grown-up or child, passions); a change means a new block.
var _block_keys: Dictionary[Worker, String] = {}
## Each grown settler's swap button.
var _swap_buttons: Dictionary[Worker, Button] = {}
## The settler whose Swap button was pressed, waiting for the second one (null = nobody).
var _swap_first: Worker
## The pop-up for settlers who are the best for several jobs (made when first needed).
var _auto_dialog: AutoAssignDialog
## What the last "Fill all workplaces" did (shown under the button until the scroll closes).
var _fill_note: String = ""


func _ready() -> void:
	super()
	opened.connect(refresh)
	closed.connect(_clear_hover)
	closed.connect(func() -> void: _fill_note = "")
	closed.connect(_cancel_swap)


## Connects the panel to the game. Call once, after the WorkerSystem exists.
func setup(state: GameState, system: WorkerSystem, professions: ProfessionCatalog = null) -> void:
	_state = state
	_system = system
	_professions = professions
	state.building_placed.connect(_on_change.unbind(1))
	state.work_orders_changed.connect(_on_change)
	state.building_removed.connect(_on_change.unbind(1))
	state.construction_finished.connect(_on_change.unbind(2))
	state.worker_assignment_changed.connect(_on_change.unbind(2))
	system.worker_spawned.connect(_on_worker_spawned)
	system.worker_removed.connect(_on_change.unbind(1))
	for worker in system.workers:
		worker.state_changed.connect(_on_worker_changed.bind(worker))


## Builds all rows again from the game state.
func refresh() -> void:
	if _state == null:
		return
	if _people == null:
		_build_people()
	# The workplace rows are rebuilt, so a hover on them ends. A settler's own line stays.
	if not _is_hovered_in(_people):
		_clear_hover()
	for child in content().get_children():
		if child != _people:
			content().remove_child(child)
			child.queue_free()
	_refresh_people()
	_add_heading("Workplaces")
	_add_fill_row()
	var workplaces := workplaces_in_order(_state)
	for building in workplaces:
		_add_building_rows(building)
	if workplaces.is_empty():
		_add_label("No buildings with worker slots yet.", &"ParchmentMutedLabel")


## Finished workplaces: nobody working, then partly filled, then full, then paused.
## Within each group they stay in building order.
static func workplaces_in_order(state: GameState) -> Array[PlacedBuilding]:
	var groups: Array[Array] = [[], [], [], []]
	for building in state.buildings:
		if building.type.worker_slots <= 0 or building.is_under_construction():
			continue
		var group := 2
		if building.work_paused:
			group = 3
		elif state.free_slots(building) > 0:
			group = 0 if state.assigned_workers(building).is_empty() else 1
		groups[group].append(building)
	var result: Array[PlacedBuilding] = []
	for group in groups:
		result.append_array(group)
	return result


func _build_people() -> void:
	_people = VBoxContainer.new()
	_people.add_theme_constant_override(&"separation", ROW_GAP)
	content().add_child(_people)
	_people_heading = _add_label("", &"ParchmentHeadingLabel", _people)
	if _professions != null:
		_roles = HFlowContainer.new()
		_people.add_child(_roles)
	_add_label("Free settlers help out in this order: 1 is first. Click to change.", &"ParchmentMutedLabel", _people)
	_add_label("To trade jobs, press Swap on one settler, then Swap with on another.", &"ParchmentMutedLabel", _people)
	var header := _add_row(_people)
	_add_cell(header, "Settler", 0.0)
	_add_cell(header, "Hunger", HUNGER_WIDTH, HORIZONTAL_ALIGNMENT_CENTER)
	_add_cell(header, "Traits", TRAITS_WIDTH, HORIZONTAL_ALIGNMENT_CENTER)
	for kind_name in PRIORITY_NAMES:
		_add_cell(header, kind_name, LEVEL_WIDTH, HORIZONTAL_ALIGNMENT_CENTER)
	_add_cell(header, SWAP_TEXT, SWAP_WIDTH, HORIZONTAL_ALIGNMENT_CENTER)
	_people.add_child(HSeparator.new())
	_add_everyone_row()


func _add_everyone_row() -> void:
	var row := _add_row(_people)
	var label := _add_cell(row, "Everyone", 0.0)
	label.tooltip_text = "Changes all settlers, and newcomers start with it"
	label.mouse_filter = Control.MOUSE_FILTER_PASS
	_add_gap(row, HUNGER_WIDTH)
	_add_gap(row, TRAITS_WIDTH)
	for kind: int in WorkPriorities.Kind.values():
		var button := _make_button(row, "")
		button.custom_minimum_size.x = LEVEL_WIDTH
		button.pressed.connect(_cycle_everyone.bind(kind))
		_everyone_buttons.append(button)
	_add_gap(row, SWAP_WIDTH)
	_people.add_child(HSeparator.new())


func _cycle_everyone(kind: WorkPriorities.Kind) -> void:
	var next := (_state.village_orders.level_of(kind) + 1) % (WorkPriorities.DEF.levels + 1)
	_state.execute(SetVillagePriorityCommand.new(_system, kind, next))
	_update_everyone()
	for worker: Worker in _blocks:
		_update_worker_label(worker)


func _update_everyone() -> void:
	for kind in _everyone_buttons.size():
		var level := _state.village_orders.level_of(kind as WorkPriorities.Kind)
		_everyone_buttons[kind].text = _level_text(level)
		_everyone_buttons[kind].tooltip_text = "Everyone: " + _priority_label(kind as WorkPriorities.Kind, level)


## A button chip per role that has somebody (or every role), and the toggle for the empty ones.
func _update_roles() -> void:
	if _roles == null:
		return
	for child in _roles.get_children():
		_roles.remove_child(child)
		child.queue_free()
	for profession in _professions.professions:
		var count := profession_count(_system.workers, profession)
		if count > 0 or _show_all_roles:
			var chip := Label.new()
			chip.theme_type_variation = &"ChipLabel"
			chip.text = "%s %d" % [profession.display_name, count]
			_roles.add_child(chip)
	var toggle_button := _make_button(_roles, HIDE_ROLES_TEXT if _show_all_roles else SHOW_ROLES_TEXT)
	toggle_button.pressed.connect(func() -> void:
		_show_all_roles = not _show_all_roles
		_update_roles.call_deferred())


## Drops the blocks of settlers who left, makes blocks for new or changed ones and updates the texts.
func _refresh_people() -> void:
	_update_everyone()
	_people_heading.text = "Workers (%d)" % _system.workers.size()
	_update_roles()
	for worker: Worker in _blocks.keys():
		if not _system.workers.has(worker):
			_drop_block(worker)
	if not _system.workers.has(_swap_first):
		_swap_first = null
	var first_block := _people.get_child_count() - _blocks.size()
	for i in _system.workers.size():
		var worker := _system.workers[i]
		var key := "%s %s %s %s %s" % [worker.is_child(), worker.is_elder(), worker.skills.passions_to_dictionary(),
				worker.days_until_known > 0, worker.traits.size()]
		if _block_keys.get(worker, "") != key:
			_drop_block(worker)
			_add_block(worker)
			_block_keys[worker] = key
		_people.move_child(_blocks[worker], first_block + i)
		_update_worker_label(worker)
	_update_swap_buttons()


## One settler's row in the table.
func _add_block(worker: Worker) -> void:
	var block := VBoxContainer.new()
	block.add_theme_constant_override(&"separation", ROW_GAP)
	_people.add_child(block)
	_blocks[worker] = block
	var row := _add_row(block)
	var names := VBoxContainer.new()
	names.add_theme_constant_override(&"separation", 0)
	names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(names)
	var label := _add_label("", &"ParchmentLabel", names)
	_make_worker_hoverable(label, worker)
	_worker_labels[worker] = label
	_detail_labels[worker] = _add_label("", &"ParchmentMutedLabel", names)
	_add_hunger(worker, row)
	_add_traits(worker, row)
	if not worker.is_child() and not worker.is_elder():
		_add_priority_cells(worker, row)
	else:
		for i in PRIORITY_NAMES.size():
			_add_gap(row, LEVEL_WIDTH)
		_add_gap(row, SWAP_WIDTH)
	block.add_child(HSeparator.new())


func _drop_block(worker: Worker) -> void:
	var block: VBoxContainer = _blocks.get(worker)
	if block == null:
		return
	if _is_hovered_in(block):
		_clear_hover()
	_people.remove_child(block)
	block.queue_free()
	_blocks.erase(worker)
	_block_keys.erase(worker)
	_worker_labels.erase(worker)
	_detail_labels.erase(worker)
	_hunger_bars.erase(worker)
	_priority_buttons.erase(worker)
	_swap_buttons.erase(worker)


## How many grown workers have this profession.
static func profession_count(workers: Array[Worker], profession: ProfessionDef) -> int:
	return workers.filter(func(w: Worker) -> bool:
		return not w.is_child() and w.profession() == profession).size()


## Every role with its count, e.g. "Hauler 1 · Woodcutter 1".
## Follows the catalog's order, so a new profession shows up without code changes.
static func profession_counts(workers: Array[Worker], catalog: ProfessionCatalog) -> String:
	var parts: PackedStringArray = []
	for profession in catalog.professions:
		parts.append("%s %d" % [profession.display_name, profession_count(workers, profession)])
	return " · ".join(parts)


## The small line under a settler's name: "Woodcutter, Working inside, Woodcutting 1 (40%)".
static func detail_line(worker: Worker) -> String:
	var line := "%s, %s" % [WorkerText.profession_name(worker), WorkerText.state_text(worker)]
	var skill := WorkerText.skill_text(worker)
	if skill != "":
		line += ", " + skill
	if _is_hungry(worker):
		line += " (hungry)"
	return line


static func _is_hungry(worker: Worker) -> bool:
	return worker.get("hunger_def") != null and worker.hunger < worker.hunger_def.eat_below


func _add_building_rows(building: PlacedBuilding) -> void:
	var assigned := _state.assigned_workers(building)
	var header := _add_label("%s  %d/%d" % [building.display_name, assigned.size(), building.worker_places()])
	_make_hoverable(header, _hover_building.bind(building), building_clicked.emit.bind(building))
	for worker in assigned:
		var row := _add_row()
		var name_label := Label.new()
		name_label.theme_type_variation = &"ParchmentLabel"
		name_label.text = "  " + worker.display_name
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(name_label)
		_make_worker_hoverable(name_label, worker)
		var skill := WorkerRanking.skill_for(worker, building)
		var passion := worker.skills.special_passion(skill) if skill != null else null
		if passion != null and passion.icon != null:
			row.add_child(_passion_icon(skill, passion))
		_make_button(row, "Unassign").pressed.connect(_unassign.bind(worker))
	for i in _state.free_slots(building):
		var row := _add_row()
		_make_button(row, "Auto-assign").pressed.connect(_auto_assign.bind(building))
		var picker := WorkerPicker.new(_state, _system, building)
		picker.theme_type_variation = &"ParchmentOptionButton"
		row.add_child(picker)


func _add_fill_row() -> void:
	_make_button(_add_row(), "Fill all workplaces").pressed.connect(_on_fill_pressed)
	if _fill_note != "":
		_add_label(_fill_note, &"ParchmentMutedLabel")


## Asks first when a settler is the best for several jobs.
func _on_fill_pressed() -> void:
	var questions := AutoAssign.questions(_state, _system)
	if questions.is_empty():
		_fill_all({})
		return
	if _auto_dialog == null:
		_auto_dialog = AutoAssignDialog.new()
		_auto_dialog.chosen.connect(_fill_all)
		get_parent().add_child(_auto_dialog)   # beside the scroll, not inside it
	_auto_dialog.ask(_state, questions)


func _fill_all(choices: Dictionary) -> void:
	var count := AutoAssign.apply(_state, AutoAssign.plan(_state, _system, choices))
	_fill_note = fill_text(count)
	refresh.call_deferred()


static func fill_text(count: int) -> String:
	if count == 0:
		return "Nobody to place: no empty place that a free settler can take."
	return "Placed %d %s." % [count, "settler" if count == 1 else "settlers"]


## Where the settler works, for the Swap button's tooltip.
static func job_tooltip(state: GameState, worker: Worker) -> String:
	var job := state.workplace_of(worker)
	return "No job" if job == null else "Works at %s" % job.display_name


## E.g. "Haul 2" or "Haul Off".
static func priority_text(worker: Worker, kind: WorkPriorities.Kind) -> String:
	return _priority_label(kind, worker.priorities.level_of(kind))


static func _priority_label(kind: WorkPriorities.Kind, level: int) -> String:
	return "%s %s" % [PRIORITY_NAMES[kind], "Off" if level == WorkPriorities.OFF else str(level)]


func _add_priority_cells(worker: Worker, row: HBoxContainer) -> void:
	var buttons: Array = []
	for kind: int in WorkPriorities.Kind.values():
		var button := _make_button(row, "")
		button.custom_minimum_size.x = LEVEL_WIDTH
		button.pressed.connect(_cycle_priority.bind(worker, kind))
		buttons.append(button)
	_priority_buttons[worker] = buttons
	var swap := _make_button(row, SWAP_TEXT)
	swap.custom_minimum_size.x = SWAP_WIDTH
	swap.pressed.connect(_on_swap_pressed.bind(worker))
	_swap_buttons[worker] = swap


func _add_hunger(worker: Worker, row: HBoxContainer) -> void:
	if worker.get("hunger_def") == null:
		_add_gap(row, HUNGER_WIDTH)
		return
	var bar := ProgressBar.new()
	bar.theme_type_variation = &"ParchmentHungerBar"
	bar.show_percentage = false
	bar.max_value = 100.0
	bar.custom_minimum_size = Vector2(HUNGER_WIDTH, 8.0)
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(bar)
	_hunger_bars[worker] = bar


## A flame for each job skill the settler has a passion for, then their traits as chips.
func _add_traits(worker: Worker, row: HBoxContainer) -> void:
	var box := HFlowContainer.new()
	box.custom_minimum_size.x = TRAITS_WIDTH
	box.alignment = FlowContainer.ALIGNMENT_CENTER
	box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(box)
	if worker.type != null and worker.type.skills != null:
		for skill in worker.type.skills.skills:
			if skill.category != SkillDef.Category.JOB:
				continue
			var passion := worker.skills.special_passion(skill)
			if passion != null and passion.icon != null:
				box.add_child(_passion_icon(skill, passion))
	if worker.days_until_known > 0:
		_add_chip(box, "?", "%s Traits show after %d more days here" % [WorkerText.TRAITS_UNKNOWN, worker.days_until_known])
		return
	for item in worker.traits:
		_add_chip(box, item.display_name, item.description)


func _add_chip(parent: Control, text: String, tooltip: String) -> void:
	var chip := Label.new()
	chip.theme_type_variation = &"ChipLabel"
	chip.text = text
	chip.tooltip_text = tooltip
	chip.mouse_filter = Control.MOUSE_FILTER_PASS
	parent.add_child(chip)


func _passion_icon(skill: SkillDef, passion: PassionDef) -> PassionIcon:
	var icon := PassionIcon.new(passion)
	icon.tooltip_text = "%s: %s" % [skill.display_name, PassionIcon.describe(passion)]
	return icon


## A table cell with text; width 0 takes the room that is left.
func _add_cell(row: HBoxContainer, text: String, width: float,
		alignment: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var label := Label.new()
	label.theme_type_variation = &"ParchmentLabel"
	label.text = text
	label.horizontal_alignment = alignment
	label.custom_minimum_size.x = width
	if width == 0.0:
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	return label


func _add_gap(row: HBoxContainer, width: float) -> void:
	var gap := Control.new()
	gap.custom_minimum_size.x = width
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(gap)


## The first press picks a settler, a press on a second one trades their jobs.
func _on_swap_pressed(worker: Worker) -> void:
	if _swap_first == null:
		_swap_first = worker
	elif _swap_first == worker:
		_swap_first = null
	else:
		var first := _swap_first
		_swap_first = null
		_state.execute(SwapJobsCommand.new(first, worker))
		_update_worker_label(first)
	_update_worker_label(worker)
	_update_swap_buttons()


func _cancel_swap() -> void:
	var picked := _swap_first
	_swap_first = null
	if picked != null:
		_update_worker_label(picked)
	_update_swap_buttons()


## Sets every swap button's text, and greys out who can't swap with the picked settler.
func _update_swap_buttons() -> void:
	for worker in _swap_buttons:
		var button := _swap_buttons[worker]
		if not is_instance_valid(button):
			continue
		var text := SWAP_TEXT
		var reason := ""
		var tooltip := job_tooltip(_state, worker)
		if _swap_first == worker:
			text = SWAP_CANCEL_TEXT
		elif _swap_first != null:
			text = SWAP_WITH_TEXT
			reason = SwapJobsCommand.problem(_state, _swap_first, worker)
		button.text = text
		button.disabled = reason != ""
		button.tooltip_text = reason if reason != "" else tooltip


func _cycle_priority(worker: Worker, kind: WorkPriorities.Kind) -> void:
	_state.execute(SetWorkPriorityCommand.new(worker, kind, worker.priorities.next_level(kind)))
	_update_worker_label(worker)


func _make_worker_hoverable(label: Label, worker: Worker) -> void:
	_make_hoverable(label, _hover_worker.bind(worker), worker_clicked.emit.bind(worker))


## Makes a label react to the mouse: `on_hover` is called with true when the mouse enters and
## false when it leaves, `on_click` when the left button (select_building) is pressed on it.
func _make_hoverable(label: Label, on_hover: Callable, on_click: Callable) -> void:
	label.mouse_filter = Control.MOUSE_FILTER_STOP
	label.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	label.mouse_entered.connect(func() -> void: _hovered_label = label)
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


## True if the settler name under the mouse is one of `box`'s rows.
func _is_hovered_in(box: Control) -> bool:
	return _hovered_worker != null and is_instance_valid(_hovered_label) and box.is_ancestor_of(_hovered_label)


## Tells listeners nothing is hovered any more (rows that are freed never send mouse_exited).
func _clear_hover() -> void:
	if _hovered_building != null:
		_hovered_building = null
		building_hovered.emit(null)
	if _hovered_worker != null:
		_hovered_worker = null
		worker_hovered.emit(null)


func _auto_assign(building: PlacedBuilding) -> void:
	var worker := _system.best_free_worker(building)
	if worker != null:
		_state.execute(AssignWorkerCommand.new(worker, building))
	else:
		_fill_note = "No free settler can take a place at %s" % building.display_name
		refresh.call_deferred()


func _unassign(worker: Worker) -> void:
	_state.execute(UnassignWorkerCommand.new(worker))


func _on_worker_spawned(worker: Worker) -> void:
	worker.state_changed.connect(_on_worker_changed.bind(worker))
	_on_change()


## Rebuilt at the end of the frame, so several changes at once cause one rebuild (and a button
## is never freed while its own `pressed` signal is still running).
## A rolled-up scroll is not rebuilt: opening it builds the rows anyway.
func _on_change() -> void:
	if visible:
		refresh.call_deferred()


## A settler's state changed: only an open scroll needs its line.
func _on_worker_changed(worker: Worker) -> void:
	if visible:
		_update_worker_label(worker)


func _update_worker_label(worker: Worker) -> void:
	var label: Label = _worker_labels.get(worker)
	if label != null and is_instance_valid(label):
		label.text = worker.display_name + (PICKED_TEXT if worker == _swap_first else "")
		_detail_labels[worker].text = detail_line(worker)
	var bar: ProgressBar = _hunger_bars.get(worker)
	if bar != null and is_instance_valid(bar):
		bar.value = worker.hunger
		bar.tooltip_text = "Hunger %d%s" % [int(round(worker.hunger)), " (hungry)" if _is_hungry(worker) else ""]
	var buttons: Array = _priority_buttons.get(worker, [])
	for kind in buttons.size():
		if is_instance_valid(buttons[kind]):
			var button := buttons[kind] as Button
			button.text = _level_text(worker.priorities.level_of(kind))
			button.tooltip_text = priority_text(worker, kind)


static func _level_text(level: int) -> String:
	return "Off" if level == WorkPriorities.OFF else str(level)


func _add_heading(text: String) -> void:
	_add_label(text, &"ParchmentHeadingLabel")


func _add_label(text: String, variation: StringName = &"ParchmentLabel", parent: Control = null) -> Label:
	var label := Label.new()
	label.theme_type_variation = variation
	label.text = text
	# Without wrapping, a long line stretches the whole sheet past the scroll's edges.
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	(parent if parent != null else content()).add_child(label)
	return label


func _add_row(parent: Control = null) -> HBoxContainer:
	var row := HBoxContainer.new()
	(parent if parent != null else content()).add_child(row)
	return row


func _make_button(parent: Control, text: String) -> Button:
	var button := Button.new()
	button.theme_type_variation = &"ParchmentButton"
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	# A settler's row grows when their traits wrap; the buttons keep their own height.
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	parent.add_child(button)
	return button

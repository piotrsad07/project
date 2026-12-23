class_name AutoAssignDialog
extends ConfirmationDialog
## Asks the player which job a settler gets who is the best for two or more (see
## AutoAssign.questions): one row per settler with a drop-down. The game stands still while
## it is open. Assign sends `chosen`; Cancel changes nothing.

## Worker -> ProfessionDef.
signal chosen(choices: Dictionary)

const WIDTH := 460
const LIST_HEIGHT := 260

var _state: GameState
var _hold := ClockHold.new()
var _rows: VBoxContainer
var _pickers: Dictionary[Worker, OptionButton] = {}
var _jobs: Dictionary[Worker, Array] = {}


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	title = "Who does what?"
	ok_button_text = "Assign"
	min_size = Vector2i(WIDTH, 0)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(WIDTH - 20, LIST_HEIGHT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	_rows = VBoxContainer.new()
	_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_rows)
	confirmed.connect(_on_confirmed)
	visibility_changed.connect(_on_visibility_changed)


func ask(state: GameState, questions: Dictionary[Worker, Array]) -> void:
	_state = state
	_jobs = questions
	_pickers.clear()
	for child in _rows.get_children():
		_rows.remove_child(child)
		child.queue_free()
	var intro := Label.new()
	intro.text = "These settlers are the best for more than one job. Pick one for each."
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_rows.add_child(intro)
	for worker in questions:
		_add_row(worker, questions[worker])
	_hold.hold(state)
	reset_size()
	popup_centered()


## The job picked in each row.
func choices() -> Dictionary:
	var result := {}
	for worker in _pickers:
		result[worker] = _jobs[worker][_pickers[worker].selected]
	return result


func picker_of(worker: Worker) -> OptionButton:
	return _pickers.get(worker)


func _add_row(worker: Worker, professions: Array) -> void:
	var row := HBoxContainer.new()
	_rows.add_child(row)
	var label := Label.new()
	label.text = worker.display_name
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.clip_text = true
	row.add_child(label)
	var picker := OptionButton.new()
	picker.focus_mode = Control.FOCUS_NONE
	for profession: ProfessionDef in professions:
		picker.add_item(job_text(worker, profession))
	picker.select(0)
	row.add_child(picker)
	_pickers[worker] = picker


## E.g. "Farmer (Farming 3, Burning)".
static func job_text(worker: Worker, profession: ProfessionDef) -> String:
	var skill := worker.type.skills.for_profession(profession)
	var text := "%s (%s %d" % [profession.display_name, skill.display_name, worker.skills.level(skill)]
	var passion := worker.skills.special_passion(skill)
	if passion != null:
		text += ", " + passion.display_name
	return text + ")"


func _on_confirmed() -> void:
	var picked := choices()
	_release()
	chosen.emit(picked)


func _on_visibility_changed() -> void:
	if not visible:
		_release()


func _release() -> void:
	if _state != null:
		_hold.release(_state)

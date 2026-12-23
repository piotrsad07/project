class_name SettlerListPanel
extends ParchmentScroll
## The settler list scroll: pin, name, age, job, home, best skill, happiness and hunger. Click a
## column title to sort (again to turn it round), click a name to go to that settler. Above the
## list are a search box and two filters. Opened by the settlers tag.
## Rows are built once per settler and reused, so opening the list again is quick.

## A settler's name was clicked.
signal settler_clicked(worker: Worker)

const UP_ICON := preload("res://ui/icons/arrow_up.svg")
const DOWN_ICON := preload("res://ui/icons/arrow_down.svg")
const PIN_ICON := preload("res://ui/icons/pin.svg")
const PIN_BUTTON_SIZE := 26.0
const PIN_TOOLTIP := "Keep at the top of the list"
const UNPIN_TOOLTIP := "Unpin"
const SEARCH_PROMPT := "Search name or job..."
const SEARCH_WIDTH := 220.0
const NO_HOME_TEXT := "No home"
const ANY_PASSION_TEXT := "Any passion"
const PASSION_TEXT := "Passion: %s"
const NOBODY_TEXT := "Nobody matches."

var _system: WorkerSystem
var _state: GameState
var _column: SettlerList.Column = SettlerList.Column.NAME
var _reversed := false
var _headers: Array[Button] = []
var _rows: Dictionary[Worker, Row] = {}
var _order: Array[Worker] = []
var _search: LineEdit
var _no_home: Button
var _passion: OptionButton
var _grid: GridContainer
var _nobody: Label


## One settler's cells in the grid.
class Row:
	extends RefCounted
	var pin: Button
	var name: Button
	var labels: Dictionary[SettlerList.Column, Label] = {}
	var skill_box: HBoxContainer
	var flame: PassionIcon
	var passion: PassionDef
	var cells: Array[Control] = []


func _ready() -> void:
	super()
	opened.connect(refresh)
	closed.connect(_reset_filters)


func setup(system: WorkerSystem, state: GameState) -> void:
	_system = system
	_state = state


## Sorts by this column; the same column again turns the order round.
func sort_by(column: SettlerList.Column) -> void:
	_reversed = column == _column and not _reversed
	_column = column
	_search.release_focus()
	refresh()


## Brings the rows up to date with the village: who is there, what they do and in which order.
func refresh() -> void:
	if _system == null:
		return
	if _grid == null:
		_build()
	_drop_gone_rows()
	for column in _headers.size():
		_headers[column].icon = null
	_headers[_column].icon = UP_ICON if _reversed else DOWN_ICON
	_order = SettlerList.sorted(_system.workers, _column, _reversed)
	var index := _headers.size() + 1   # after the header row and its empty pin cell
	for worker in _order:
		if not _rows.has(worker):
			_add_row(worker)
		var row := _rows[worker]
		_update_row(row, worker)
		for cell in row.cells:
			if cell.get_index() != index:
				_grid.move_child(cell, index)
			index += 1
	_fill_passions()
	_apply_filter()


func header(column: SettlerList.Column) -> Button:
	return _headers[column]


## The name buttons of the rows on show, top to bottom. Used by tests.
func name_buttons() -> Array[Button]:
	var result: Array[Button] = []
	for worker in _order:
		if _rows[worker].name.visible:
			result.append(_rows[worker].name)
	return result


## Used by tests.
func pin_button(worker: Worker) -> Button:
	return _rows[worker].pin


func search_box() -> LineEdit:
	return _search


func no_home_button() -> Button:
	return _no_home


func passion_filter() -> OptionButton:
	return _passion


func _build() -> void:
	content().add_child(_filter_bar())
	_grid = GridContainer.new()
	_grid.columns = SettlerList.TITLES.size() + 1
	_grid.add_theme_constant_override("h_separation", 14)
	_grid.add_child(Control.new())   # above the pins
	for column in SettlerList.TITLES.size():
		_add_header(column as SettlerList.Column)
	content().add_child(_grid)
	_nobody = _label(NOBODY_TEXT)
	content().add_child(_nobody)


func _filter_bar() -> HBoxContainer:
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 10)
	_search = LineEdit.new()
	_search.placeholder_text = SEARCH_PROMPT
	_search.custom_minimum_size.x = SEARCH_WIDTH
	_search.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_search.text_changed.connect(func(_text: String) -> void: _apply_filter())
	_search.text_submitted.connect(func(_text: String) -> void: _search.release_focus())
	_search.gui_input.connect(_on_search_input)
	bar.add_child(_search)
	_no_home = _button(NO_HOME_TEXT, _on_filter_picked)
	_no_home.toggle_mode = true
	bar.add_child(_no_home)
	_passion = OptionButton.new()
	_passion.theme_type_variation = &"ParchmentOptionButton"
	_passion.focus_mode = Control.FOCUS_NONE
	_passion.item_selected.connect(func(_index: int) -> void: _on_filter_picked())
	bar.add_child(_passion)
	return bar


## Esc empties the search box first; on an empty box it closes the list.
func _on_search_input(event: InputEvent) -> void:
	if not event.is_action_pressed(&"scroll_close"):
		return
	_search.accept_event()
	if _search.text == "":
		close()
		return
	_search.clear()
	_apply_filter()


func _on_filter_picked() -> void:
	_search.release_focus()
	_apply_filter()


func _reset_filters() -> void:
	if _grid == null:
		return
	_search.clear()
	_no_home.set_pressed_no_signal(false)
	if _passion.item_count > 0:
		_passion.select(0)
	_grid.custom_minimum_size = Vector2.ZERO


func _fill_passions() -> void:
	var chosen := _chosen_skill()
	_passion.clear()
	_passion.add_item(ANY_PASSION_TEXT)
	for skill in SettlerList.skills_of(_system.workers):
		_passion.add_item(PASSION_TEXT % skill.display_name)
		_passion.set_item_metadata(_passion.item_count - 1, skill)
		if skill == chosen:
			_passion.select(_passion.item_count - 1)


func _chosen_skill() -> SkillDef:
	return _passion.get_selected_metadata() as SkillDef if _passion.selected > 0 else null


## Shows the rows that pass the search and the filters. The list keeps its full size while some
## rows are hidden, so the search box doesn't jump about while the player types.
func _apply_filter() -> void:
	var skill := _chosen_skill()
	var filtering := _search.text.strip_edges() != "" or _no_home.button_pressed or skill != null
	if not filtering:
		_grid.custom_minimum_size = Vector2.ZERO
	elif _grid.custom_minimum_size == Vector2.ZERO:
		_grid.custom_minimum_size = _grid.size
	var shown := 0
	for worker in _order:
		var pass_filter := SettlerList.matches(worker, _search.text, _no_home.button_pressed, skill)
		shown += int(pass_filter)
		for cell in _rows[worker].cells:
			cell.visible = pass_filter
	_nobody.visible = shown == 0


func _drop_gone_rows() -> void:
	var here: Dictionary[Worker, bool] = {}
	for worker in _system.workers:
		here[worker] = true
	for worker: Worker in _rows.keys():
		if here.has(worker):
			continue
		for cell in _rows[worker].cells:
			_grid.remove_child(cell)
			cell.queue_free()
		_rows.erase(worker)


func _add_header(column: SettlerList.Column) -> void:
	var item := _button(SettlerList.TITLES[column], sort_by.bind(column))
	if column in [SettlerList.Column.NAME, SettlerList.Column.HOME, SettlerList.Column.SKILL]:
		item.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_headers.append(item)
	_grid.add_child(item)


func _add_row(worker: Worker) -> void:
	var row := Row.new()
	row.pin = _pin_button(worker)
	row.cells.append(row.pin)
	row.name = _button("", settler_clicked.emit.bind(worker))
	row.cells.append(row.name)
	for column in range(SettlerList.Column.AGE, SettlerList.TITLES.size()):
		var label := _label("")
		row.labels[column as SettlerList.Column] = label
		if column == SettlerList.Column.SKILL:
			row.skill_box = HBoxContainer.new()
			row.skill_box.add_child(label)
			row.cells.append(row.skill_box)
		else:
			row.cells.append(label)
	for cell in row.cells:
		_grid.add_child(cell)
	_rows[worker] = row


func _update_row(row: Row, worker: Worker) -> void:
	row.pin.set_pressed_no_signal(worker.pinned)
	row.pin.tooltip_text = UNPIN_TOOLTIP if worker.pinned else PIN_TOOLTIP
	row.name.text = worker.display_name
	for column: SettlerList.Column in row.labels:
		row.labels[column].text = SettlerList.cell(worker, column)
	_update_flame(row, worker)


## The flame of the best skill's passion, after the skill.
func _update_flame(row: Row, worker: Worker) -> void:
	var skill := SettlerList.best_skill(worker)
	var passion := worker.skills.special_passion(skill) if skill != null else null
	if passion == row.passion:
		return
	row.passion = passion
	if row.flame != null:
		row.skill_box.remove_child(row.flame)
		row.flame.queue_free()
		row.flame = null
	if passion != null and passion.icon != null:
		row.flame = PassionIcon.new(passion)
		row.skill_box.add_child(row.flame)


func _pin_button(worker: Worker) -> Button:
	var item := Button.new()
	item.theme_type_variation = &"PinButton"
	item.focus_mode = Control.FOCUS_NONE
	item.icon = PIN_ICON
	item.expand_icon = true
	item.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	item.custom_minimum_size = Vector2(PIN_BUTTON_SIZE, PIN_BUTTON_SIZE)
	item.toggle_mode = true
	item.pressed.connect(_toggle_pin.bind(worker))
	return item


func _toggle_pin(worker: Worker) -> void:
	_search.release_focus()
	_state.execute(SetPinnedCommand.new(_system, worker, not worker.pinned))
	refresh()


func _label(text: String) -> Label:
	var label := Label.new()
	label.theme_type_variation = &"ParchmentLabel"
	label.text = text
	return label


func _button(text: String, on_pressed: Callable) -> Button:
	var item := Button.new()
	item.theme_type_variation = &"ParchmentButton"
	item.focus_mode = Control.FOCUS_NONE
	item.text = text
	item.alignment = HORIZONTAL_ALIGNMENT_LEFT
	item.pressed.connect(on_pressed)
	return item

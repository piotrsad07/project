class_name BuildingListPanel
extends ParchmentScroll
## The building list scroll: name, type, workers, status and what was made this season. Click a
## column title to sort (again to turn it round), click a name to go to that building. Opened by
## the buildings tag or its key.

## A building's name was clicked.
signal building_clicked(building: PlacedBuilding)

const UP_ICON := preload("res://ui/icons/arrow_up.svg")
const DOWN_ICON := preload("res://ui/icons/arrow_down.svg")
const SEARCH_PROMPT := "Search name or type..."
const SEARCH_WIDTH := 220.0
const PROBLEMS_TEXT := "Problems only"
const NOBODY_TEXT := "No building matches."
const MADE_WIDTH := 220.0

var _state: GameState
var _column: BuildingList.Column = BuildingList.Column.NAME
var _reversed := false
var _headers: Array[Button] = []
var _rows: Dictionary[PlacedBuilding, Array] = {}
var _search: LineEdit
var _problems: Button
var _grid: GridContainer
var _nobody: Label


func _ready() -> void:
	super()
	opened.connect(refresh)
	closed.connect(_reset_filters)


func setup(state: GameState) -> void:
	_state = state


## Sorts by this column; the same column again turns the order round.
func sort_by(column: BuildingList.Column) -> void:
	_reversed = column == _column and not _reversed
	_column = column
	_search.release_focus()
	refresh()


## Rebuilds the rows from the village. Only run on opening and sorting.
func refresh() -> void:
	if _state == null:
		return
	if _grid == null:
		_build()
	for cells: Array in _rows.values():
		for cell: Control in cells:
			_grid.remove_child(cell)
			cell.queue_free()
	_rows.clear()
	for column in _headers.size():
		_headers[column].icon = null
	_headers[_column].icon = UP_ICON if _reversed else DOWN_ICON
	for building in BuildingList.sorted(_state, _column, _reversed):
		_add_row(building)
	_apply_filter()


## The name buttons of the rows on show, top to bottom. Used by tests.
func name_buttons() -> Array[Button]:
	var result: Array[Button] = []
	for cells: Array in _rows.values():
		if cells[0].visible:
			result.append(cells[0])
	return result


func search_box() -> LineEdit:
	return _search


func _build() -> void:
	content().add_child(_filter_bar())
	_grid = GridContainer.new()
	_grid.columns = BuildingList.TITLES.size()
	_grid.add_theme_constant_override("h_separation", 14)
	for column in BuildingList.TITLES.size():
		var item := _button(BuildingList.TITLES[column], sort_by.bind(column))
		item.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_headers.append(item)
		_grid.add_child(item)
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
	_problems = _button(PROBLEMS_TEXT, _on_filter_picked)
	_problems.toggle_mode = true
	bar.add_child(_problems)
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
	_problems.set_pressed_no_signal(false)


func _apply_filter() -> void:
	var shown := 0
	for building in _rows:
		var passes := BuildingList.matches(building, _search.text, _problems.button_pressed)
		shown += int(passes)
		for cell: Control in _rows[building]:
			cell.visible = passes
	_nobody.visible = shown == 0


func _add_row(building: PlacedBuilding) -> void:
	var cells: Array[Control] = [_button(building.display_name, building_clicked.emit.bind(building))]
	for column in range(BuildingList.Column.TYPE, BuildingList.TITLES.size()):
		var label := _label(BuildingList.cell(_state, building, column as BuildingList.Column))
		if column == BuildingList.Column.MADE:
			label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			label.custom_minimum_size.x = MADE_WIDTH
		cells.append(label)
	for cell in cells:
		_grid.add_child(cell)
	_rows[building] = cells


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

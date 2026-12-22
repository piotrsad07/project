class_name SettlerListPanel
extends ParchmentScroll
## The settler list scroll: name, age, job, home and best skill. Click a column title to sort
## (again to turn it round), click a name to go to that settler. Opened by the settlers tag.

## A settler's name was clicked.
signal settler_clicked(worker: Worker)

const UP_ICON := preload("res://ui/icons/arrow_up.svg")
const DOWN_ICON := preload("res://ui/icons/arrow_down.svg")

var _system: WorkerSystem
var _column: SettlerList.Column = SettlerList.Column.NAME
var _reversed := false
var _headers: Array[Button] = []
var _names: Array[Button] = []


func _ready() -> void:
	super()
	opened.connect(refresh)


func setup(system: WorkerSystem) -> void:
	_system = system


## Sorts by this column; the same column again turns the order round.
func sort_by(column: SettlerList.Column) -> void:
	_reversed = column == _column and not _reversed
	_column = column
	refresh()


func refresh() -> void:
	if _system == null:
		return
	for child in content().get_children():
		content().remove_child(child)
		child.queue_free()
	_headers.clear()
	_names.clear()
	var grid := GridContainer.new()
	grid.columns = SettlerList.TITLES.size()
	grid.add_theme_constant_override("h_separation", 14)
	for column in SettlerList.TITLES.size():
		_add_header(grid, column as SettlerList.Column)
	for worker in SettlerList.sorted(_system.workers, _column, _reversed):
		_add_row(grid, worker)
	content().add_child(grid)


func header(column: SettlerList.Column) -> Button:
	return _headers[column]


## The name buttons, top to bottom. Used by tests.
func name_buttons() -> Array[Button]:
	return _names


func _add_header(grid: GridContainer, column: SettlerList.Column) -> void:
	var item := _button(SettlerList.TITLES[column], sort_by.bind(column))
	if column == _column:
		item.icon = UP_ICON if _reversed else DOWN_ICON
	if column in [SettlerList.Column.NAME, SettlerList.Column.HOME, SettlerList.Column.SKILL]:
		item.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_headers.append(item)
	grid.add_child(item)


func _add_row(grid: GridContainer, worker: Worker) -> void:
	var item := _button(worker.display_name, settler_clicked.emit.bind(worker))
	_names.append(item)
	grid.add_child(item)
	for column in range(SettlerList.Column.AGE, SettlerList.TITLES.size()):
		var label := Label.new()
		label.theme_type_variation = &"ParchmentLabel"
		label.text = SettlerList.cell(worker, column as SettlerList.Column)
		if column == SettlerList.Column.SKILL:
			grid.add_child(_with_flame(label, worker))
		else:
			grid.add_child(label)


## The best skill's cell with the flame of its passion after it.
func _with_flame(label: Label, worker: Worker) -> Control:
	var box := HBoxContainer.new()
	box.add_child(label)
	var skill := SettlerList.best_skill(worker)
	var passion := worker.skills.special_passion(skill) if skill != null else null
	if passion != null and passion.icon != null:
		box.add_child(PassionIcon.new(passion))
	return box


func _button(text: String, on_pressed: Callable) -> Button:
	var item := Button.new()
	item.theme_type_variation = &"ParchmentButton"
	item.focus_mode = Control.FOCUS_NONE
	item.text = text
	item.alignment = HORIZONTAL_ALIGNMENT_LEFT
	item.pressed.connect(on_pressed)
	return item

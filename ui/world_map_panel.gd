class_name WorldMapPanel
extends ParchmentScroll
## The world map scroll: the world as a grid of cells, like RimWorld's world map. The cells the
## settlement owns are marked, and every cell next to them has a Merge button that shows what the
## merge needs (settlers and food). Merging goes through MergeCellCommand; the map grows at once.
## Open and close it with the world map key (M).

## A cell was merged (the message to show the player).
signal merged(message: String)

const CELL_SIZE := Vector2(150.0, 96.0)
const GRID_GAP := 6

var _state: GameState
## Callable returning how many settlers the settlement has.
var _population: Callable
var _merge_buttons: Dictionary[Vector2i, Button] = {}
var _owned_cells: Dictionary[Vector2i, Control] = {}


func _ready() -> void:
	super()
	opened.connect(refresh)


## Connects the panel to the game. `population` is a Callable that returns the settler count.
func setup(state: GameState, population: Callable) -> void:
	_state = state
	_population = population
	state.world_cell_merged.connect(_on_world_changed.unbind(1))
	state.stockpile.changed.connect(_on_world_changed)
	refresh()


## Builds the grid again from the game state.
func refresh() -> void:
	if _state == null:
		return
	for child in content().get_children():
		content().remove_child(child)
		child.queue_free()
	_merge_buttons.clear()
	_owned_cells.clear()
	content().add_child(_make_summary())
	content().add_child(_make_grid())


## The Merge button of a cell that can be merged (null for any other cell).
func merge_button(cell: Vector2i) -> Button:
	return _merge_buttons.get(cell)


## True if the cell is drawn as part of the settlement.
func shows_owned(cell: Vector2i) -> bool:
	return _owned_cells.has(cell)


## Why this cell can't be merged now ("" if it can): not enough settlers or not enough food.
func blocked_reason(_cell: Vector2i) -> String:
	var rules := _state.rules
	var needed := rules.merge_population_needed(_state.world.merges_done())
	if _settlers() < needed:
		return "Needs %d settlers (you have %d)" % [needed, _settlers()]
	if not _state.stockpile.can_afford(rules.merge_cost()):
		return "Needs %s" % StockpileService.describe(rules.merge_cost())
	return ""


func _settlers() -> int:
	return int(_population.call()) if _population.is_valid() else 0


func _on_world_changed() -> void:
	if is_open():
		refresh()


func _make_summary() -> Label:
	var rules := _state.rules
	var label := Label.new()
	label.theme_type_variation = &"ParchmentMutedLabel"
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.text = "Cells owned: %d. The next merge needs %d settlers and %s. You have %d settlers." % [
		_state.world.count(), rules.merge_population_needed(_state.world.merges_done()),
		StockpileService.describe(rules.merge_cost()), _settlers()]
	return label


## The cells around the settlement: the owned bounds plus one ring, so every merge candidate shows.
func _make_grid() -> Control:
	var area := _state.world.cell_bounds().grow(1)
	var grid := GridContainer.new()
	grid.columns = area.size.x
	grid.add_theme_constant_override("h_separation", GRID_GAP)
	grid.add_theme_constant_override("v_separation", GRID_GAP)
	for y in range(area.position.y, area.end.y):
		for x in range(area.position.x, area.end.x):
			grid.add_child(_make_cell(Vector2i(x, y)))
	var centred := CenterContainer.new()
	centred.add_child(grid)
	return centred


func _make_cell(cell: Vector2i) -> Control:
	if _state.world.owns(cell):
		return _make_owned_cell(cell)
	if _state.world.can_merge(cell):
		return _make_merge_cell(cell)
	var empty := Control.new()
	empty.custom_minimum_size = CELL_SIZE
	return empty


func _make_owned_cell(cell: Vector2i) -> Control:
	var panel := PanelContainer.new()
	panel.theme_type_variation = &"ParchmentPanel"
	panel.custom_minimum_size = CELL_SIZE
	var label := Label.new()
	label.theme_type_variation = &"ParchmentHeadingLabel"
	label.text = "Home" if cell == WorldMap.START_CELL else "Settled"
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	panel.add_child(label)
	_owned_cells[cell] = panel
	return panel


func _make_merge_cell(cell: Vector2i) -> Control:
	var box := VBoxContainer.new()
	box.custom_minimum_size = CELL_SIZE
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	var reason := blocked_reason(cell)
	var button := Button.new()
	button.theme_type_variation = &"ParchmentButton"
	button.text = "Merge"
	button.disabled = not reason.is_empty()
	button.tooltip_text = reason
	button.pressed.connect(_on_merge_pressed.bind(cell))
	box.add_child(button)
	var note := Label.new()
	note.theme_type_variation = &"ParchmentMutedLabel"
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.text = reason if not reason.is_empty() else "Costs %s" % StockpileService.describe(_state.rules.merge_cost())
	box.add_child(note)
	_merge_buttons[cell] = button
	return box


func _on_merge_pressed(cell: Vector2i) -> void:
	if _state.execute(MergeCellCommand.new(cell, _settlers())):
		merged.emit("The land grows: a new cell was merged")

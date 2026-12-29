class_name VillageNeedsNote
extends PanelContainer
## The "Village needs" parchment note at the bottom left: up to three lines, each with a
## coloured diamond (red, amber or green). A line that points at something (a building or a
## cell) shows a hand cursor and sends line_clicked when it is clicked with select_building.
## The note hides itself when VillageNeeds has no lines. Only the note itself takes mouse
## clicks, so the world around it stays clickable.

## A line with a target was clicked.
signal line_clicked(line: VillageNeeds.Line)
## A line was right-clicked away.
signal dismiss_requested(line: VillageNeeds.Line)
## The "N more needs" line was clicked.
signal more_requested

const DIAMOND_SIZE := 12.0
const NAIL_RADIUS := 4.5
## Where the nail centres sit, measured from the note's top corners.
const NAIL_CENTER := Vector2(14.5, 12.5)

var _needs: VillageNeeds
var _lines: Array[VillageNeeds.Line] = []
var _rows: Array[Control] = []
## The "N more needs" line, or null while everything fits.
var _more: Label
var _box: VBoxContainer
## Controls kept below the lines (see add_footer).
var _footers: Array[Control] = []


func _init() -> void:
	visible = false
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", 4)
	add_child(_box)
	var heading := Label.new()
	heading.theme_type_variation = &"ParchmentHeadingLabel"
	heading.text = "Village needs"
	_box.add_child(heading)
	# A child is drawn after the panel's own background, so the nails end up on top of it.
	var nails := Control.new()
	nails.mouse_filter = Control.MOUSE_FILTER_IGNORE
	nails.draw.connect(_draw_nails.bind(nails))
	add_child(nails)
	resized.connect(_center_pivot)


## Connects the note to the needs logic. Safe to call again with another VillageNeeds.
func setup(needs: VillageNeeds) -> void:
	if _needs != null and _needs.changed.is_connected(refresh):
		_needs.changed.disconnect(refresh)
	_needs = needs
	_needs.changed.connect(refresh)
	refresh()


## Puts a control (e.g. the feast button) below the lines. The note also shows while it does.
func add_footer(footer: Control) -> void:
	_footers.append(footer)
	_box.add_child(footer)
	footer.visibility_changed.connect(_update_visible)
	_update_visible()


## Rebuilds the lines from the needs logic.
func refresh() -> void:
	for row in _rows:
		_box.remove_child(row)
		row.queue_free()
	_rows.clear()
	if _more != null:
		_box.remove_child(_more)
		_more.queue_free()
		_more = null
	_lines = _needs.lines() if _needs != null else []
	for line in _lines:
		var row := _make_row(line)
		_box.add_child(row)
		_rows.append(row)
	var more := _needs.more_count() if _needs != null else 0
	if more > 0:
		_more = _make_more(more)
		_box.add_child(_more)
	for footer in _footers:
		_box.move_child(footer, -1)
	_update_visible()


func _update_visible() -> void:
	visible = not _lines.is_empty() or _footers.any(func(footer: Control) -> bool: return footer.visible)


func line_count() -> int:
	return _lines.size()


func line_texts() -> Array[String]:
	var texts: Array[String] = []
	for line in _lines:
		texts.append(line.text)
	return texts


## The "N more needs" text ("" while everything fits). Used by tests.
func more_text() -> String:
	return _more.text if _more != null else ""


## Sends a left click to the "N more needs" line (for tests).
func click_more() -> void:
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	_more.gui_input.emit(click)


func _make_more(count: int) -> Label:
	var label := Label.new()
	label.theme_type_variation = &"ParchmentLinkLabel"
	label.text = "%d more %s" % [count, "need" if count == 1 else "needs"]
	label.tooltip_text = "Show every need"
	label.mouse_filter = Control.MOUSE_FILTER_STOP
	label.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	label.gui_input.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed("select_building"):
			label.accept_event()
			more_requested.emit())
	return label


## The colour of a severity's diamond.
static func severity_color(severity: VillageNeeds.Severity) -> Color:
	match severity:
		VillageNeeds.Severity.RED:
			return UiPalette.NEED_RED
		VillageNeeds.Severity.AMBER:
			return UiPalette.NEED_AMBER
	return UiPalette.NEED_GREEN


## Sends a left click to a line, like the mouse would (for tests).
func click_line(index: int) -> void:
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	_rows[index].gui_input.emit(click)


## Right-clicks a line (for tests).
func dismiss_line(index: int) -> void:
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_RIGHT
	click.pressed = true
	_rows[index].gui_input.emit(click)


## The row's mouse filter and cursor, for tests.
func row_is_clickable(index: int) -> bool:
	return _rows[index].mouse_filter == Control.MOUSE_FILTER_STOP and _rows[index].mouse_default_cursor_shape == Control.CURSOR_POINTING_HAND


func _make_row(line: VillageNeeds.Line) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var diamond := Control.new()
	diamond.custom_minimum_size = Vector2(DIAMOND_SIZE, DIAMOND_SIZE)
	diamond.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	diamond.mouse_filter = Control.MOUSE_FILTER_IGNORE
	diamond.draw.connect(_draw_diamond.bind(diamond, severity_color(line.severity)))
	row.add_child(diamond)
	var label := Label.new()
	label.theme_type_variation = &"ParchmentLabel"
	label.text = line.text
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(label)
	# Rows without a target let the click fall through to the note, which just absorbs it.
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	row.tooltip_text = line.text   # a long line is trimmed by its label
	if not line.key.begins_with(VillageNeeds.FIRE_KEY):
		row.tooltip_text += "\nRight-click to hide for a day"
	row.gui_input.connect(_on_row_input.bind(row, line))
	if line.is_clickable():
		row.mouse_filter = Control.MOUSE_FILTER_STOP
		row.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	return row


func _on_row_input(event: InputEvent, row: Control, line: VillageNeeds.Line) -> void:
	if event.is_action_pressed("select_building") and line.is_clickable():
		line_clicked.emit(line)
		row.accept_event()
	elif event.is_action_pressed("dismiss_need") and not line.key.begins_with(VillageNeeds.FIRE_KEY):
		dismiss_requested.emit(line)
		row.accept_event()


func _draw_diamond(diamond: Control, color: Color) -> void:
	var middle := diamond.size / 2.0
	var half := 4.0 * sqrt(2.0)
	diamond.draw_colored_polygon(PackedVector2Array([
		middle + Vector2(0.0, -half), middle + Vector2(half, 0.0),
		middle + Vector2(0.0, half), middle + Vector2(-half, 0.0)]), color)


## Draws two nails; the overlay sits inside the panel's margins, so shift by its position.
func _draw_nails(overlay: Control) -> void:
	var offset := -overlay.position
	for x in [NAIL_CENTER.x, size.x - NAIL_CENTER.x]:
		var center := Vector2(x, NAIL_CENTER.y) + offset
		overlay.draw_circle(center, NAIL_RADIUS, UiPalette.NAIL_SHADE)
		overlay.draw_circle(center + Vector2(-1.0, -1.0), NAIL_RADIUS - 1.0, UiPalette.NAIL)


func _center_pivot() -> void:
	pivot_offset = size / 2.0

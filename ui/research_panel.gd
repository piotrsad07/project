class_name ResearchPanel
extends ParchmentScroll
## The Research scroll: one entry per research of the catalog, indented by how deep it sits in
## the tree, with what it needs and opens, its progress and buttons to study or queue it.

## Pixels of indent for each step down the tree.
const INDENT := 18

var _state: GameState
## Research id -> {"info": Label, "button": Button, "queue": Button}
var _rows: Dictionary[StringName, Dictionary] = {}


func setup(state: GameState) -> void:
	_state = state
	state.research.changed.connect(refresh)
	state.stockpile.changed.connect(refresh)
	opened.connect(refresh)
	_build()


## Only does work while the scroll is open (the points change every step).
func refresh() -> void:
	if not is_open() or _state == null or _state.research.catalog == null:
		return
	for research in _state.research.catalog.researches:
		_refresh_row(research)


func row_text(id: StringName) -> String:
	return (_rows[id]["info"] as Label).text


func study_button(id: StringName) -> Button:
	return _rows[id]["button"]


func queue_button(id: StringName) -> Button:
	return _rows[id]["queue"]


func _build() -> void:
	if _state.research.catalog == null:
		return
	for research in _state.research.catalog.researches:
		content().add_child(_make_row(research))


func _make_row(research: ResearchDef) -> MarginContainer:
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", UnlockTree.depth(research) * INDENT)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	margin.add_child(row)
	var texts := VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(texts)
	var title_label := Label.new()
	title_label.theme_type_variation = &"ParchmentHeadingLabel"
	title_label.text = research.display_name
	texts.add_child(title_label)
	var info := Label.new()
	info.theme_type_variation = &"ParchmentMutedLabel"
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	texts.add_child(info)
	var button := Button.new()
	button.theme_type_variation = &"ParchmentButton"
	button.focus_mode = Control.FOCUS_NONE
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	button.pressed.connect(func() -> void: _state.execute(StartResearchCommand.new(research)))
	row.add_child(button)
	var queue := Button.new()
	queue.theme_type_variation = &"ParchmentButton"
	queue.focus_mode = Control.FOCUS_NONE
	queue.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	queue.pressed.connect(func() -> void:
		var queued := not research.id in _state.research.queue
		_state.execute(QueueResearchCommand.new(research, queued)))
	row.add_child(queue)
	_rows[research.id] = {"info": info, "button": button, "queue": queue}
	return margin


func _refresh_row(research: ResearchDef) -> void:
	var service := _state.research
	var button := study_button(research.id)
	var lines: PackedStringArray = [research.description]
	if not research.prerequisites.is_empty():
		var names := research.prerequisites.map(func(before: UnlockNodeDef) -> String: return before.display_name)
		lines.append("Needs: %s" % ", ".join(PackedStringArray(names)))
	var finished := research.id in service.done
	if not finished:
		lines.append("%d / %d points" % [int(service.points_of(research)), int(research.points)])
		if not research.cost.is_empty() and not service.progress.has(research.id):
			lines.append("Costs %s" % StockpileService.describe(research.cost))
	var place := service.queue.find(research.id) + 1
	if place > 0:
		lines.append("Queued: number %d" % place)
		var missing := _state.stockpile.missing(research.cost)
		if service.active == null and research == service.next_in_line() and not missing.is_empty() \
				and not service.progress.has(research.id):
			lines.append("Waiting for %s more" % StockpileService.describe(missing))
	var queue := queue_button(research.id)
	queue.text = "Unqueue" if place > 0 else "Queue"
	queue.visible = place > 0 or (not finished and service.active != research)
	queue.disabled = place == 0 and not service.can_queue(research)
	(_rows[research.id]["info"] as Label).text = "\n".join(lines)
	button.disabled = not service.can_start(research)
	if finished:
		button.text = "Done"
	elif service.active == research:
		button.text = "Studying"
	elif not UnlockTree.is_available(research, service.done):
		button.text = "Locked"
	else:
		button.text = "Study"

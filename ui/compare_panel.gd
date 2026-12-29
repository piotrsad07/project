class_name ComparePanel
extends ParchmentScroll
## Two settlers side by side. Opened by "Compare with..." on the settler panel. View only.

const COLUMNS: Array[SettlerList.Column] = [SettlerList.Column.AGE, SettlerList.Column.JOB,
		SettlerList.Column.HAPPINESS, SettlerList.Column.HUNGER, SettlerList.Column.HOME]
const COLUMN_WIDTH := 220.0

var _grid: GridContainer


func show_pair(first: Worker, second: Worker) -> void:
	for child in content().get_children():
		content().remove_child(child)
		child.queue_free()
	_grid = GridContainer.new()
	_grid.columns = 3
	_grid.add_theme_constant_override("h_separation", 14)
	content().add_child(_grid)
	var pair: Array[Worker] = [first, second]
	_add_row("", first.display_name, second.display_name, &"ParchmentHeadingLabel")
	for column in COLUMNS:
		_add_row(SettlerList.TITLES[column], SettlerList.cell(first, column), SettlerList.cell(second, column))
	_add_row("Traits", _traits(first), _traits(second))
	for skill in SettlerList.skills_of(pair):
		_grid.add_child(_label(skill.display_name))
		for worker in pair:
			_grid.add_child(_skill_cell(worker, skill))
	open()


## Every text on the sheet, row by row. Used by tests.
func texts() -> Array[String]:
	var result: Array[String] = []
	for node in _grid.find_children("*", "Label", true, false):
		result.append((node as Label).text)
	return result


func _traits(worker: Worker) -> String:
	var names: PackedStringArray = []
	if worker.days_until_known > 0:
		return WorkerText.TRAITS_UNKNOWN
	for item in worker.traits:
		names.append(item.display_name)
	return ", ".join(names) if not names.is_empty() else "None"


func _skill_cell(worker: Worker, skill: SkillDef) -> Control:
	var row := HBoxContainer.new()
	row.add_child(_label(str(worker.skills.level(skill))))
	var passion := worker.skills.special_passion(skill)
	if passion != null and passion.icon != null:
		var icon := PassionIcon.new(passion)
		icon.tooltip_text = "%s: %s" % [skill.display_name, PassionIcon.describe(passion)]
		row.add_child(icon)
	return row


func _add_row(title_text: String, first: String, second: String, variation: StringName = &"ParchmentLabel") -> void:
	_grid.add_child(_label(title_text))
	for text in [first, second]:
		var label := _label(text, variation)
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.custom_minimum_size.x = COLUMN_WIDTH
		_grid.add_child(label)


func _label(text: String, variation: StringName = &"ParchmentLabel") -> Label:
	var label := Label.new()
	label.theme_type_variation = variation
	label.text = text
	return label

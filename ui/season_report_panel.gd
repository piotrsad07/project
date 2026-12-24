class_name SeasonReportPanel
extends ParchmentScroll
## The season report scroll: what the last season made, used and lost to rot, who came and went,
## and the year chart. Opened from the Village scroll or the note's "report is ready" button.
## Only reads; rebuilt each time it opens.

const HEADINGS: PackedStringArray = ["Goods", "Made", "Used or traded", "Rotted"]

var _state: GameState
var _catalog: ResourceCatalog
var chart: YearChart


func _ready() -> void:
	super()
	opened.connect(refresh)


## Connects the scroll to the game. Call once.
func setup(state: GameState, catalog: ResourceCatalog) -> void:
	_state = state
	_catalog = catalog


func refresh() -> void:
	if _state == null:
		return
	for child in content().get_children():
		content().remove_child(child)
		child.queue_free()
	var report := SeasonReport.last_finished(_state)
	if report == null:
		report = SeasonReport.current(_state)
	if report != null:
		_add_report(report)
	_add_chart()


## Every text on the scroll, the table's cells included. Used by tests.
func texts() -> Array[String]:
	var result: Array[String] = []
	for label: Label in content().find_children("*", "Label", true, false):
		result.append(label.text)
	return result


func _add_report(report: SeasonReport) -> void:
	_line("%s, year %d%s" % [report.season_name, report.year, "" if report.finished else " (so far)"],
			&"ParchmentHeadingLabel")
	if report.counted_from > 0:
		_line("Counted from day %d." % report.counted_from, &"ParchmentMutedLabel")
	_line("Born %d, arrived %d, died %d" % [report.born, report.arrived, report.died])
	var table := GridContainer.new()
	table.columns = HEADINGS.size()
	table.add_theme_constant_override("h_separation", 18)
	for heading in HEADINGS:
		table.add_child(_label(heading, &"ParchmentMutedLabel"))
	var rows := 0
	for resource in _catalog.resources:
		var counts: Array[int] = []
		for kind: Dictionary in [report.made, report.used, report.rotted]:
			counts.append(int(kind.get(resource.id, 0)))
		if counts == [0, 0, 0]:
			continue
		rows += 1
		table.add_child(_label(resource.display_name, &"ParchmentLabel"))
		for count in counts:
			table.add_child(_label(str(count), &"ParchmentLabel"))
	if rows == 0:
		table.queue_free()
		_line("No goods were made or used.")
	else:
		content().add_child(table)


func _add_chart() -> void:
	_line("The year so far", &"ParchmentHeadingLabel")
	chart = YearChart.new()
	chart.show_samples(_state.season_log.samples)
	content().add_child(chart)
	for series in YearChart.SERIES:
		var line := _line(chart.legend(series[0], series[1]))
		line.add_theme_color_override("font_color", series[2])


func _label(text: String, style: StringName) -> Label:
	var label := Label.new()
	label.text = text
	label.theme_type_variation = style
	return label


func _line(text: String, style: StringName = &"ParchmentLabel") -> Label:
	var label := _label(text, style)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content().add_child(label)
	return label

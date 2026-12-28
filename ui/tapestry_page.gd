class_name TapestryPage
extends RefCounted
## The Tapestry tab of the Chronicle scroll: rows of cloth panels, oldest first. Only reads.

const COLUMNS := 3
const PANEL_WIDTH := 150.0
## Cloth colours by chronicle kind; other kinds take the banner cloth.
const CLOTHS: Dictionary[StringName, Color] = {
	&"burned": UiPalette.RIBBON_PAUSED, &"death": UiPalette.CLOTH,
	&"feast": UiPalette.PLANK_TOP, &"contest": UiPalette.PLANK_BOTTOM,
}
const EMPTY_TEXT := "Nothing is woven yet."


static func fill(into: Control, state: GameState) -> void:
	var def := state.rules.legacy if state != null and state.rules != null else null
	var panels: Array[Dictionary] = [] as Array[Dictionary] if def == null else Tapestry.panels(state, def)
	if panels.is_empty():
		var empty := Label.new()
		empty.text = EMPTY_TEXT
		empty.theme_type_variation = &"ParchmentMutedLabel"
		into.add_child(empty)
		return
	var grid := GridContainer.new()
	grid.columns = COLUMNS
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	into.add_child(grid)
	for panel in panels:
		grid.add_child(_cloth(panel))


## One woven square: a coloured band with the year and title, the line in its tooltip.
static func _cloth(panel: Dictionary) -> Control:
	var cloth := ColorRect.new()
	cloth.color = CLOTHS.get(panel["kind"], UiPalette.CREST_CLOTH)
	cloth.custom_minimum_size = Vector2(PANEL_WIDTH, 70.0)
	cloth.tooltip_text = panel["text"]
	var label := Label.new()
	label.text = "Year %d\n%s" % [panel["year"], panel["title"]]
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_color_override("font_color", UiPalette.BANNER_TEXT)
	cloth.add_child(label)
	return cloth

class_name FamilyPage
extends ScrollContainer
## The Family tab of the settler panel: a small family tree as text, oldest generation first.

const DIED_TEXT := " (died)"
const NOBODY_TEXT := "No family yet."
const HEIGHT := 260.0

var _box: VBoxContainer
var _shown: Array[String] = []


func _init() -> void:
	custom_minimum_size = Vector2(0, HEIGHT)
	horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_box = VBoxContainer.new()
	_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_box.add_theme_constant_override("separation", 4)
	add_child(_box)


func show_family(family: FamilySystem, settler_id: int) -> void:
	var lines: Array[String] = []
	var styles: Array[StringName] = []
	var partner := family.partner(settler_id)
	var partners: Array[int] = []
	if partner != 0:
		partners.append(partner)
	var groups: Array = [
		["Grandparents", family.grandparents(settler_id)],
		["Parents", family.parents(settler_id)],
		["Husband or wife", partners],
		["Brothers and sisters", family.siblings(settler_id)],
		["Children", family.children(settler_id)],
	]
	for group in groups:
		if (group[1] as Array).is_empty():
			continue
		lines.append(group[0])
		styles.append(&"MutedLabel")
		for relative in group[1]:
			lines.append(family.full_name(relative) + ("" if family.is_alive(relative) else DIED_TEXT))
			styles.append(&"CardNameLabel")
	if lines.is_empty():
		lines.append(NOBODY_TEXT)
		styles.append(&"MutedLabel")
	if lines != _shown:
		_rebuild(lines, styles)


## The lines shown, top to bottom. Used by tests.
func texts() -> Array[String]:
	return _shown.duplicate()


func _rebuild(lines: Array[String], styles: Array[StringName]) -> void:
	_shown = lines
	for label in _box.get_children():
		_box.remove_child(label)
		label.queue_free()
	for index in lines.size():
		var label := Label.new()
		label.text = lines[index]
		label.theme_type_variation = styles[index]
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_box.add_child(label)

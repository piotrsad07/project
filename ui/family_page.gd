class_name FamilyPage
extends ScrollContainer
## The Family tab of the settler panel: a small family tree as text, oldest generation first,
## then godparents and the heirloom.
## Living relatives are links.

## A living relative's name was clicked.
signal relative_clicked(settler_id: int)

const AWAY_TEXT := " (away)"
const DIED_TEXT := " (died)"
const NOBODY_TEXT := "No family yet."
const HEIGHT := 260.0

var _box: VBoxContainer
var _shown: Array[String] = []
## The settler id behind each shown line (0 = not a link).
var _ids: Array[int] = []
var _links: Array[LinkButton] = []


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
	var ids: Array[int] = []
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
		["Godparent", [family.godparent(settler_id)] if family.godparent(settler_id) != 0 else []],
		["Godchildren", family.godchildren(settler_id)],
	]
	for group in groups:
		if (group[1] as Array).is_empty():
			continue
		lines.append(group[0])
		styles.append(&"MutedLabel")
		ids.append(0)
		for relative in group[1]:
			lines.append(family.full_name(relative) + ("" if family.is_alive(relative) else (AWAY_TEXT if family.is_away(relative) else DIED_TEXT)))
			styles.append(&"CardNameLabel")
			ids.append(relative if family.is_alive(relative) else 0)
	var heirloom := family.heirloom_name(settler_id)
	if heirloom != "":
		lines.append("Heirloom")
		styles.append(&"MutedLabel")
		ids.append(0)
		lines.append(heirloom)
		styles.append(&"CardNameLabel")
		ids.append(0)
	if lines.is_empty():
		lines.append(NOBODY_TEXT)
		styles.append(&"MutedLabel")
		ids.append(0)
	if lines != _shown or ids != _ids:
		_rebuild(lines, styles, ids)


## The lines shown, top to bottom. Used by tests.
func texts() -> Array[String]:
	return _shown.duplicate()


## The living relatives' links, top to bottom. Used by tests.
func links() -> Array[LinkButton]:
	return _links.duplicate()


func _rebuild(lines: Array[String], styles: Array[StringName], ids: Array[int]) -> void:
	_shown = lines
	_ids = ids
	_links.clear()
	for label in _box.get_children():
		_box.remove_child(label)
		label.queue_free()
	for index in lines.size():
		if ids[index] != 0:
			_add_link(lines[index], ids[index])
			continue
		var label := Label.new()
		label.text = lines[index]
		label.theme_type_variation = styles[index]
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_box.add_child(label)


func _add_link(text: String, settler_id: int) -> void:
	var link := LinkButton.new()
	link.text = text
	link.theme_type_variation = &"NameLink"
	link.tooltip_text = "Click to go there"
	link.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	link.pressed.connect(func() -> void: relative_clicked.emit(settler_id))
	_box.add_child(link)
	_links.append(link)

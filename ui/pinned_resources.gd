class_name PinnedResources
extends VBoxContainer
## The narrow stack of pinned resources in the bottom-right corner: per row a small dark
## square with the icon, then the number, on a dark see-through bar. Hidden when nothing is pinned.

const SQUARE_SIZE := 30.0
const ICON_SIZE := 22.0
const BAR_BG := Color(0.0, 0.0, 0.0, 0.5)
const MIN_NUMBER_WIDTH := 44.0

var _stockpile: StockpileService
var _pins: ResourcePins
var _shown: Array[ResourceDef] = []
var _numbers: Dictionary[ResourceDef, Label] = {}


func setup(stockpile: StockpileService, pins: ResourcePins) -> void:
	_stockpile = stockpile
	_pins = pins
	stockpile.changed.connect(refresh)
	pins.changed.connect(refresh)
	refresh()


func refresh() -> void:
	if _pins == null:
		return
	var wanted := _pins.pinned()
	if wanted != _shown:
		_rebuild(wanted)
	for res in _shown:
		_show_number(res)
	visible = not _shown.is_empty()


func shown() -> Array[ResourceDef]:
	return _shown


func number_text(res: ResourceDef) -> String:
	return str(_stockpile.total(res))


func _rebuild(wanted: Array[ResourceDef]) -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	_numbers.clear()
	_shown = wanted.duplicate()
	for res in _shown:
		add_child(_make_row(res))


func _make_row(res: ResourceDef) -> PanelContainer:
	var bar := PanelContainer.new()
	bar.name = String(res.id).capitalize() + "Row"
	bar.tooltip_text = "%s (drag to reorder)" % res.display_name
	bar.set_drag_forwarding(_drag_row.bind(res), _can_drop_row, _drop_row.bind(res))
	bar.mouse_filter = Control.MOUSE_FILTER_STOP
	var back := _flat_box(BAR_BG, 4)
	back.set_border_width_all(1)
	back.border_color = UiPalette.PARCHMENT_RULE
	back.shadow_color = UiPalette.ROD_SHADOW
	back.shadow_size = 5
	back.shadow_offset = Vector2(0.0, 3.0)
	bar.add_theme_stylebox_override("panel", back)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	bar.add_child(row)
	row.add_child(_make_square(res))
	var number := Label.new()
	number.theme_type_variation = &"TagNumberLabel"
	number.custom_minimum_size.x = MIN_NUMBER_WIDTH
	number.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	number.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	number.mouse_filter = Control.MOUSE_FILTER_PASS
	row.add_child(number)
	_numbers[res] = number
	return bar


func _drag_row(_at: Vector2, res: ResourceDef) -> Variant:
	var preview := Label.new()
	preview.text = res.display_name
	set_drag_preview(preview)
	return res


func _can_drop_row(_at: Vector2, data: Variant) -> bool:
	return data is ResourceDef and _pins.is_pinned(data)


func _drop_row(_at: Vector2, data: Variant, onto: ResourceDef) -> void:
	_pins.move(data, onto)


func _make_square(res: ResourceDef) -> PanelContainer:
	var square := PanelContainer.new()
	square.custom_minimum_size = Vector2(SQUARE_SIZE, SQUARE_SIZE)
	square.mouse_filter = Control.MOUSE_FILTER_PASS
	square.add_theme_stylebox_override("panel", _flat_box(UiPalette.BUTTON_BG, 3))
	var icon := TextureRect.new()
	icon.texture = res.icon
	icon.custom_minimum_size = Vector2(ICON_SIZE, ICON_SIZE)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon.mouse_filter = Control.MOUSE_FILTER_PASS
	square.add_child(icon)
	return square


func _show_number(res: ResourceDef) -> void:
	var label := _numbers[res]
	label.text = number_text(res)
	var color := UiPalette.BAD if _stockpile.total(res) <= 0 else UiPalette.LIGHT_TEXT
	label.add_theme_color_override("font_color", color)


func _flat_box(color: Color, radius: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(radius)
	box.content_margin_left = 3.0
	box.content_margin_right = 6.0
	box.content_margin_top = 2.0
	box.content_margin_bottom = 2.0
	return box

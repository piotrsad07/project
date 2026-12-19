class_name ResourcesPanel
extends ParchmentScroll
## The Resources panel: one row per resource of the catalog with its icon, name, the total in
## all stores and a pin button (pinned resources show in the corner of the screen).
## Food is listed by type; meals are only on the HUD tag.

const ICON_SIZE := 24.0
const PIN_ICON := preload("res://ui/icons/pin.svg")
const PIN_BUTTON_SIZE := 26.0
const PIN_TOOLTIP := "Pin to the corner"
const UNPIN_TOOLTIP := "Unpin"

var _stockpile: StockpileService
var _catalog: ResourceCatalog
var _pins: ResourcePins
var _totals: Dictionary[ResourceDef, Label] = {}
var _buttons: Dictionary[ResourceDef, Button] = {}


func setup(stockpile: StockpileService, catalog: ResourceCatalog, pins: ResourcePins) -> void:
	_stockpile = stockpile
	_catalog = catalog
	_pins = pins
	stockpile.changed.connect(refresh)
	pins.changed.connect(refresh)
	_build()
	refresh()


func refresh() -> void:
	if _stockpile == null or _catalog == null:
		return
	for res in _totals:
		_totals[res].text = total_text(res)
		_update_pin_button(res)


func row_count() -> int:
	return _totals.size()


func total_text(res: ResourceDef) -> String:
	return str(_stockpile.total(res))


func pin_button(res: ResourceDef) -> BaseButton:
	return _buttons[res]


func _build() -> void:
	for child in content().get_children():
		content().remove_child(child)
		child.queue_free()
	_totals.clear()
	_buttons.clear()
	for res in _catalog.resources:
		content().add_child(_make_row(res))


func _make_row(res: ResourceDef) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.add_child(_make_icon(res))
	var name_label := Label.new()
	name_label.theme_type_variation = &"ParchmentLabel"
	name_label.text = res.display_name
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(name_label)
	var total := Label.new()
	total.theme_type_variation = &"ParchmentHeadingLabel"
	total.custom_minimum_size.x = 56.0
	total.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(total)
	_totals[res] = total
	var button := _make_pin_button(res)
	row.add_child(button)
	_buttons[res] = button
	return row


func _make_icon(res: ResourceDef) -> TextureRect:
	var icon := TextureRect.new()
	icon.texture = res.icon
	icon.custom_minimum_size = Vector2(ICON_SIZE, ICON_SIZE)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	return icon


func _make_pin_button(res: ResourceDef) -> Button:
	var button := Button.new()
	button.toggle_mode = true
	button.icon = PIN_ICON
	button.expand_icon = true
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(PIN_BUTTON_SIZE, PIN_BUTTON_SIZE)
	button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.theme_type_variation = &"PinButton"
	button.pressed.connect(func() -> void: _pins.toggle(res))
	return button


func _update_pin_button(res: ResourceDef) -> void:
	var button := _buttons[res]
	var pinned := _pins.is_pinned(res)
	button.set_pressed_no_signal(pinned)
	button.tooltip_text = UNPIN_TOOLTIP if pinned else PIN_TOOLTIP

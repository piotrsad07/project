class_name ResourcesPanel
extends ParchmentScroll
## The Resources panel: one row per resource of the catalog with its icon, name, the total in
## all stores and a pin button (pinned resources show in the corner of the screen).
## Food is listed by type; meals are only on the HUD tag.
## With a GameState it also shows the eating order (arrows move a food) and, beside each
## total, what was made and used per day.

const ICON_SIZE := 24.0
const PIN_ICON := preload("res://ui/icons/pin.svg")
const PIN_BUTTON_SIZE := 26.0
const PIN_TOOLTIP := "Pin to the corner"
const UNPIN_TOOLTIP := "Unpin"
const UP_ICON := preload("res://ui/icons/arrow_up.svg")
const DOWN_ICON := preload("res://ui/icons/arrow_down.svg")
const ORDER_TITLE := "Eating order"
const ORDER_HINT := "Settlers eat the highest food they can reach."
const MIX_TEXT := "Mix foods"
const MIX_TOOLTIP := "Settlers skip what they ate in their last 2 meals if there is another kind. Varied meals make them happier."

var _stockpile: StockpileService
var _catalog: ResourceCatalog
var _pins: ResourcePins
var _totals: Dictionary[ResourceDef, Label] = {}
var _buttons: Dictionary[ResourceDef, Button] = {}
var _state: GameState
var _day_labels: Dictionary[ResourceDef, Label] = {}
var _order_rows: VBoxContainer
var _day_caption: Label
var _mix_button: Button


func setup(stockpile: StockpileService, catalog: ResourceCatalog, pins: ResourcePins, state: GameState = null) -> void:
	_stockpile = stockpile
	_catalog = catalog
	_pins = pins
	stockpile.changed.connect(refresh)
	pins.changed.connect(refresh)
	_state = state
	if state != null:
		state.ledger.changed.connect(refresh)
		state.food_order.changed.connect(_fill_order)
		state.clock.day_changed.connect(func(_day: int) -> void: refresh())
		opened.connect(refresh)
	_build()
	refresh()


func refresh() -> void:
	if _stockpile == null or _catalog == null:
		return
	for res in _totals:
		_totals[res].text = total_text(res)
		_update_pin_button(res)
	_update_day_figures()


func row_count() -> int:
	return _totals.size()


func total_text(res: ResourceDef) -> String:
	return str(_stockpile.total(res))


## "+12  -8" (made and used), or "" when nothing happened or there is no GameState.
func day_text(res: ResourceDef) -> String:
	return _day_labels[res].text if _day_labels.has(res) else ""


## The foods as listed under "Eating order", first eaten first.
func food_order_shown() -> Array[ResourceDef]:
	if _state == null:
		return []
	var foods: Array[ResourceDef] = []
	foods.assign(_catalog.resources.filter(func(res: ResourceDef) -> bool: return res.food_value > 0.0))
	return _state.food_order.ordered(foods)


## Moves a food one place up (-1) or down (+1) in the eating order.
func move_food(res: ResourceDef, step: int) -> void:
	var foods := food_order_shown()
	var from := foods.find(res)
	var to := from + step
	if from < 0 or to < 0 or to >= foods.size():
		return
	foods[from] = foods[to]
	foods[to] = res
	_state.execute(SetFoodOrderCommand.new(foods))


func pin_button(res: ResourceDef) -> BaseButton:
	return _buttons[res]


func _build() -> void:
	for child in content().get_children():
		content().remove_child(child)
		child.queue_free()
	_totals.clear()
	_buttons.clear()
	_day_labels.clear()
	if _state != null:
		_build_order()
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
	if _state != null:
		var day := Label.new()
		day.theme_type_variation = &"ParchmentLabel"
		day.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		day.mouse_filter = Control.MOUSE_FILTER_PASS
		row.add_child(day)
		_day_labels[res] = day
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


## The "Eating order" block and the caption that says which day the figures are about.
func _build_order() -> void:
	content().add_child(_make_label(ORDER_TITLE, &"ParchmentHeadingLabel"))
	content().add_child(_make_label(ORDER_HINT, &"ParchmentLabel"))
	_order_rows = VBoxContainer.new()
	content().add_child(_order_rows)
	_mix_button = Button.new()
	_mix_button.tooltip_text = MIX_TOOLTIP
	_mix_button.toggle_mode = true
	_mix_button.focus_mode = Control.FOCUS_NONE
	_mix_button.toggled.connect(func(on: bool) -> void: _state.execute(SetMixFoodsCommand.new(on)))
	content().add_child(_mix_button)
	_fill_order()
	content().add_child(HSeparator.new())
	_day_caption = _make_label("", &"ParchmentLabel")
	_day_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	content().add_child(_day_caption)


func mix_button() -> Button:
	return _mix_button


func _fill_order() -> void:
	_mix_button.set_pressed_no_signal(_state.food_order.mix)
	_mix_button.text = "%s: %s" % [MIX_TEXT, "on" if _state.food_order.mix else "off"]
	for child in _order_rows.get_children():
		_order_rows.remove_child(child)
		child.queue_free()
	var foods := food_order_shown()
	for i in foods.size():
		var res := foods[i]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		row.add_child(_make_icon(res))
		var name_label := _make_label("%d. %s" % [i + 1, res.display_name], &"ParchmentLabel")
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(name_label)
		row.add_child(_make_arrow(res, -1, i == 0))
		row.add_child(_make_arrow(res, 1, i == foods.size() - 1))
		_order_rows.add_child(row)


func _make_arrow(res: ResourceDef, step: int, at_end: bool) -> Button:
	var button := _make_icon_button(UP_ICON if step < 0 else DOWN_ICON)
	button.tooltip_text = "Eat earlier" if step < 0 else "Eat later"
	button.disabled = at_end
	button.pressed.connect(func() -> void: move_food(res, step))
	return button


func _make_label(text: String, variation: StringName) -> Label:
	var label := Label.new()
	label.theme_type_variation = variation
	label.text = text
	return label


func _update_day_figures() -> void:
	if _state == null:
		return
	var ledger := _state.ledger
	_day_caption.text = "Made and used yesterday" if ledger.has_yesterday() else "Made and used today so far"
	for res in _day_labels:
		var made := ledger.shown(DailyLedger.MADE, res)
		var used := ledger.shown(DailyLedger.USED, res)
		var rotted := ledger.shown(DailyLedger.ROTTED, res)
		var parts: PackedStringArray = []
		if made > 0:
			parts.append("+%d" % made)
		if used > 0:
			parts.append("−%d" % used)
		_day_labels[res].text = "  ".join(parts)
		_day_labels[res].tooltip_text = "Rotted: %d" % rotted if rotted > 0 else ""


func _make_icon(res: ResourceDef) -> TextureRect:
	var icon := TextureRect.new()
	icon.texture = res.icon
	icon.custom_minimum_size = Vector2(ICON_SIZE, ICON_SIZE)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	return icon


func _make_pin_button(res: ResourceDef) -> Button:
	var button := _make_icon_button(PIN_ICON)
	button.toggle_mode = true
	button.pressed.connect(func() -> void: _pins.toggle(res))
	return button


func _make_icon_button(icon: Texture2D) -> Button:
	var button := Button.new()
	button.icon = icon
	button.expand_icon = true
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(PIN_BUTTON_SIZE, PIN_BUTTON_SIZE)
	button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.theme_type_variation = &"PinButton"
	return button


func _update_pin_button(res: ResourceDef) -> void:
	var button := _buttons[res]
	var pinned := _pins.is_pinned(res)
	button.set_pressed_no_signal(pinned)
	button.tooltip_text = UNPIN_TOOLTIP if pinned else PIN_TOOLTIP

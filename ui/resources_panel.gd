class_name ResourcesPanel
extends ParchmentScroll
## The Resources panel: one row per resource of the catalog with its icon, name, the total in
## all stores and a pin button (pinned resources show in the corner of the screen).
## Food is listed by type; meals are only on the HUD tag.
## With a GameState it also shows the eating order (arrows move a food) and, beside each
## total, what was made and used per day.
## Each row shows how full the storehouses are. The list can be sorted and goods hidden
## (StoresView). Right-click a good for a card: who makes and uses it, its value and the
## "keep back" amount.

## "Show where" was pressed on a good's card.
signal show_where_requested(res: ResourceDef)

const ICON_SIZE := 24.0
const PIN_ICON := preload("res://ui/icons/pin.svg")
const PIN_BUTTON_SIZE := 26.0
const PIN_TOOLTIP := "Pin to the corner"
const UNPIN_TOOLTIP := "Unpin"
const UP_ICON := preload("res://ui/icons/arrow_up.svg")
const DOWN_ICON := preload("res://ui/icons/arrow_down.svg")
const ORDER_TITLE := "Eating order"
const ORDER_HINT := "Settlers eat the highest food they can reach."
const INFO_ACTION := &"resource_info"
const INFO_HINT := "Right-click a good to see more."
const SORT_NAMES: Array[String] = ["usual order", "most first", "name", "fullest first"]
const FULLNESS_TOOLTIP := "How full the storehouses are"
const CARD_INDENT := 32
const KEEP_HINT := "Workshops don't use these and they aren't sold."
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
var view: StoresView
var _rows: VBoxContainer
var _blocks: Dictionary[ResourceDef, VBoxContainer] = {}
var _names: Dictionary[ResourceDef, Label] = {}
var _percents: Dictionary[ResourceDef, Label] = {}
var _sort_button: Button
var _hidden_button: Button
var _silver_label: Label
var _show_hidden: bool = false
## The good whose card is open (null = none), and the card itself.
var _info: ResourceDef
var _card: VBoxContainer
## The parts of the card that change with the stores; updated in place so a click isn't lost.
var _card_value: Label
var _card_keep: Label
var _card_less: Button


func setup(stockpile: StockpileService, catalog: ResourceCatalog, pins: ResourcePins, state: GameState = null, stores_view: StoresView = null) -> void:
	_stockpile = stockpile
	_catalog = catalog
	_pins = pins
	stockpile.changed.connect(refresh)
	pins.changed.connect(refresh)
	_state = state
	view = stores_view
	if view == null:
		view = StoresView.new()
		view.load_or_default()
	view.changed.connect(_arrange)
	opened.connect(_arrange)
	opened.connect(refresh)
	if state != null:
		state.reserves.changed.connect(refresh)
		state.market.changed.connect(refresh)
		state.ledger.changed.connect(refresh)
		state.food_order.changed.connect(_fill_order)
		state.clock.day_changed.connect(func(_day: int) -> void: refresh())
	_build()
	_arrange()


## Does nothing while the scroll is rolled up (rewriting it costs about 10 ms and goods change
## all the time); opening it catches up.
func refresh() -> void:
	if not is_open() or _stockpile == null or _catalog == null:
		return
	for res in _totals:
		_totals[res].text = total_text(res)
		_update_pin_button(res)
		var percent := _stockpile.fullness_percent(res)
		_percents[res].text = "" if percent < 0 else "%d%%" % percent
		var kept := 0 if _state == null else _state.reserves.of(res)
		_names[res].text = res.display_name if kept == 0 else "%s (keep %d)" % [res.display_name, kept]
	_update_day_figures()
	if _silver_label != null:
		_silver_label.text = "Spare goods are worth up to %d silver" % Market.spare_value(_state, _catalog)
	_update_card()


func row_count() -> int:
	return _totals.size()


func total_text(res: ResourceDef) -> String:
	return str(_stockpile.total(res))


func fullness_text(res: ResourceDef) -> String:
	return _percents[res].text


func name_text(res: ResourceDef) -> String:
	return _names[res].text


func silver_text() -> String:
	return "" if _silver_label == null else _silver_label.text


func sort_button() -> Button:
	return _sort_button


func hidden_button() -> Button:
	return _hidden_button


## The goods in the order the rows are listed now, hidden ones left out unless shown.
func listed() -> Array[ResourceDef]:
	var result: Array[ResourceDef] = []
	for child in _rows.get_children():
		for res in _blocks:
			if _blocks[res] == child and child.visible:
				result.append(res)
	return result


## Opens the card under this good, or closes it if it is already open.
func toggle_info(res: ResourceDef) -> void:
	_info = null if _info == res else res
	_fill_card()


func card_text() -> String:
	var lines: PackedStringArray = []
	if _card != null:
		for child in _card.get_children():
			if child is Label:
				lines.append((child as Label).text)
	return "\n".join(lines)


## The card's button with this text, or null.
func card_button(text: String) -> Button:
	if _card == null:
		return null
	for child in _card.find_children("*", "Button", true, false):
		if (child as Button).text == text:
			return child as Button
	return null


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
	_blocks.clear()
	_names.clear()
	_percents.clear()
	_card = null
	_silver_label = null
	_build_top()
	if _state != null:
		_day_caption = _make_label("", &"ParchmentLabel")
		_day_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		content().add_child(_day_caption)
	_rows = VBoxContainer.new()
	content().add_child(_rows)
	for res in _catalog.resources:
		var block := VBoxContainer.new()
		block.add_child(_make_row(res))
		_blocks[res] = block
		_rows.add_child(block)
	_hidden_button = _make_text_button("")
	_hidden_button.pressed.connect(func() -> void:
		_show_hidden = not _show_hidden
		_arrange())
	content().add_child(_hidden_button)
	if _state != null:
		content().add_child(HSeparator.new())
		_build_order()


func _build_top() -> void:
	if _state != null and _state.rules.market != null:
		_silver_label = _make_label("", &"ParchmentLabel")
		content().add_child(_silver_label)
	_sort_button = _make_text_button("")
	_sort_button.pressed.connect(func() -> void: view.next_sort())
	content().add_child(_sort_button)
	content().add_child(_make_label(INFO_HINT, &"ParchmentLabel"))
	content().add_child(HSeparator.new())


## Puts the rows in the chosen order and shows or leaves out the hidden ones.
func _arrange() -> void:
	if view == null or _rows == null:
		return
	var order := view.sorted(_catalog, _stockpile)
	for i in order.size():
		var block := _blocks[order[i]]
		_rows.move_child(block, i)
		block.visible = _show_hidden or not view.is_hidden(order[i])
	_sort_button.text = "Sort: %s" % SORT_NAMES[view.sort_mode]
	var count := view.hidden_count(_catalog)
	_hidden_button.visible = count > 0
	_hidden_button.text = "Put hidden goods away" if _show_hidden else "Show hidden (%d)" % count
	_fill_card()


## Rebuilds the open card (there is at most one).
func _fill_card() -> void:
	if _card != null:
		var old_frame := _card.get_parent()
		old_frame.get_parent().remove_child(old_frame)
		old_frame.queue_free()
		_card = null
	if _info == null or not _blocks.has(_info):
		return
	var frame := MarginContainer.new()
	frame.add_theme_constant_override("margin_left", CARD_INDENT)
	_blocks[_info].add_child(frame)
	_card = VBoxContainer.new()
	frame.add_child(_card)
	var rules: GameRulesDef = _state.rules if _state != null else GameRulesDef.new()
	_add_card_line("Made by: %s" % _listed_or_none(ResourceUses.makers(_info)))
	_add_card_line("Used for: %s" % _listed_or_none(ResourceUses.users(_info, rules)))
	_card_value = _add_card_line(_value_text(_info))
	_card_keep = null
	_card_less = null
	if _state != null:
		_card.add_child(_make_keep_row(_info))
		_add_card_line(KEEP_HINT)
	var res := _info
	var hide_button := _make_text_button("Show again" if view.is_hidden(res) else "Hide from list")
	hide_button.pressed.connect(func() -> void: view.set_hidden(res, not view.is_hidden(res)))
	_card.add_child(hide_button)
	var where := _make_text_button("Show where")
	where.pressed.connect(func() -> void: show_where_requested.emit(res))
	_card.add_child(where)
	_card.add_child(HSeparator.new())
	_update_card()


func _update_card() -> void:
	if _card == null:
		return
	_card_value.text = _value_text(_info)
	if _state != null:
		var kept := _state.reserves.of(_info)
		_card_keep.text = "Keep back: %d" % kept
		_card_less.disabled = kept == 0


func _add_card_line(text: String) -> Label:
	var label := _make_label(text, &"ParchmentLabel")
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_card.add_child(label)
	return label


func _listed_or_none(names: PackedStringArray) -> String:
	return ", ".join(names) if not names.is_empty() else "nothing"


func _value_text(res: ResourceDef) -> String:
	if not Market.can_trade(res):
		return "Can't be traded"
	var each := "Worth %s silver each" % str(res.silver_value).trim_suffix(".0")
	if _state == null:
		return each
	return "%s. Spare: %d" % [each, Market.spare_above_keep(_state, res)]


func _make_keep_row(res: ResourceDef) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var label := _make_label("", &"ParchmentHeadingLabel")
	_card_keep = label
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	for step: int in [-res.reserve_step, res.reserve_step]:
		var button := _make_text_button("−" if step < 0 else "+")
		button.custom_minimum_size = Vector2(PIN_BUTTON_SIZE, PIN_BUTTON_SIZE)
		if step < 0:
			_card_less = button
		button.pressed.connect(func() -> void:
			_state.execute(SetReserveCommand.new(res, maxi(_state.reserves.of(res) + step, 0))))
		row.add_child(button)
	return row


func _make_text_button(text: String) -> Button:
	var button := Button.new()
	button.text = text
	button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	button.focus_mode = Control.FOCUS_NONE
	return button


func _on_row_input(event: InputEvent, res: ResourceDef, row: Control) -> void:
	if event.is_action_pressed(INFO_ACTION):
		toggle_info(res)
		row.accept_event()


func _make_row(res: ResourceDef) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.mouse_filter = Control.MOUSE_FILTER_STOP
	row.gui_input.connect(_on_row_input.bind(res, row))
	var icon := _make_icon(res)
	icon.mouse_filter = Control.MOUSE_FILTER_PASS
	row.add_child(icon)
	var name_label := Label.new()
	name_label.theme_type_variation = &"ParchmentLabel"
	name_label.text = res.display_name
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(name_label)
	_names[res] = name_label
	if _state != null:
		var day := Label.new()
		day.theme_type_variation = &"ParchmentLabel"
		day.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		day.mouse_filter = Control.MOUSE_FILTER_PASS
		row.add_child(day)
		_day_labels[res] = day
	var percent := _make_label("", &"ParchmentLabel")
	percent.custom_minimum_size.x = 40.0
	percent.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	percent.mouse_filter = Control.MOUSE_FILTER_PASS
	percent.tooltip_text = FULLNESS_TOOLTIP
	row.add_child(percent)
	_percents[res] = percent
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


## The "Eating order" block.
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
		if parts.is_empty() and rotted > 0:
			parts.append("rot %d" % rotted)   # something to hover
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

class_name MarketPanel
extends ParchmentScroll
## The Market scroll: the silver on both sides and, per good, how much to keep and (while the
## merchant is here) how much to give or take. The Trade button runs one TradeCommand.

const ICON_SIZE := 24.0
const STEP_BUTTON_SIZE := 28.0
const AMOUNT_WIDTH := 70.0

var _state: GameState
var _market: Market
var _catalog: ResourceCatalog
## The trade being put together: below 0 = give to the merchant, above 0 = take.
var _offer: Dictionary[ResourceDef, int] = {}
var _trade_button: Button


func setup(state: GameState, market: Market, catalog: ResourceCatalog) -> void:
	_state = state
	_market = market
	_catalog = catalog
	opened.connect(_start_over)


func offer_of(resource: ResourceDef) -> int:
	return _offer.get(resource, 0)


## One press of − (step -1, give more) or + (step 1, take more) on a good's trade amount.
func change_offer(resource: ResourceDef, step: int) -> void:
	var lowest := -_market.sellable(_state, resource)
	var highest: int = _market.visitor_goods(_state).get(resource, 0)
	var amount := clampi(offer_of(resource) + step * resource.trade_lot, lowest, highest)
	if amount == 0:
		_offer.erase(resource)
	else:
		_offer[resource] = amount
	refresh()


func change_keep(resource: ResourceDef, step: int) -> void:
	var amount := maxi(_state.market.keep_of(resource) + step * _market.def.keep_step, 0)
	_state.execute(SetKeepAmountCommand.new(resource, amount))
	_offer.erase(resource)
	refresh()


## Makes the trade that is put together. False if it isn't possible.
func trade() -> bool:
	var done := _state.execute(TradeCommand.new(_market, _given(), _taken()))
	if done:
		_offer.clear()
		refresh()
	return done


func trade_button() -> Button:
	return _trade_button


func refresh() -> void:
	for child in content().get_children():
		content().remove_child(child)
		child.queue_free()
	_trade_button = null
	if _market.def == null:
		return
	var open_now := _market.is_open(_state)
	_add_header(open_now)
	if open_now:
		_add_deal()
	for resource in _catalog.resources:
		if Market.can_trade(resource):
			_add_good(resource, open_now)


func _start_over() -> void:
	_offer.clear()
	refresh()


func _add_header(open_now: bool) -> void:
	_line("Your silver: %d" % _state.treasury.silver, &"ParchmentHeadingLabel")
	if open_now:
		_line("The merchant has %d silver and leaves at %d:00." % [_market.visitor_silver(_state), _market.def.leave_hour])
	else:
		var day := _market.next_market_day(_state.clock)
		var when := "today at %d:00" % _market.def.arrive_hour if day == _state.clock.day() else "on day %d" % day
		_line("No merchant now. The next one comes %s." % when)
	_line("Only goods above the \"keep\" amount can be sold.")
	if open_now:
		_line("On the right of each good, − gives it away and + takes it.")


func _add_good(resource: ResourceDef, open_now: bool) -> void:
	content().add_child(HSeparator.new())
	var heading := _row()
	var icon := TextureRect.new()
	icon.texture = resource.icon
	icon.custom_minimum_size = Vector2(ICON_SIZE, ICON_SIZE)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	heading.add_child(icon)
	var name_text := "%s: you have %d" % [resource.display_name, _state.stockpile.total(resource)]
	var offered: int = _market.visitor_goods(_state).get(resource, 0)
	if open_now and offered > 0:
		name_text += ", merchant has %d" % offered
	var name_label := _label(name_text, &"ParchmentLabel")
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.add_child(name_label)
	var price := "Silver for one: sell %.2f, buy %.2f" % [resource.silver_value * _market.def.sell_share,
			resource.silver_value * _market.def.buy_share]
	name_label.tooltip_text = price
	name_label.mouse_filter = Control.MOUSE_FILTER_PASS
	var controls := _row()
	controls.add_child(_label("Keep", &"ParchmentMutedLabel"))
	_add_stepper(controls, str(_state.market.keep_of(resource)), change_keep.bind(resource))
	if open_now:
		var spacer := Control.new()
		spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		controls.add_child(spacer)
		var amount := offer_of(resource)
		var text := "give %d" % -amount if amount < 0 else ("take %d" % amount if amount > 0 else "-")
		_add_stepper(controls, text, change_offer.bind(resource))


## The trade put together so far, above the goods so it never scrolls out of sight at first.
func _add_deal() -> void:
	content().add_child(HSeparator.new())
	var silver := _market.balance(_given(), _taken())
	var summary := "You receive %d silver." % silver if silver >= 0 else "You pay %d silver." % -silver
	_line(summary, &"ParchmentHeadingLabel")
	var problem := _market.trade_problem(_state, _given(), _taken())
	if not problem.is_empty():
		_line(problem, &"ParchmentMutedLabel")
	_trade_button = Button.new()
	_trade_button.text = "Trade"
	_trade_button.focus_mode = Control.FOCUS_NONE
	_trade_button.disabled = not problem.is_empty()
	_trade_button.pressed.connect(trade)
	content().add_child(_trade_button)


func _given() -> Dictionary[ResourceDef, int]:
	var result: Dictionary[ResourceDef, int] = {}
	for resource in _offer:
		if _offer[resource] < 0:
			result[resource] = -_offer[resource]
	return result


func _taken() -> Dictionary[ResourceDef, int]:
	var result: Dictionary[ResourceDef, int] = {}
	for resource in _offer:
		if _offer[resource] > 0:
			result[resource] = _offer[resource]
	return result


## "[−] text [+]"; `change` is called with -1 or 1.
func _add_stepper(row: HBoxContainer, text: String, change: Callable) -> void:
	row.add_child(_step_button("−", change.bind(-1)))
	var label := _label(text, &"ParchmentLabel")
	label.custom_minimum_size.x = AMOUNT_WIDTH
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	row.add_child(label)
	row.add_child(_step_button("+", change.bind(1)))


func _step_button(text: String, pressed_call: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(STEP_BUTTON_SIZE, STEP_BUTTON_SIZE)
	# Deferred: the rows (and this button) are rebuilt by the call.
	button.pressed.connect(pressed_call, CONNECT_DEFERRED)
	return button


func _row() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	content().add_child(row)
	return row


func _label(text: String, variation: StringName) -> Label:
	var label := Label.new()
	label.theme_type_variation = variation
	label.text = text
	return label


func _line(text: String, variation: StringName = &"ParchmentLabel") -> void:
	var label := _label(text, variation)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content().add_child(label)

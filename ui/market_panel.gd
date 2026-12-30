class_name MarketPanel
extends ParchmentScroll
## The Market scroll: the silver on both sides and, per good, how much to keep and (while the
## merchant is here) how much to give or take. The Trade button runs one TradeCommand.

const ICON_SIZE := 24.0
const STEP_BUTTON_SIZE := 28.0
const AMOUNT_WIDTH := 70.0
const ORDER_WIDTH := 170.0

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


## Fills in the last trade made by hand, as far as today's goods allow. Trade still confirms it.
func repeat_last_trade() -> void:
	_offer.clear()
	for resource in _state.market.last_give:
		var amount := mini(_state.market.last_give[resource], _market.sellable(_state, resource))
		if amount > 0:
			_offer[resource] = -amount
	for resource in _state.market.last_take:
		var amount := mini(_state.market.last_take[resource], _market.visitor_goods(_state).get(resource, 0))
		if amount > 0:
			_offer[resource] = amount
	refresh()


## One press of the order button: none, sell spare, buy up to.
func cycle_order(resource: ResourceDef) -> void:
	var order := (_state.market.order_of(resource) + 1) % MarketState.Order.size() as MarketState.Order
	var target := resource.trade_lot if order == MarketState.Order.BUY_UP_TO else 0
	_state.execute(SetStandingOrderCommand.new(resource, order, target))
	refresh()


## One press of − or + on a "buy up to" amount.
func change_target(resource: ResourceDef, step: int) -> void:
	var target := maxi(_state.market.target_of(resource) + step * resource.trade_lot, resource.trade_lot)
	_state.execute(SetStandingOrderCommand.new(resource, MarketState.Order.BUY_UP_TO, target))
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
		_add_map_piece()
	_add_use_or_trade()
	_add_report()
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
	_line("Standing orders run by themselves when the merchant arrives.")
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
	var price := "Silver for one: sell %.2f, buy %.2f" % [
			resource.silver_value * Market.sale_factor(_state, resource) * Market.sell_share(_market.def, _state),
			resource.silver_value * Market.price_factor(_state, resource) * Market.buy_share(_market.def, _state)]
	name_label.tooltip_text = price
	name_label.mouse_filter = Control.MOUSE_FILTER_PASS
	var controls := _row()
	if _state.market.is_for_trade(resource):
		controls.add_child(_label("For trade: none kept", &"ParchmentMutedLabel"))
	else:
		controls.add_child(_label("Keep", &"ParchmentMutedLabel"))
		_add_stepper(controls, str(_state.market.keep_of(resource)), change_keep, resource)
	var reserve := _state.reserves.of(resource)
	if reserve > _state.market.keep_of(resource):
		_line("Stores keeps back %d, so only what is above that is sold." % reserve, &"ParchmentMutedLabel")
	if open_now:
		var spacer := Control.new()
		spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		controls.add_child(spacer)
		var amount := offer_of(resource)
		var text := "give %d" % -amount if amount < 0 else ("take %d" % amount if amount > 0 else "-")
		_add_stepper(controls, text, change_offer, resource)
	if open_now and Market.spare_above_keep(_state, resource) == 0 and _state.stockpile.total(resource) > 0:
		_line("All of it is kept back. Lower \"Keep\" to sell some.", &"ParchmentMutedLabel")
	_add_order(resource)


func _add_order(resource: ResourceDef) -> void:
	var order := _state.market.order_of(resource)
	var row := _row()
	var text: String = ["No order", "Order: sell spare", "Order: buy up to"][order]
	var button := _button(text, cycle_order.bind(resource))
	button.custom_minimum_size.x = ORDER_WIDTH
	button.tooltip_text = "Press to change what happens when the merchant arrives"
	row.add_child(button)
	if order == MarketState.Order.BUY_UP_TO:
		_add_stepper(row, str(_state.market.target_of(resource)), change_target, resource)


## Which qualities settlers may take, and which wait for the merchant.
func _add_use_or_trade() -> void:
	content().add_child(HSeparator.new())
	_line("For use or trade", &"ParchmentHeadingLabel")
	_line("Settlers take the best that is for use. They never take what is for trade.",
			&"ParchmentMutedLabel")
	for resource in _catalog.resources:
		var versions := QualityGoods.variants(resource)
		if versions.is_empty():
			continue
		for good: ResourceDef in [resource] + versions:
			var row := _row()
			var good_name := good.display_name if good.tier != null \
					else "%s %s" % [QualityGoods.def().plain_name, good.display_name.to_lower()]
			var name_label := _label(good_name, &"ParchmentLabel")
			name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(name_label)
			var button := _button("For trade" if _state.market.is_for_trade(good) else "For use",
					toggle_for_trade.bind(good))
			button.name = "Trade_%s" % good.id
			button.custom_minimum_size.x = ORDER_WIDTH
			row.add_child(button)


func toggle_for_trade(resource: ResourceDef) -> void:
	_state.execute(SetForTradeCommand.new(resource, not _state.market.is_for_trade(resource)))
	_offer.erase(resource)
	refresh()


## What standing orders did last time.
func _add_report() -> void:
	var market_state := _state.market
	if market_state.report_day == 0:
		return
	content().add_child(HSeparator.new())
	_line("Last orders (day %d)" % market_state.report_day, &"ParchmentHeadingLabel")
	_line(MarketOrders.summary(market_state.report_sold, market_state.report_bought, market_state.report_silver))
	for sentence in market_state.report_short:
		_line(sentence, &"ParchmentMutedLabel")


## The piece of an old map the merchant sometimes has.
func _add_map_piece() -> void:
	if _state.visitors.offer_day != _state.clock.day():
		return
	var numbers := _state.rules.visitors
	content().add_child(HSeparator.new())
	_line("A piece of an old map: you have %d of %d." % [_state.visitors.pieces, numbers.pieces_needed])
	var button := _button("Buy for %d silver" % numbers.piece_silver, func() -> void:
		_state.execute(BuyMapPieceCommand.new())
		refresh())
	button.disabled = not _state.treasury.can_pay(numbers.piece_silver)
	content().add_child(button)


## The trade put together so far, above the goods so it never scrolls out of sight at first.
func _add_deal() -> void:
	content().add_child(HSeparator.new())
	var silver := _market.balance(_state, _given(), _taken())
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
	_add_haggle()
	if not _state.market.last_give.is_empty() or not _state.market.last_take.is_empty():
		content().add_child(_button("Repeat last trade", repeat_last_trade))


func _add_haggle() -> void:
	if not Market.known(_market.def, _state):
		_line("The traders don't know your village yet, so their prices are poor.", &"ParchmentMutedLabel")
	var moved := roundi(Market.haggle_of(_state) * 100.0)
	if moved != 0:
		_line("Haggling: prices are %d%% %s for you today." % [absi(moved), "better" if moved > 0 else "worse"])
	var button := _button("Haggle", haggle)
	button.tooltip_text = _market.haggle_problem(_state)
	button.disabled = not button.tooltip_text.is_empty()
	content().add_child(button)


## One try at better prices.
func haggle() -> void:
	_state.execute(HaggleCommand.new(_market))
	refresh()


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


## "[−] text [+]"; `change` is called with the good and -1 or 1.
func _add_stepper(row: HBoxContainer, text: String, change: Callable, resource: ResourceDef) -> void:
	# Both arguments in one bind: a second bind would put the step before the good.
	row.add_child(_step_button("−", change.bind(resource, -1)))
	var label := _label(text, &"ParchmentLabel")
	label.custom_minimum_size.x = AMOUNT_WIDTH
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	row.add_child(label)
	row.add_child(_step_button("+", change.bind(resource, 1)))


func _step_button(text: String, pressed_call: Callable) -> Button:
	var button := _button(text, pressed_call)
	button.custom_minimum_size = Vector2(STEP_BUTTON_SIZE, STEP_BUTTON_SIZE)
	return button


func _button(text: String, pressed_call: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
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

class_name BuildingStorageRows
extends RefCounted
## The building panel's storage rows, tick boxes and "stop making at" limits.

var _panel: BuildingPanel


func _init(owner: BuildingPanel) -> void:
	_panel = owner


## "Stop making at (whole village)" with a row and − / + for each good made here.
func add_limits() -> void:
	var made := WorkOrders.goods_made(_panel._building)
	if made.is_empty():
		return
	_panel._add_heading("Stop making at (whole village)")
	for resource in made:
		var row := HBoxContainer.new()
		var text := _panel._label(limit_line(resource), "CardNameLabel")
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(text)
		var limit := _panel._state.orders.limit_of(resource)
		var step := _panel._state.rules.production_limit_step
		var down := _limit_button("LimitDown_" + String(resource.id), "-", resource, maxi(limit - step, 0))
		down.disabled = limit <= 0
		row.add_child(down)
		row.add_child(_limit_button("LimitUp_" + String(resource.id), "+", resource, limit + step))
		_panel._body.add_child(row)


func _limit_button(node_name: String, text: String, resource: ResourceDef, new_limit: int) -> Button:
	var item := Button.new()
	item.name = node_name
	item.text = text
	item.custom_minimum_size = Vector2(44, 0)
	item.pressed.connect(func() -> void: _panel._state.execute(SetProductionLimitCommand.new(resource, new_limit)))
	return item


## "Plank: 40" or "Plank: no limit".
func limit_line(resource: ResourceDef) -> String:
	var limit := _panel._state.orders.limit_of(resource)
	return "%s: %s" % [resource.display_name, str(limit) if limit > 0 else "no limit"]


## A storehouse gets a tick box per good: ticked = it accepts that good.
func add_storage() -> void:
	for resource in _shown_goods():
		add_amount(_storage_line(resource), _panel._building.storage.get_amount(resource), _panel._building.storage.capacity_of(resource),
				resource if _panel._building.is_warehouse() else null)


## "Tick all" and "Untick all" above the list of a storehouse.
func add_tick_all() -> void:
	var row := HBoxContainer.new()
	for accept: bool in [true, false]:
		var item := Button.new()
		item.name = "TickAll" if accept else "UntickAll"
		item.text = "Tick all" if accept else "Untick all"
		item.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		item.pressed.connect(_accept_all.bind(accept))
		row.add_child(item)
	_panel._body.add_child(row)


## The tick box of a good, with the storage line as its text.
func _tick_box(line: String, resource: ResourceDef) -> CheckBox:
	var box := CheckBox.new()
	box.name = "Accept_%s" % resource.id
	box.theme_type_variation = &"StorageCheck"
	box.text = line
	box.button_pressed = _panel._building.storage.accepts(resource)
	box.tooltip_text = "Ticked: this storehouse accepts %s" % resource.display_name.to_lower()
	box.toggled.connect(_set_accepted.bind(resource))
	return box


## A line like "14 / 20 wood" with its bar.
func add_amount(line: String, amount: int, maximum: int, tickable: ResourceDef = null) -> void:
	_panel._storage_texts.append(line)
	if tickable == null:
		_panel._body.add_child(_panel._label(line, "CardNameLabel"))
	else:
		_panel._body.add_child(_tick_box(line, tickable))
	var bar := ProgressBar.new()
	bar.theme_type_variation = &"StorageBar"
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 6)
	bar.max_value = maximum
	bar.value = amount
	_panel._storage_bars.append(bar)
	_panel._body.add_child(bar)


## "14 / 20 wood" for every resource this building can hold.
func storage_lines() -> PackedStringArray:
	var lines: PackedStringArray = []
	for resource in _shown_goods():
		lines.append(_storage_line(resource))
	return lines


## The goods to list. A workshop with a choice of things to make would have dozens of empty
## rows, so it lists what is inside, what its recipe uses and what it is making.
func _shown_goods() -> Array[ResourceDef]:
	var building := _panel._building
	var goods := QualityGoods.with_variants(building.type.storage.keys())
	if building.type.other_recipes.is_empty():
		return goods
	var used: Array[ResourceDef] = []
	for input: ResourceDef in building.recipe().inputs:
		used.append(input)
		used.append_array(input.substitutes)
	return goods.filter(func(good: ResourceDef) -> bool:
		return building.storage.get_amount(good) > 0 or good in used or good == building.output())


func _storage_line(resource: ResourceDef) -> String:
	return "%d / %d %s" % [_panel._building.storage.get_amount(resource), _panel._building.storage.capacity_of(resource), resource.display_name.to_lower()]


func _set_accepted(accept: bool, resource: ResourceDef) -> void:
	_panel._state.execute(SetStorehouseGoodsCommand.new(_panel._building.grid_position, [resource], accept))
	_panel._request_refresh()


func _accept_all(accept: bool) -> void:
	var goods: Array[ResourceDef] = []
	goods = QualityGoods.with_variants(_panel._building.type.storage.keys())
	_panel._state.execute(SetStorehouseGoodsCommand.new(_panel._building.grid_position, goods, accept))
	_panel._request_refresh()

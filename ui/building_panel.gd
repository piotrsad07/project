class_name BuildingPanel
extends PanelContainer
## The building panel on the right (docs/ui_spec.md, piece 8): the building's name and what it is,
## its workers (or residents for a house) with Unassign / Auto-assign / Pick worker, its storage with a bar per
## resource, and buttons for the work area, fields, Move and Demolish. A construction site (or
## a running upgrade or move) shows its materials, with Build this first and Pause; a plan has Start building.
## A workplace has Pause work, a − / + row for its open places, "Copy to others of this type",
## and a "stop at" limit row for each good it makes. A site has a − / + row for its builders.
## Only shows the game; changes go through commands. Texts refresh twice a second while open and
## at once when workers, the status or the building list change. The rows are only rebuilt when
## their content changed, so nothing flickers. Styles come from the theme by name.

## The close button was pressed.
signal close_requested
## A worker's or resident's name was clicked.
signal worker_clicked(worker: Worker)
## The link to the weakest link of a shortage was pressed: show that building.
signal cause_clicked(building: PlacedBuilding)
## An arrow by the title was pressed (-1 previous, 1 next).
signal step_requested(step: int)
## "Set work area" was pressed (main.gd starts the work area tool).
@warning_ignore("unused_signal")  # used by the helper file
signal work_area_requested
## "Add field" was pressed.
@warning_ignore("unused_signal")  # used by the helper file
signal add_field_requested
## "Remove field" was pressed.
@warning_ignore("unused_signal")  # used by the helper file
signal remove_field_requested
## "Move" was pressed (main.gd starts choosing the new spot).
@warning_ignore("unused_signal")  # used by the helper file
signal move_requested
## The building was demolished through the panel; `message` says what it refunded.
signal demolished(message: String)
## Something the player should read (a move left a child behind).
signal notice(message: String)

## Gap kept below the panel.
const SCREEN_MARGIN := 18.0
## The upgrade button gets a row of its own, this wide.
const UPGRADE_BUTTON_WIDTH := 390.0

## Seconds between refreshes while the panel is open.
@export var refresh_interval: float = 0.5

## Set by Main. Without it Demolish never asks.
var confirm_dialog: ConfirmDialog

var _state: GameState
var _system: WorkerSystem
var _building: PlacedBuilding
var _since_refresh := 0.0
var _refresh_queued := false
## What the rows were built from; the rows are rebuilt only when this changes.
var _signature := ""
## Workers whose state_changed we listen to.
var _watched: Array[Worker] = []

var _title: Label
var _subtitle: Label
## Harvest or fruit lines of a farm or orchard.
var _field_line: Label
var _made_line: Label
var _body: VBoxContainer
## Holds the rows, so a long list scrolls instead of leaving the screen.
var _scroll: ScrollContainer
## Set by Main; with it a house shows what fuel it burns in winter.
var warmth: WarmthSystem
## Set by Main; with it a building that waits for goods says why (WeakestLink).
var links: WeakestLink
var _why: WeakestLink.Finding
## "In the work area: 34 trees" (WorkAreaCount), "" when there is nothing to tell.
var _left_text := ""
var _buttons: HFlowContainer
## Kept while building the rows, for tests.
var _headings: Array[String] = []
var _worker_rows: Array[String] = []
var _storage_texts: Array[String] = []
var _storage_bars: Array[ProgressBar] = []
var _unassign_buttons: Array[Button] = []
var _name_links: Array[LinkButton] = []
var _picker: WorkerPicker
var _resident_picker: ResidentPicker


## The parts of the panel that have their own files.
var actions := BuildingButtons.new(self)
var storage_rows := BuildingStorageRows.new(self)


func _init() -> void:
	custom_minimum_size = Vector2(420, 0)
	visible = false
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	add_child(column)
	column.add_child(_make_header())
	_body = VBoxContainer.new()
	_body.add_theme_constant_override("separation", 6)
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_body)
	column.add_child(_scroll)
	_buttons = HFlowContainer.new()
	_buttons.add_theme_constant_override("h_separation", 8)
	_buttons.add_theme_constant_override("v_separation", 8)
	column.add_child(_buttons)


## Gives the panel the game to read from. Call once before show_building.
func setup(state: GameState, system: WorkerSystem) -> void:
	_state = state
	_system = system
	state.worker_assignment_changed.connect(_request_refresh.unbind(2))
	state.building_removed.connect(_on_building_removed)
	state.building_placed.connect(_on_building_placed)
	state.construction_finished.connect(_on_construction_finished)
	state.site_orders_changed.connect(_on_site_orders_changed)
	state.work_orders_changed.connect(func() -> void: _reshow.call_deferred())
	state.building_moved.connect(func(building: PlacedBuilding, _old_cells: Array[Vector2i]) -> void:
		if building == _building:
			_reshow.call_deferred())
	state.research.completed.connect(func(_done: ResearchDef) -> void: actions.update_upgrade_button())


## Shows this building (null hides the panel, like close).
func show_building(building: PlacedBuilding) -> void:
	_release()
	_building = building
	visible = building != null
	if building == null:
		return
	building.status_changed.connect(_request_refresh)
	_signature = ""
	actions.build_buttons()
	refresh()


func close() -> void:
	show_building(null)


## The building shown, or null.
func shown_building() -> PlacedBuilding:
	return _building


## Updates the texts, and rebuilds the rows if their content changed.
func refresh() -> void:
	_refresh_queued = false
	if _building == null:
		return
	_since_refresh = 0.0
	_title.text = _building.display_name
	_subtitle.text = _subtitle_text()
	var lines := FieldForecast.lines(_state, _building)
	var made := ProducedGoods.this_season(_building, _state.clock)
	var makes := _building.type.herd != null or (_building.type.output != null and _building.type.worker_slots > 0)
	_field_line.text = "\n".join(lines)
	_field_line.visible = _field_line.text != ""
	_made_line.text = "This season: %s" % ProducedGoods.text(made)
	_made_line.visible = not _building.is_under_construction() and (makes or not made.is_empty())
	actions.update_upgrade_button()
	actions.update_start_button()
	actions.update_hunt_button()
	actions.update_bell_button()
	actions.update_move_button()
	var workers := _state.assigned_workers(_building)
	var residents := _residents()
	var everyone: Array[Worker] = []
	everyone.append_array(workers)
	everyone.append_array(residents)
	_watch(everyone)
	_left_text = "" if _building.is_under_construction() \
			else WorkAreaCount.for_building(_building, _system.workplaces)
	_why = links.for_building(_building) if links != null else null
	var signature := _signature_of(workers, residents)
	# Not while the list of workers is open: rebuilding the rows would close it.
	var picking := (is_instance_valid(_picker) and _picker.get_popup().visible) \
			or (is_instance_valid(_resident_picker) and _resident_picker.get_popup().visible)
	if signature != _signature and not picking:
		_signature = signature
		_rebuild_body(workers, residents)
		# Rows of buttons know how many lines they need only after they have been laid out.
		if is_inside_tree() and not get_tree().process_frame.is_connected(_fit_height):
			get_tree().process_frame.connect(_fit_height, CONNECT_ONE_SHOT)
	_fit_height()


func name_text() -> String:
	return _title.text


func subtitle_text() -> String:
	return _subtitle.text


## The harvest or fruit lines ("" if none). Used by tests.
func field_text() -> String:
	return _field_line.text


## The section headings, e.g. "Workers 1 of 2". Used by tests.
func heading_texts() -> Array[String]:
	return _headings


## "Aldric|Chopping" for each worker or resident row. Used by tests.
func worker_row_texts() -> Array[String]:
	return _worker_rows


## The line about what is left to harvest ("" if none). Used by tests.
func left_text() -> String:
	return _left_text


## "14 / 20 wood" for each stored resource. Used by tests.
func storage_texts() -> Array[String]:
	return _storage_texts


func storage_bars() -> Array[ProgressBar]:
	return _storage_bars


func name_links() -> Array[LinkButton]:
	return _name_links


func unassign_buttons() -> Array[Button]:
	return _unassign_buttons


## The buttons of the button bar, then the named row buttons that exist, for the right-click menu.
func action_buttons(row_names: Array[String]) -> Array[Button]:
	var result: Array[Button] = []
	for child in _buttons.get_children():
		result.append(child as Button)
	for row_name in row_names:
		var item := button(row_name)
		if item != null:
			result.append(item)
	return result


## A button of the panel by its node name: Close, AutoAssign, WorkArea, AddField, RemoveField,
## Upgrade, BuildFirst, Pause, PauseWork, PlacesDown, PlacesUp, CopySettings, BuildersDown,
## BuildersUp, LimitDown_<good id>, LimitUp_<good id>, Crop, Start, Bell,
## Move, CancelMove, Demolish, TickAll, UntickAll, Accept_<resource id> (null if there is none).
## Used by tests.
func button(button_name: String) -> Button:
	return find_child(button_name, true, false) as Button


func _process(delta: float) -> void:
	if not visible:
		return
	_since_refresh += delta
	if _since_refresh >= refresh_interval:
		refresh()


# ---------- building the panel ----------

## Gives the rows as much height as they need, up to the bottom of the screen; the header and the
## buttons stay in view. reset_size shrinks the panel again after a shorter building.
## Height kept free under the panel (the minimap).
var reserved_bottom := 0.0


func _fit_height() -> void:
	if not is_inside_tree():
		return
	var rest := get_combined_minimum_size().y - _scroll.custom_minimum_size.y
	var room := get_viewport_rect().size.y - global_position.y - maxf(SCREEN_MARGIN, reserved_bottom) - rest
	_scroll.custom_minimum_size.y = clampf(_body.get_combined_minimum_size().y, 0.0, maxf(room, 0.0))
	reset_size()

func _make_header() -> Control:
	var row := HBoxContainer.new()
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title = _label("", "TitleLabel")
	info.add_child(_title)
	_subtitle = _label("", "MutedLabel")
	info.add_child(_subtitle)
	_field_line = _label("", "MutedLabel")
	_field_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_child(_field_line)
	_made_line = _label("", "MutedLabel")
	_made_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_child(_made_line)
	row.add_child(info)
	row.add_child(_step_button("Previous", "<", -1))
	row.add_child(_step_button("Next", ">", 1))
	var close_button := Button.new()
	close_button.name = "Close"
	close_button.text = "X"
	close_button.tooltip_text = "Close (Esc)"
	close_button.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	close_button.pressed.connect(func() -> void: close_requested.emit())
	row.add_child(close_button)
	return row


func _step_button(node_name: String, text: String, step: int) -> Button:
	var item := Button.new()
	item.name = node_name
	item.text = text
	item.tooltip_text = "%s building" % node_name
	item.custom_minimum_size = Vector2(32, 0)
	item.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	item.pressed.connect(func() -> void: step_requested.emit(step))
	return item


## "Woodcutter, No trees, work area 8 tiles": the type, what is wrong, and the work area.
func _subtitle_text() -> String:
	if _building.is_under_construction():
		if _building.move_of != null:
			return "New spot of %s" % _building.move_of.display_name + _orders_text(_building)
		return "Construction site" + _orders_text(_building)
	var text := _building.type.display_name
	if _building.status != "":
		text += ", " + _building.status
	if _building.needs_repair():
		text += ", Damaged"
	if _building.type.work_radius > 0:
		text += ", work area %d tiles" % _building.type.work_radius
	if _building.type.field_help_radius > 0:
		text += ", helps fields within %d tiles" % _building.type.field_help_radius
	if _building.type.grazing_capacity > 0:
		text += ", feeds %d animals from pens within %d tiles" % [_building.type.grazing_capacity,
				_building.type.graze_radius]
	if _building.upgrade_site != null:
		text += ", upgrading" + _orders_text(_building.upgrade_site)
	if _building.move_site != null:
		text += ", moving" + _orders_text(_building.move_site)
	return text


## ", paused" or ", built first" for a site, "" otherwise.
func _orders_text(site: PlacedBuilding) -> String:
	if site.is_planned():
		return ", planned"
	if site.construction.paused:
		return ", paused"
	return ", built first" if site.construction.build_first else ""


## The site the panel's site buttons act on: this building, its upgrade or its move (null if
## none).
func _shown_site() -> PlacedBuilding:
	if _building.is_under_construction():
		return _building
	return _building.upgrade_site if _building.upgrade_site != null else _building.move_site


func _signature_of(workers: Array[Worker], residents: Array[Worker]) -> String:
	var parts: PackedStringArray = [str(_state.free_slots(_building)), _left_text,
			str(_building.worker_places()), str(_copy_targets_exist()),
			str(_can_copy()), str(_building.making.id) if _building.making != null else ""]
	if _why != null:
		parts.append(_why.text())
	if _building.type.holds_prisoners > 0:
		for i in _state.bandits.prisoners.size():
			parts.append("%s %s" % [_prisoner_line(_state.bandits.prisoners[i]), _system.camps.can_recruit(i)])
	if _building.type.is_great_hall:
		parts.append(str(_state.saga.trophies.size()))
	for entry in _past_entries():
		parts.append(_past_line(entry, _system.worker_by_id(entry["id"])))
	var site := _shown_site()
	if site != null:
		parts.append(str(site.builder_limit()))
	for worker in workers + residents:
		parts.append("%s|%s" % [worker.display_name, WorkerText.state_text(worker)])
	if _building.is_under_construction():
		parts.append_array(_site_lines(_building.construction))
	else:
		parts.append_array(storage_rows.storage_lines())
		for resource in _building.storage.refused():
			parts.append("off:%s" % resource.id)
		if _building.upgrade_site != null:
			parts.append_array(_site_lines(_building.upgrade_site.construction))
		if _building.move_site != null:
			parts.append_array(_site_lines(_building.move_site.construction))
	if _building.herd != null:
		parts.append(_herd_line())
	for resource in WorkOrders.goods_made(_building):
		parts.append(storage_rows.limit_line(resource))
	return "\n".join(parts)


## The captured bandits, each with Recruit (once talked round) and Release.
func _add_prisoners() -> void:
	var prisoners := _state.bandits.prisoners
	_add_heading("Prisoners %d of %d" % [prisoners.size(), _system.camps.capacity()])
	for i in prisoners.size():
		var row := HBoxContainer.new()
		var text := _label(_prisoner_line(prisoners[i]), "CardNameLabel")
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(text)
		var recruit := Button.new()
		recruit.name = "Recruit%d" % i
		recruit.text = "Recruit"
		recruit.disabled = not _system.camps.can_recruit(i)
		recruit.tooltip_text = "Needs a finished talk (a guard) and a free bed"
		recruit.pressed.connect(_answer_prisoner.bind(RecruitPrisonerCommand.new(_system, i)))
		row.add_child(recruit)
		var release := Button.new()
		release.name = "Release%d" % i
		release.text = "Release"
		release.pressed.connect(_answer_prisoner.bind(ReleasePrisonerCommand.new(_system, i)))
		row.add_child(release)
		_body.add_child(row)


func _prisoner_line(prisoner: Dictionary) -> String:
	return "%s, talked round %d%%" % [prisoner["name"], roundi(prisoner["willing"] * 100.0)]


func _answer_prisoner(command: Command) -> void:
	_state.execute(command)
	_reshow.call_deferred()


## "Make": one icon for each thing the workshop can turn out, the chosen one pressed in,
## with its name and cost written under them.
func _add_make_choice() -> void:
	_add_heading("Make")
	var grid := GridContainer.new()
	grid.name = "MakeChoice"
	grid.columns = 5
	var cell := _building.grid_position
	for good in _building.type.outputs():
		var item := Button.new()
		item.name = "Make_%s" % good.id
		item.icon = good.icon
		item.expand_icon = true
		item.custom_minimum_size = Vector2(46, 46)
		item.toggle_mode = true
		item.button_pressed = good == _building.output()
		item.focus_mode = Control.FOCUS_NONE
		item.tooltip_text = _recipe_text(good)
		item.pressed.connect(func() -> void:
			item.button_pressed = true
			_state.execute(SetMakingCommand.new(cell, good)))
		grid.add_child(item)
	_body.add_child(grid)
	var chosen := _label(_recipe_text(_building.output()), "MutedLabel")
	chosen.name = "MakeCost"
	chosen.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body.add_child(chosen)


## "Spear: 2 wood, 1 stone".
func _recipe_text(good: ResourceDef) -> String:
	var recipe := _building.type.production
	for other in _building.type.other_recipes:
		if other.output == good:
			recipe = other
	return "%s: %s" % [good.display_name, StockpileService.describe(recipe.inputs)]


## "No flour: Mill has no workers"; a link to that building when it is another one.
func _add_why() -> void:
	if _why == null:
		return
	var target := _why.building
	if target == null or target == _building:
		var line := _label(_why.text(), "CardNameLabel")
		line.name = "Why"
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_body.add_child(line)
		return
	var link := LinkButton.new()
	link.name = "Why"
	link.text = _why.text()
	link.theme_type_variation = &"NameLink"
	link.tooltip_text = "Show %s" % target.display_name
	link.focus_mode = Control.FOCUS_NONE
	link.pressed.connect(func() -> void: cause_clicked.emit(target))
	_body.add_child(link)


func _rebuild_body(workers: Array[Worker], residents: Array[Worker]) -> void:
	_clear(_body)
	_headings.clear()
	_worker_rows.clear()
	_storage_texts.clear()
	_storage_bars.clear()
	_unassign_buttons.clear()
	_name_links.clear()
	_add_why()
	if _building.is_under_construction():
		_add_site(_building, "Will need" if _building.is_planned() else "Materials")
		return
	var type := _building.type
	if _left_text != "":
		_body.add_child(_label(_left_text, "CardNameLabel"))
	if type.worker_slots > 0:
		_add_heading("Workers %d of %d" % [workers.size(), _building.worker_places()])
		for worker in workers:
			_add_worker_row(worker, true)
		if _state.free_slots(_building) > 0:
			_add_auto_assign()
		_add_places()
		if not type.other_recipes.is_empty():
			_add_make_choice()
		storage_rows.add_limits()
	if type.holds_prisoners > 0:
		_add_prisoners()
	if type.is_great_hall and not _state.saga.trophies.is_empty():
		_add_heading("Trophies %d" % _state.saga.trophies.size())
		for trophy in _state.saga.trophies.slice(-6):
			var line := _label(trophy, "MutedLabel")
			line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			_body.add_child(line)
	if type.is_house():
		_add_heading("Residents %d of %d" % [residents.size(), type.beds()])
		for worker in residents:
			_add_worker_row(worker, false)
		_add_resident_picker()
		_add_past()
		if warmth != null and type.heat_per_day > 0:
			_body.add_child(_label("Winter fuel: %s a day" % warmth.fuel_text(type), "MutedLabel"))
	if type.burns and _system.fire.def() != null:
		_body.add_child(_label(_fire_text(), "MutedLabel"))
	if _building.herd != null:
		_add_heading(_herd_line())
	if not type.storage.is_empty():
		_add_heading("Storage")
		if _building.is_warehouse():
			storage_rows.add_tick_all()
		storage_rows.add_storage()
	if _building.upgrade_site != null:
		_add_site(_building.upgrade_site, "Upgrade materials")
	if _building.move_site != null:
		_add_site(_building.move_site, "Move materials")


## The materials of a site with a bar each, how far the building work is and how many builders
## may come.
func _add_site(building: PlacedBuilding, heading: String) -> void:
	var site := building.construction
	_add_heading(heading)
	var cost := site.cost()
	for resource in cost:
		storage_rows.add_amount(_material_line(site, resource), site.materials.get_amount(resource), cost[resource])
	_body.add_child(_label(_work_line(site), "MutedLabel"))
	var builders := building.builder_limit()
	var most := maxi(_state.rules.max_builders_per_site, building.type.max_builders)
	_add_stepper("Builders", "Builders: %d" % builders, builders, 1, most,
			func(count: int) -> void: _state.execute(SetSiteBuildersCommand.new(building.grid_position, count)))


func _site_lines(site: ConstructionSite) -> PackedStringArray:
	var lines: PackedStringArray = []
	for resource in site.cost():
		lines.append(_material_line(site, resource))
	lines.append(_work_line(site))
	return lines


func _material_line(site: ConstructionSite, resource: ResourceDef) -> String:
	return "%d / %d %s" % [site.materials.get_amount(resource), site.cost()[resource], resource.display_name.to_lower()]


func _work_line(site: ConstructionSite) -> String:
	return "Building work %d%%" % floori(site.build_ratio() * 100.0)


func _fire_text() -> String:
	var distance := _system.fire.water_distance(_building)
	if distance < 0.0:
		return "Can burn. No water nearby!"
	return "Can burn. Water %d tiles away" % roundi(distance)


func _add_heading(text: String) -> void:
	_headings.append(text)
	_body.add_child(_label(text, "MutedLabel"))


func _add_worker_row(worker: Worker, with_unassign: bool) -> void:
	var row := HBoxContainer.new()
	var worker_name := LinkButton.new()
	worker_name.text = worker.display_name
	worker_name.theme_type_variation = &"NameLink"
	worker_name.tooltip_text = "Click to go there"
	worker_name.size_flags_horizontal = Control.SIZE_EXPAND   # only the name itself is clickable
	worker_name.pressed.connect(func() -> void: worker_clicked.emit(worker))
	_name_links.append(worker_name)
	row.add_child(worker_name)
	row.add_child(_label(WorkerText.state_text(worker), "DetailNoteGoodLabel"))
	if with_unassign:
		var unassign := Button.new()
		unassign.text = "Unassign"
		unassign.pressed.connect(_unassign.bind(worker))
		row.add_child(unassign)
		_unassign_buttons.append(unassign)
	_worker_rows.append("%s|%s" % [worker.display_name, WorkerText.state_text(worker)])
	_body.add_child(row)


func _add_auto_assign() -> void:
	var item := Button.new()
	item.name = "AutoAssign"
	item.text = "Auto-assign"
	item.pressed.connect(_auto_assign)
	_body.add_child(item)
	_picker = WorkerPicker.new(_state, _system, _building)
	_body.add_child(_picker)


## A house's "Move someone in..." drop-down.
## "Who has lived here": those born in the house and those who are gone from it.
func _add_past() -> void:
	var lines := _past_entries()
	if lines.is_empty():
		return
	_add_heading("Who has lived here")
	for entry in lines:
		var worker := _system.worker_by_id(entry["id"])
		var text := _past_line(entry, worker)
		if worker == null:
			var label := _label(text, "CardNameLabel")
			label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			_body.add_child(label)
			continue
		var link := LinkButton.new()
		link.text = text
		link.theme_type_variation = &"NameLink"
		link.tooltip_text = "Click to go there"
		link.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		link.pressed.connect(func() -> void: worker_clicked.emit(worker))
		_body.add_child(link)


func _past_entries() -> Array:
	return _building.past.filter(func(entry: Dictionary) -> bool: return entry["born"] or entry["end"] != "")


func _past_line(entry: Dictionary, worker: Worker) -> String:
	var called: String = worker.display_name if worker != null else _system.family.full_name(entry["id"])
	var parts: PackedStringArray = [called if not called.is_empty() else entry["name"]]
	if entry["born"]:
		parts.append("born here on day %d" % entry["from"])
	match entry["end"]:
		HouseMemory.MOVED:
			parts.append("moved out on day %d" % entry["to"])
		HouseMemory.DIED:
			parts.append("died on day %d" % entry["to"])
		HouseMemory.LEFT:
			parts.append("left to seek their fortune on day %d" % entry["to"])
	return ", ".join(parts)


func _add_resident_picker() -> void:
	_resident_picker = ResidentPicker.new(_state, _system, _building)
	_resident_picker.name = "MoveIn"
	_resident_picker.notice.connect(notice.emit)
	_body.add_child(_resident_picker)


## The drop-down of workers by skill (null when there is no free slot). Used by tests.
func picker() -> WorkerPicker:
	return _picker if is_instance_valid(_picker) and not _picker.is_queued_for_deletion() else null


## "Open places: 2 of 3" with − / +, and "Copy to others of this type" when there are others.
func _add_places() -> void:
	var places := _building.worker_places()
	var slots := _building.type.worker_slots
	var cell := _building.grid_position
	_add_stepper("Places", "Open places: %d of %d" % [places, slots], places, 0, slots,
			func(count: int) -> void: _state.execute(SetWorkerPlacesCommand.new(cell, count)))
	if _copy_targets_exist():
		var copy := Button.new()
		copy.name = "CopySettings"
		copy.text = "Copy to others of this type"
		copy.tooltip_text = "Gives them the same open places and the same pause.\n" \
				+ "A settler whose place closes becomes a free helper."
		copy.disabled = not _can_copy()
		if copy.disabled:
			copy.tooltip_text = "The others are already set like this"
		copy.pressed.connect(_copy_settings)
		_body.add_child(copy)


func _copy_targets_exist() -> bool:
	return not _building.is_under_construction() \
			and not CopyWorkplaceSettingsCommand.others(_state, _building).is_empty()


func _can_copy() -> bool:
	return CopyWorkplaceSettingsCommand.new(_building.grid_position).is_valid(_state)


## A line with − and + (buttons `<name>Down` and `<name>Up`); `on_change` gets the new value.
func _add_stepper(node_name: String, line: String, value: int, lowest: int, highest: int,
		on_change: Callable) -> void:
	var row := HBoxContainer.new()
	var text := _label(line, "CardNameLabel")
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(text)
	for step: int in [-1, 1]:
		var item := Button.new()
		item.name = node_name + ("Down" if step < 0 else "Up")
		item.text = "-" if step < 0 else "+"
		item.custom_minimum_size = Vector2(44, 0)
		item.disabled = value + step < lowest or value + step > highest
		item.pressed.connect(on_change.bind(value + step))
		row.add_child(item)
	_body.add_child(row)


## "Chickens 3 of 6".
func _herd_line() -> String:
	var herd := _building.herd
	return "%s %d of %d" % [herd.type.display_name, herd.count, herd.type.max_count]


## The workers that live here (only for a house).
func _residents() -> Array[Worker]:
	var result: Array[Worker] = []
	if not _building.type.is_house():
		return result
	for worker in _system.workers:
		if worker.home == _building:
			result.append(worker)
	return result


# ---------- actions and signals ----------

func _auto_assign() -> void:
	var worker := _system.best_free_worker(_building)
	if worker != null:
		_state.execute(AssignWorkerCommand.new(worker, _building))
	else:
		notice.emit("No free settler can take this place")


func _copy_settings() -> void:
	var command := CopyWorkplaceSettingsCommand.new(_building.grid_position)
	if _state.execute(command) and command.left > 0:
		notice.emit("1 settler left their job" if command.left == 1
				else "%d settlers left their jobs" % command.left)


func _unassign(worker: Worker) -> void:
	_state.execute(UnassignWorkerCommand.new(worker))


## The buttons' texts change (deferred: one of them is being pressed).
func _on_site_orders_changed(site: PlacedBuilding) -> void:
	if _building != null and (site == _building or site == _building.upgrade_site
			or site == _building.move_site):
		_reshow.call_deferred()


## An upgrade or move of the shown building started: the buttons change.
func _on_building_placed(building: PlacedBuilding) -> void:
	if _building != null and (building.upgrade_of == _building or building.move_of == _building):
		_reshow.call_deferred()


## The shown building became its next tier: new type, so new buttons and rows.
func _on_construction_finished(building: PlacedBuilding, _site: ConstructionSite) -> void:
	if building == _building:
		_reshow.call_deferred()


func _reshow() -> void:
	if _building != null:
		show_building(_building)


## The Delete key (demolish_selected) is the Demolish button of the shown building. It does
## nothing while the player types or a question is open.
func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree() or _building == null or not event.is_action_pressed("demolish_selected", false, true):
		return
	var focused := get_viewport().gui_get_focus_owner()
	if focused is LineEdit or focused is TextEdit or (confirm_dialog != null and confirm_dialog.visible):
		return
	get_viewport().set_input_as_handled()
	_demolish()


## Asks first if the building has people, goods or animals (see DemolishWarning).
func _demolish() -> void:
	var building := _building
	if building.is_burning():
		notice.emit("It is on fire")
		return
	var question := ""
	if confirm_dialog != null:
		question = DemolishWarning.question(_state, building, _system.workers_of(building))
	if question.is_empty():
		_demolish_building(building)
	else:
		confirm_dialog.ask(question, _demolish_building.bind(building))


## The building may have burned down while the question was open.
func _demolish_building(building: PlacedBuilding) -> void:
	if not _state.buildings.has(building):
		return
	var was_site := building.is_under_construction()
	var command := DemolishBuildingCommand.new(building.grid_position)
	if _state.execute(command):
		if _building == building:
			close()
		demolished.emit(DemolishTool.demolish_message(building, was_site, command))


func _on_building_removed(building: PlacedBuilding) -> void:
	if building == _building:
		close()
	elif _building != null and building.move_of == _building:
		_reshow.call_deferred()   # the move was cancelled or has arrived


## Refreshes at the end of the frame, so several changes cause one refresh (and a button is never
## freed while its own `pressed` signal is still running).
func _request_refresh() -> void:
	if _building == null or _refresh_queued:
		return
	_refresh_queued = true
	refresh.call_deferred()


## Listens to exactly these workers' state changes.
func _watch(workers: Array[Worker]) -> void:
	for worker in _watched:
		if not workers.has(worker) and worker.state_changed.is_connected(_request_refresh):
			worker.state_changed.disconnect(_request_refresh)
	for worker in workers:
		if not worker.state_changed.is_connected(_request_refresh):
			worker.state_changed.connect(_request_refresh)
	_watched = workers.duplicate()


## Stops listening to the building and its workers.
func _release() -> void:
	if _building != null and _building.status_changed.is_connected(_request_refresh):
		_building.status_changed.disconnect(_request_refresh)
	_watch([] as Array[Worker])
	_picker = null
	_building = null


func _clear(container: Control) -> void:
	for child in container.get_children():
		container.remove_child(child)
		child.queue_free()


func _label(text: String, style: StringName) -> Label:
	var label := Label.new()
	label.text = text
	label.theme_type_variation = style
	return label

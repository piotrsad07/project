class_name BuildingButtons
extends RefCounted
## The building panel's buttons (start, pause, hunt, crop, upgrade, move, demolish) and what they do.

var _panel: BuildingPanel


func _init(owner: BuildingPanel) -> void:
	_panel = owner


func build_buttons() -> void:
	_panel._clear(_panel._buttons)
	var site := _panel._shown_site()
	if site != null and site.is_planned():
		_add_button("Start", "Start building", _start)
		update_start_button()
	elif site != null:
		var first := site.construction.build_first
		_add_button("BuildFirst", "No longer first" if first else "Build this first", _toggle_build_first)
		_add_button("Pause", "Resume" if site.construction.paused else "Pause", _toggle_pause)
	if _panel._building.is_under_construction():
		var cancel_text := "Demolish" if _panel._building.move_of == null else "Cancel move"
		_add_button("Demolish", cancel_text, _panel._demolish).theme_type_variation = &"DangerButton"
		return
	var type := _panel._building.type
	if type.worker_slots > 0:
		_add_button("PauseWork", "Resume work" if _panel._building.work_paused else "Pause work", _toggle_work_pause)
	if type.work_radius > 0:
		_add_button("WorkArea", "Set work area (G)", _panel.work_area_requested.emit)
	if type.max_field_distance > 0:
		_add_button("AddField", "Add field (F)", _panel.add_field_requested.emit)
		_add_button("RemoveField", "Remove field (Shift+F)", _panel.remove_field_requested.emit)
	_add_hunt_button()
	_add_crop_button()
	_add_upgrade_button()
	_add_move_button()
	_add_button("Demolish", "Demolish", _panel._demolish).theme_type_variation = &"DangerButton"


func _add_button(node_name: String, text: String, on_pressed: Callable) -> Button:
	var item := Button.new()
	item.name = node_name
	item.text = text
	item.custom_minimum_size = Vector2(0, 44)
	item.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	item.pressed.connect(on_pressed)
	_panel._buttons.add_child(item)
	return item


## "Crop: Wheat" on a farm; a press goes to the next crop, and after the last one to "Rest".
## In autumn a hunter's lodge can call the hunt, once a year.
func _add_hunt_button() -> void:
	var def := Wilds.def_of(_panel._state)
	var season := _panel._state.clock.season()
	if def == null or not _panel._building.type.hunts or season == null or season.id != def.hunt_season:
		return
	var item := _add_button("AutumnHunt", "Call the autumn hunt", _call_hunt)
	update_hunt_button()
	item.tooltip_text = "Once a year: much meat at once, but less game is left to hunt."


func update_hunt_button() -> void:
	var item := _panel.button("AutumnHunt")
	if item != null:
		item.disabled = not AutumnHuntCommand.new(_panel._building).is_valid(_panel._state)


func _call_hunt() -> void:
	if _panel._state.execute(AutumnHuntCommand.new(_panel._building)):
		build_buttons()


func _add_crop_button() -> void:
	var work := _panel._building.type.work as FarmWork
	if work == null or work.crops.is_empty() or not work.tires_soil():
		return
	var item := _add_button("Crop", "", _switch_crop)
	_update_crop_button(item)


func _update_crop_button(item: Button) -> void:
	var work := _panel._building.type.work as FarmWork
	item.text = "Crop: %s" % ("Rest" if _panel._building.fields_resting else work.crop_for(_panel._building).display_name)
	var next := work.next_choice(_panel._building)
	var does := "rest the fields" if next == null else "sow %s" % next.display_name.to_lower()
	item.tooltip_text = "Click to %s instead. What is planted stays and is harvested.\n" % does \
			+ "The same crop again and again tires the soil."


func _switch_crop() -> void:
	var work := _panel._building.type.work as FarmWork
	if _panel._state.execute(SetCropCommand.new(_panel._building, work.next_choice(_panel._building))):
		_update_crop_button(_panel.button("Crop"))


## "Upgrade to Timber house: 20 plank, 10 cut stone"; only when there is a next tier and no
## upgrade is running. Greyed out, with what is missing, while the goods aren't there.
func _add_upgrade_button() -> void:
	var next := _panel._building.type.upgrade_to
	if next == null or _panel._building.upgrade_site != null:
		return
	var text := "Upgrade to %s: %s" % [next.display_name, StockpileService.describe(next.cost)]
	var item := _add_button("Upgrade", text, _upgrade)
	item.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	item.custom_minimum_size.x = _panel.UPGRADE_BUTTON_WIDTH   # or it wraps letter by letter
	update_upgrade_button()


func update_upgrade_button() -> void:
	if _panel._building == null:
		return
	var item := _panel._buttons.get_node_or_null("Upgrade") as Button
	if item == null:
		return
	var next := _panel._building.type.upgrade_to
	var lock := _panel._state.research.lock_for(next)
	var missing := _panel._state.stockpile.missing(next.cost)
	var dug_out := _panel._state.is_dug_out(_panel._building)
	item.disabled = lock != null or not missing.is_empty() or not dug_out
	var problem := ""
	if lock != null:
		problem = "Research %s first" % lock.display_name
	elif not dug_out:
		problem = "Dig out the work area first"
	elif item.disabled:
		problem = "Needs %s more" % StockpileService.describe(missing)
	item.tooltip_text = next.description if problem == "" else "%s\n%s" % [problem, next.description]


## "Move (X): 9 Wood", or "Cancel move" while one is running. Greyed out, saying why, while
## it can't be done.
func _add_move_button() -> void:
	if _panel._building.move_site != null:
		_add_button("CancelMove", "Cancel move", _cancel_move)
		return
	if _panel._building.type.is_pile:
		return
	var cost := _panel._state.move_cost(_panel._building)
	var price := StockpileService.describe(cost) if not cost.is_empty() else "free"
	_add_button("Move", "Move (X): %s" % price, _panel.move_requested.emit)
	update_move_button()


func update_move_button() -> void:
	var item := _panel._buttons.get_node_or_null("Move") as Button
	if item == null or _panel._building == null or _panel._building.move_site != null:
		return
	var problem := _panel._state.move_problem(_panel._building)
	var missing := _panel._state.stockpile.missing(_panel._state.move_cost(_panel._building))
	if problem == "" and not missing.is_empty():
		problem = "Needs %s more" % StockpileService.describe(missing)
	item.disabled = problem != ""
	item.tooltip_text = problem


## Start building is greyed out, saying why, while it can't be done.
func update_start_button() -> void:
	var item := _panel._buttons.get_node_or_null("Start") as Button
	if item == null or _panel._building == null or not _panel._building.is_planned():
		return
	var problem := _panel._state.start_problem(_panel._building)
	item.disabled = problem != ""
	item.tooltip_text = problem


func _start() -> void:
	_panel._state.execute(StartBuildingCommand.new(_panel._building.grid_position))


func _toggle_build_first() -> void:
	var site := _panel._shown_site()
	_panel._state.execute(BuildFirstCommand.new(_panel._building.grid_position, not site.construction.build_first))


func _toggle_pause() -> void:
	var site := _panel._shown_site()
	_panel._state.execute(PauseSiteCommand.new(_panel._building.grid_position, not site.construction.paused))


func _toggle_work_pause() -> void:
	_panel._state.execute(PauseWorkplaceCommand.new(_panel._building.grid_position, not _panel._building.work_paused))


func _upgrade() -> void:
	_panel._state.execute(UpgradeBuildingCommand.new(_panel._building.grid_position))


## Removes the move site: the building stays, and what was delivered comes back.
func _cancel_move() -> void:
	var site := _panel._building.move_site
	var command := DemolishBuildingCommand.new(site.grid_position)
	if _panel._state.execute(command):
		_panel.demolished.emit(DemolishTool.demolish_message(site, true, command))

class_name MainHud
extends RefCounted
## Main's screen setup: the panels, banners, tags and ground views, and their wiring.

var _main: Main


func _init(owner: Main) -> void:
	_main = owner


## The minimap takes the bottom-right corner; the side panels end above it.
func add_minimap() -> void:
	var settings := ViewSettings.new()
	settings.load_or_default()
	var map := Minimap.new()
	map.name = "Minimap"
	var ui := _main.get_node("UI")
	ui.add_child(map)
	ui.move_child(map, 1)   # like the HUD: above the dimmer (child 0), under the scrolls
	map.blocked = _main.is_scroll_open
	_main.minimap = map
	map.space_changed.connect(_make_room_for_minimap)
	map.setup(_main.game_state, _main.worker_system, _main._map_view, _main._camera_rig, settings)


func _make_room_for_minimap() -> void:
	var room := _main.minimap.taken().y + _main.PINNED_GAP
	_main._building_panel.reserved_bottom = room
	_main._settler_panel.reserved_bottom = room
	if _main._building_panel.visible:
		_main._building_panel._fit_height()
	if _main._settler_panel.visible:
		_main._settler_panel._fit_skills()
	_place_pinned()


## The building panel shows the selected building; its buttons start the same tools as the G, F
## and Shift+F keys.
## The pinned goods move left of the side panel while one is open, so it doesn't cover them.
func _place_pinned() -> void:
	var panel_open := _main._building_panel.visible or _main._settler_panel.visible
	var corner := _main.minimap.taken().x if _main.minimap != null else 0.0
	var right := _main._building_panel.offset_left - _main.PINNED_GAP if panel_open else -_main.PINNED_GAP - corner
	_main._pinned_resources.offset_right = right
	_main._pinned_resources.offset_left = right


func add_building_panel() -> void:
	_main._building_panel.setup(_main.game_state, _main.worker_system)
	_main._building_panel.confirm_dialog = _main.confirm_dialog
	_main._building_panel.notice.connect(_main._message_label.show_message)
	_main._building_panel.warmth = _main.warmth_system
	_main.building_selector.selection_changed.connect(_main._building_panel.show_building)
	_main._building_panel.close_requested.connect(_main.building_selector.deselect)
	_main._building_panel.worker_clicked.connect(_main.jump_to_worker)
	_main._building_panel.step_requested.connect(_main._step_building)
	_main._building_panel.cause_clicked.connect(_main.focus_camera_on_building)
	_main._building_panel.work_area_requested.connect(_main._tools.start_work_area)
	_main._building_panel.move_requested.connect(_main._tools.start_move)
	_main._building_panel.add_field_requested.connect(_main._tools.start_fields.bind(FieldTool.Mode.ADD))
	_main._building_panel.remove_field_requested.connect(_main._tools.start_fields.bind(FieldTool.Mode.REMOVE))
	_main._building_panel.demolished.connect(_main._message_label.show_message)
	for panel: Control in [_main._building_panel, _main._settler_panel]:
		panel.visibility_changed.connect(_place_pinned)


func add_undo_button() -> void:
	_main.undo_button = UndoButton.new()
	_main.get_node("UI").add_child(_main.undo_button)
	_main.get_node("UI").move_child(_main.undo_button, _main._message_label.get_index())
	_main.undo_button.setup(_main.game_state)
	_main.undo_button.message.connect(_main._message_label.show_message)


func add_map_overlay() -> void:
	_main.map_overlay = MapOverlayView.new()
	_main.map_overlay.name = "MapOverlay"
	_main.add_child(_main.map_overlay)
	_main.map_overlay.setup(_main._map_view)
	_main.map_overlay.busy = func() -> bool:
		return _main._tools.is_active() or _main._scrolls.is_open() or _main._pause_menu.is_open()


## The walking map (F3 or the build menu button): walk lengths from the storehouses.
func add_walk_map() -> void:
	_main.walk_map = WalkMapView.new()
	_main.walk_map.name = "WalkMapView"
	_main.add_child(_main.walk_map)
	_main.walk_map.setup(_main.game_state, _main.map_overlay, _main.pathfinding, _main.start_settings.starting_worker_unit,
			_main.game_clock_def.seconds_per_game_hour)
	_main.walk_map.blocked = func() -> bool:
		return _main._scrolls.is_open() or _main._pause_menu.is_open()
	_main._build_panel.walk_map_requested.connect(_main.walk_map.toggle)
	_main.map_overlay.view_changed.connect(func(id: StringName) -> void:
		_main._build_panel.set_walk_map_pressed(id == WalkMapView.VIEW_ID))


func add_road_offer() -> void:
	_main.road_offer = RoadOfferView.new()
	_main.road_offer.name = "RoadOffer"
	_main.add_child(_main.road_offer)
	_main.road_offer.setup(_main.game_state, _main._map_view)
	_main.road_offer.message.connect(_main._message_label.show_message)
	_main.road_offer.blocked = func() -> bool:
		return _main._scrolls.is_open() or _main._pause_menu.is_open()


func add_soil_view() -> void:
	_main.soil_view = SoilView.new()
	_main.soil_view.name = "SoilView"
	_main.add_child(_main.soil_view)
	_main.soil_view.setup(_main.game_state, _main.map_overlay)
	_main.soil_view.busy = func() -> bool:
		return _main._scrolls.is_open() or _main._pause_menu.is_open()
	_main._build_panel.soil_view_requested.connect(_main.soil_view.toggle)
	_main.map_overlay.view_changed.connect(func(id: StringName) -> void:
		_main._build_panel.set_soil_view_pressed(id == SoilView.VIEW_ID))


## The market scroll, and the Trade banner that stays greyed out until there is a market.
func add_market() -> void:
	_main.market = Market.new(_main.game_state.rules.market, _main.hunger_def, _main.resource_catalog, _main.worker_system)
	_main.market_panel = (load("res://ui/MarketPanel.tscn") as PackedScene).instantiate() as MarketPanel
	_main.get_node("UI").add_child(_main.market_panel)
	_main.get_node("UI").move_child(_main.market_panel, _main._pause_menu.get_index())
	_main.market_panel.setup(_main.game_state, _main.market, _main.resource_catalog)
	_follow_panel(&"trade", _main.market_panel)
	_main.game_state.building_removed.connect(func(_building: PlacedBuilding) -> void: update_market_lock())
	_main.game_state.building_placed.connect(func(_building: PlacedBuilding) -> void: update_market_lock())
	_main.game_state.construction_finished.connect(func(_building: PlacedBuilding, _site: ConstructionSite) -> void: update_market_lock())
	_main.game_state.ranks.changed.connect(update_market_lock)
	_main.hud_banners.banner(&"trade").mouse_entered.connect(update_market_lock)   # counts as of now
	update_market_lock()


func update_market_lock() -> void:
	var reason := _main.market.locked_reason(_main.game_state)
	if reason == Market.NEEDS_RANK:
		for need in UnlockProgress.rank_lines(_main.game_state.ranks, _main.game_state.ranks.next(), _main.worker_system):
			reason += "\n" + ("Done: " if need["met"] else "Missing: ") + str(need["text"])
	_main.hud_banners.set_locked(&"trade", reason)


## The top HUD: rope tag numbers, the banner menu and which panel each banner opens.
## The Build panel and the Resources panel start closed; pinned resources show bottom right.
func setup_hud() -> void:
	_main.settlement_summary = SettlementSummary.new()
	_main.settlement_summary.setup(_main.game_state, _main.worker_system, _main.resource_catalog, _main.hunger_def,
			_main.game_clock_def.hours_per_day)
	_main.village_needs = VillageNeeds.new()
	_main.village_needs.setup(_main.game_state, _main.worker_system, _main.village_needs_def, _main.hunger_def, _main.resource_catalog)
	_main.village_needs.set_warmth(_main.warmth_system)
	_main.village_needs.start_part_way(0.37)
	var weakest_link := WeakestLink.new(_main.game_state, _main.worker_system, _main.building_catalog,
			_main.village_needs_def.slow_after_hours)
	_main.village_needs.set_weakest_link(weakest_link)
	_main._building_panel.links = weakest_link
	_main._needs_note.setup(_main.village_needs)
	_main._build_panel.set_note_below(_main._needs_note)
	_main._needs_note.line_clicked.connect(_main._on_need_clicked)
	_main._needs_note.dismiss_requested.connect(func(line: VillageNeeds.Line) -> void:
		_main.game_state.execute(DismissNeedCommand.new(line.key, _main.village_needs_def.dismiss_hours)))
	var feast_button := FeastButton.new()
	feast_button.held.connect(_main._message_label.show_message)
	_main._needs_note.add_footer(feast_button)
	var ransom_button := RansomButton.new()
	_main._needs_note.add_footer(ransom_button)
	ransom_button.setup(_main.game_state, _main.worker_system)
	feast_button.setup(_main.game_state, FeastService.new(_main.feast_def, _main.hunger_def, _main.resource_catalog, _main.worker_system))
	var firewood_line := FirewoodLine.new()
	_main._needs_note.add_footer(firewood_line)
	firewood_line.setup(_main.warmth_system, _main.village_needs)
	_main._report_button = ReportButton.new()
	_main._needs_note.add_footer(_main._report_button)
	_main._report_button.setup(_main.game_state, _main.village_needs)
	_main._report_button.pressed.connect(_main.popups.open_season_report)
	_main.hud_tags.position = _main.HUD_TAGS_POSITION
	_main.hud_tags.setup(_main.settlement_summary)
	_main.population = PopulationSystem.new(_main.population_def, _main.game_state, _main.worker_system, _main.start_settings.starting_worker_unit,
			func() -> float: return _main.settlement_summary.food_meals())
	_main.game_state.clock.day_changed.connect(func(_day: int) -> void: _main.population.on_new_day())
	_main.illness = IllnessSystem.new(_main.illness_def, _main.game_state, _main.worker_system)
	_main.game_state.clock.day_changed.connect(func(_day: int) -> void: _main.illness.on_new_day())
	_main.worker_system.combat.healers = _main.illness
	_main.worker_system.combat.apply()   # loaded settlers may be hurt
	_main.village_needs.set_illness(_main.illness)
	_main.village_needs.set_stories(_main.stories)
	# After the population, so newcomers and newly grown adults are counted the same day.
	_main.game_state.clock.day_changed.connect(func(_day: int) -> void: _main.social.on_new_day())
	_main.game_state.clock.day_changed.connect(func(_day: int) -> void: _main.stories.on_new_day())
	_main.chronicle_recorder = ChronicleRecorder.new(_main.chronicle_def, _main.game_state, _main.worker_system, _main.population)
	_main.social.connect_routine(_main.worker_system.routine)
	_main.chronicle_recorder.connect_features(_main.social, _main.warmth_system, _main.worker_system.routine)
	_main.chronicle_recorder.connect_illness(_main.illness)
	_main.village_needs.set_population(_main.population)
	_main.message_recorder = MessageRecorder.new(_main.game_state, _main.worker_system, _main.population, _main.illness, _main.chronicle_def)
	_main.message_recorder.connect_needs(_main.village_needs)
	_main.pause_watch = PauseWatch.new(_main.game_state, _main.worker_system)
	_main.game_state.messages.added.connect(_main._show_news)
	_main._chronicle_panel.setup(_main.game_state.chronicle, func(settler_id: int) -> bool: return _main.worker_system.worker_by_id(settler_id) != null)
	_main._chronicle_panel.settler_clicked.connect(_main.jump_to_settler)
	_main._chronicle_panel.setup_archive(_main.game_state.letters, _main.game_state.messages)
	_main._chronicle_panel.cell_clicked.connect(_main._on_log_cell_clicked)
	_main._chronicle_panel.story_requested.connect(_main.saves.save_life_story)
	_main._chronicle_panel.setup_legacy(_main.game_state)
	_main.hud_banners.position = _main.HUD_BANNERS_POSITION
	_main.hud_banners.setup(_main.hud_banner_catalog)
	_main.hud_banners.set_identity(_main.game_state.identity)
	_main.hud_banners.banner_pressed.connect(_on_banner_pressed)
	_main._show_rank()
	_main.game_state.ranks.changed.connect(_main._show_rank)
	_main._build_panel.visible = false
	_main.resource_pins = ResourcePins.new(_main.resource_catalog)
	_main.resource_pins.load_or_default()
	_main._resources_panel.setup(_main.game_state.stockpile, _main.resource_catalog, _main.resource_pins, _main.game_state)
	_main._pinned_resources.setup(_main.game_state.stockpile, _main.resource_pins)
	_follow_panel(&"build", _main._build_panel)
	_follow_panel(&"jobs", _main._jobs_panel)
	_follow_panel(&"stores", _main._resources_panel)
	_follow_panel(&"chronicle", _main._chronicle_panel)
	_follow_panel(&"research", _main._research_panel)
	_main._village_panel.setup(_main.game_state, _main.worker_system)
	_main._village_panel.set_needs(_main.village_needs)
	_main._village_panel.need_clicked.connect(_main._on_listed_need_clicked)
	_main._village_panel.settler_clicked.connect(_main.jump_to_worker)
	_main._village_panel.report_requested.connect(_main.popups.open_season_report)
	_main._needs_note.more_requested.connect(_main._on_more_needs)
	_follow_panel(&"happiness", _main._village_panel)


## Keeps a banner hanging low while its panel is open, however the panel was opened.
func _follow_panel(banner_id: StringName, panel: Control) -> void:
	_main.hud_banners.set_open(banner_id, panel.visible)
	panel.visibility_changed.connect(func() -> void: _main.hud_banners.set_open(banner_id, panel.visible))


## What each enabled banner opens. Disabled banners never send banner_pressed.
func _on_banner_pressed(banner_id: StringName) -> void:
	if not _main._scrolls.can_replace():
		return
	match banner_id:
		&"build":
			_main._scrolls.close()
			_main._build_panel.visible = not _main._build_panel.visible
		&"jobs":
			_main._jobs_panel.toggle()
		&"stores":
			_main._resources_panel.toggle()
		&"chronicle":
			_main._chronicle_panel.toggle()
		&"research":
			_main._research_panel.toggle()
		&"happiness":
			_main._village_panel.toggle()
		&"trade":
			_main.market_panel.toggle()


## The sundial's coming days and its Time scroll (pause goal, pause boxes, faster nights).
func add_time_controls() -> void:
	_main.pause_settings.load_or_default()
	_main._clock_panel.set_calendar(_main.worker_system, _main.market,
			FeastService.new(_main.feast_def, _main.hunger_def, _main.resource_catalog, _main.worker_system))
	_main.time_scroll = (load("res://ui/TimeScroll.tscn") as PackedScene).instantiate() as TimeScroll
	_main.get_node("UI").add_child(_main.time_scroll)
	_main.get_node("UI").move_child(_main.time_scroll, _main._resources_panel.get_index())
	_main.time_scroll.setup(_main.game_state, _main.worker_system, _main.resource_catalog, _main.pause_settings)
	_main._clock_panel.time_pressed.connect(func() -> void:
		if _main._scrolls.can_replace() and not _main._pause_menu.is_open():
			_main.time_scroll.toggle())

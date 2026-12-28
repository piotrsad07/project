extends Node3D
## Main scene: creates the game state and connects the map, camera,
## UI, building placer and building visuals.

## The name the save list shows for the save made on quitting.
const QUIT_SAVE_NAME := "Saved on quit"

## Every resource in the game. Add new resources to this list (a data file).
@export var resource_catalog: ResourceCatalog
## Every profession in the game (the Jobs tab counts workers per profession).
@export var profession_catalog: ProfessionCatalog
## Every building type in the game; workplaces are the ones with worker slots.
@export var building_catalog: BuildingCatalog
## What the player starts with.
@export var start_settings: StartSettings
## How expensive each kind of tile is to walk over (used by pathfinding).
@export var terrain_catalog: TerrainCatalog
## The unit the P debug tool sends walking.
@export var debug_unit: UnitDef
## How foot traffic wears grass into paths.
@export var path_wear_def: PathWearDef
## The rules of this game, such as the demolish refund. A difficulty setting will pick which one.
@export var game_rules: GameRulesDef
## How game time works: hour length, day length, start hour and the speed steps.
@export var game_clock_def: GameClockDef
## How hunger works: loss per game hour, when workers eat, how slow hungry workers are.
@export var hunger_def: HungerDef
## When settlers work, rest and sleep.
@export var daily_routine_def: DailyRoutineDef = load("res://data/daily_routine.tres")
## Winter warmth numbers.
@export var warmth_def: WarmthDef = preload("res://data/warmth.tres")
## What the Village needs note reports: food threshold, how long "done" lines stay, line count.
@export var village_needs_def: VillageNeedsDef
## Every road type (so a save can find roads by id).
@export var road_catalog: RoadCatalog
## Every unit type (so a save can find workers' units by id).
@export var unit_catalog: UnitCatalog
## Every crop type (so a save can find crops by id).
@export var crop_catalog: CropCatalog
## The banners hanging from the top pole (Build, Jobs, Stores, ...), in order.
@export var hud_banner_catalog: HudBannerCatalog
## The Build menu tabs (Housing, Production, ...), in order.
@export var build_category_catalog: BuildCategoryCatalog
## The village ranks and what each one opens.
@export var rank_catalog: RankCatalog = load("res://data/rank_catalog.tres")
## Every research (what is locked until it is studied).
@export var research_catalog: ResearchCatalog = load("res://data/research_catalog.tres")

## The parchment letters and how often they arrive.
@export var letter_catalog: LetterCatalog = load("res://data/letter_catalog.tres")
## The sentences the village chronicle is written with.
@export var chronicle_def: ChronicleDef = load("res://data/chronicle.tres")

## When the game saves by itself.
@export var autosave_def: AutosaveDef = load("res://data/autosave.tres")
## The saves made when the player quits (the same rotating files as autosaves).
@export var quit_save_def: AutosaveDef = load("res://data/quit_save.tres")

## A loaded game waiting for the next Main (set just before the scene reloads, used once).
static var pending_session: GameSession
## Set right before the scene is reloaded for a new game with a chosen start (null = the default).
static var pending_start: StartSettings
## Set when the player loads from the Load screen, so the next Main shows the summary scroll.
static var pending_summary := false
## Where the next Main writes its action recording (tests set it; the running game uses
## ActionRecorder.PATH), and the dice seed to use (-1 = a new one).
static var pending_recording: String = ""
static var pending_dice_seed: int = -1

## How much of each resource the B debug key adds.
const DEBUG_RESOURCE_AMOUNT := 100
## Top-left corner of the banner menu (the crest), just under the pole (screen pixels at 1440x810).
const HUD_BANNERS_POSITION := Vector2(22.0, 12.0)
## Top-left corner of the first rope tag, to the right of the banners.
const HUD_TAGS_POSITION := Vector2(778.0, 12.0)

var game_state: GameState
var pathfinding: PathfindingService
var worker_system: WorkerSystem
var path_wear: PathWearSystem
var hunger_system: HungerSystem
var social: SocialSystem
## Ambitions, craft rivals, fortune seekers and the wandering master.
var stories: LifeStories
## Their questions on parchment (made in code).
var question_scroll: QuestionScroll
var _question_kind: String = ""
## The question already unrolled on its own, so closing it doesn't bring it back.
var _question_shown: String = ""
## The settler ids on the quarrel parchment, in the order of its buttons.
var _quarrel_ids := Vector2i.ZERO
@export var social_def: SocialDef = load("res://data/social.tres")
var warmth_system: WarmthSystem
## Click-to-select for placed buildings (shows a woodcutter's work radius).
var building_selector: BuildingSelector
## Click a settler in the world to select them and open the settler panel (made in code).
var worker_selector: WorkerSelector
## Select several settlers with a box; also draws walking routes (made in code).
var group_controls: GroupControls
## Drag a rectangle to choose the selected building's work area (made in code like the selector).
var work_area_tool: WorkAreaTool
## Drag a rectangle to add or remove the selected farmhouse's fields (made in code).
var field_tool: FieldTool
## Marks trees and stumps to be cleared (made in code).
var clearing_tool: ClearingTool
## Draws the farm field tiles (made in code).
var fields_view: FieldsView
## Gold box or ring over whatever the mouse is over in the Jobs tab (made in code).
var hover_highlight: HoverHighlight
## The numbers on the rope tags (settlers, homes, meals), worked out from the game state.
var settlement_summary: SettlementSummary
var population: PopulationSystem
var illness: IllnessSystem
## Writes what happens into the village chronicle.
var chronicle_recorder: ChronicleRecorder
## Turns what happens into news for the message log.
var message_recorder: MessageRecorder
@export var population_def: PopulationDef = load("res://data/population.tres")
## Illness and healing numbers.
@export var illness_def: IllnessDef = load("res://data/illness.tres")
## The harvest feast's season, cost and bonus.
@export var feast_def: FeastDef = load("res://data/feast.tres")
## The problems and news shown on the Village needs note (rebuilt each game, never saved).
var village_needs: VillageNeeds
var season_report: SeasonReportPanel
var _report_button: ReportButton
const PINNED_GAP := 16.0
## Which resources are pinned to the bottom-right stack (remembered in user://ui_settings.cfg).
var resource_pins: ResourcePins
## Dims the world (and blocks clicks on it) while a scroll is open; the HUD stays on top.
var world_dim: ColorRect:
	get:
		return _scrolls.dim
## The parchment that shows a waiting letter (made in code).
var letter_scroll: LetterScroll
## Opened by the settlers tag.
var settler_list: SettlerListPanel
## The scroll shown after loading from the Load screen (made in code).
var summary_scroll: LoadSummaryScroll
## It waits until nothing else is open.
var _summary_due := false
## The parchment about the stranger at the gate (made in code).
var stranger_scroll: StrangerScroll
## The stranger standing at a door (made in code).
var stranger_view: StrangerView
## "Undo (Ctrl+Z)", offered for a moment after placing something.
var undo_button: UndoButton
## The ground colouring views (walking time, tired soil).
var map_overlay: MapOverlayView
## The walking map and the road offered to a new door.
var walk_map: WalkMapView
var road_offer: RoadOfferView
## Colours the farm tiles by how tired they are.
var soil_view: SoilView

## Market day's rules, and the scroll the Trade banner opens (made in code).
var market: Market
var time_scroll: TimeScroll
var pause_watch: PauseWatch
## What pauses the game and faster nights (the settings file). Tests may replace it.
var pause_settings := PauseSettings.new()
## Off while an action recording is replayed: its own pauses are in the recording.
var auto_pause_enabled := true
var market_panel: MarketPanel

## Which parchment scroll is open, and what opening one does to the game.
var _scrolls: ScrollStack
## True if the camera was following someone when the last scroll was opened.
var _followed_before_scroll := false
## The mouse tools and the two selectors.
var _tools: MapTools
## Camera glides, following a settler and clickable news.
var _jumps: CameraJumps
## Hides the interface (0).
var photo_mode: PhotoMode

@onready var _map_view: MapView = $MapView
@onready var _camera_rig: CameraController = $CameraRig
@onready var _buildings_view: BuildingsView = $BuildingsView
@onready var _placer: BuildingPlacer = $BuildingPlacer
@onready var _roads_view: RoadsView = $RoadsView
@onready var _road_placer: RoadPlacer = $RoadPlacer
@onready var _demolish_tool: DemolishTool = $DemolishTool
@onready var _debug_path: DebugPathTool = $DebugPathTool
@onready var _workers_view: WorkersView = $WorkersView
@onready var _path_wear_view: PathWearView = $PathWearView
@onready var _entrance_markers: EntranceMarkers = $EntranceMarkers
@onready var _build_panel: BuildPanel = $UI/BuildPanel
@onready var _resources_panel: ResourcesPanel = $UI/ResourcesPanel
@onready var _research_panel: ResearchPanel = $UI/ResearchPanel
@onready var _world_map_panel: WorldMapPanel = $UI/WorldMapPanel
@onready var _village_panel: VillagePanel = $UI/VillagePanel
@onready var _pinned_resources: PinnedResources = $UI/PinnedResources
@onready var _message_label: MessageLabel = $UI/MessageLabel
@onready var _jobs_panel: JobsPanel = $UI/JobsPanel
@onready var _chronicle_panel: ChroniclePanel = $UI/ChroniclePanel
@onready var _settler_panel: SettlerPanel = $UI/SettlerPanel
@onready var _building_panel: BuildingPanel = $UI/BuildingPanel
@onready var _needs_note: VillageNeedsNote = $UI/VillageNeedsNote
@onready var _clock_panel: ClockPanel = $UI/ClockPanel
@onready var _pause_menu: PauseMenu = $UI/PauseMenu
## The banner menu on the top pole.
@onready var hud_banners: HudBanners = $UI/HudBanners
## The rope tags on the top pole.
@onready var hud_tags: HudTags = $UI/HudTags

## Only the running game autosaves, not a Main that a test adds by hand (that would push out
## the player's own autosaves).
var autosave_enabled := false
## What ends the program once the game is saved (tests swap it out).
var quit_game: Callable
## Asks yes/no on the game screen and holds the game still meanwhile (the Esc menu has its own).
var confirm_dialog: ConfirmDialog
## The screen as it was when the Esc menu opened, for saves made from the menu.
var _menu_picture := ""
## The same at full size, for a problem report.
var _menu_screenshot: Image
## The game stands still while the player is in another window.
var _window_unfocused := false
## First steps, What is new, Credits and the problem report.
var help: NewPlayerHelp
## Writes down the session so a bug can be replayed.
var action_recorder := ActionRecorder.new()
## Tells the next launch that this one did not close properly.
var crash_marker := CrashMarker.new()
## The morning has come: save once this frame's simulation is done.
var _autosave_due := false
## Was Esc free (no tool, no selection) when it was pressed? Set in _input.
var _esc_was_free := false


func _ready() -> void:
	_camera_rig.set_map_bounds(_map_view.get_world_bounds())
	var loaded := pending_session
	pending_session = null
	if loaded != null:
		_use_session(loaded)
	else:
		_create_new_game()
	game_state.map_settings = _map_view.settings
	pathfinding.set_slopes(_map_view.heights, _map_view.settings.hill_slowdown)
	_camera_rig.ground_height = _map_view.ground_height
	game_state.research.catalog = research_catalog
	if game_state.ranks.catalog == null:
		game_state.ranks.catalog = rank_catalog
	if loaded == null:
		game_state.generate_underground()
	game_state.world_cell_merged.connect(_on_world_cell_merged)
	_clock_panel.setup(game_state)
	confirm_dialog = ConfirmDialog.new()
	$UI.add_child(confirm_dialog)
	confirm_dialog.setup(game_state)
	_make_helpers()
	var map_actions := MapActions.new()
	add_child(map_actions)
	map_actions.setup(game_state, _map_view, _camera_rig)
	map_actions.message.connect(_message_label.show_message)
	var life_view := LifeView.new()
	add_child(life_view)
	life_view.setup(game_state, _map_view)
	life_view.system = worker_system
	var gardens_view := GardensView.new()
	add_child(gardens_view)
	gardens_view.setup(game_state, _map_view)
	var pennants_view := PennantsView.new()
	add_child(pennants_view)
	pennants_view.setup(game_state, worker_system, _map_view)
	var fire_view := FireView.new()
	add_child(fire_view)
	fire_view.setup(worker_system, _map_view)
	var sky := SkyView.new()
	add_child(sky)
	sky.setup(game_state, $DirectionalLight3D, _camera_rig)
	_map_view.watch(game_state)
	_buildings_view.setup(game_state, _map_view)
	_placer.setup(game_state, _map_view, _camera_rig)
	_debug_path.setup(game_state, pathfinding, _map_view, _camera_rig, debug_unit)
	_debug_path.status.connect(_message_label.show_message)
	_path_wear_view.setup(path_wear, _map_view)
	_entrance_markers.setup(game_state, _map_view)
	_workers_view.setup(worker_system, pathfinding, _map_view)
	_roads_view.setup(game_state, _map_view)
	_road_placer.setup(game_state, _map_view, _camera_rig)
	_demolish_tool.setup(game_state, _map_view, _camera_rig)
	_demolish_tool.demolished.connect(_message_label.show_message)
	_demolish_tool.confirm_dialog = confirm_dialog
	_demolish_tool.worker_system = worker_system
	_build_panel.demolish_selected.connect(_tools.toggle_demolish)
	_build_panel.clear_selected.connect(_tools.toggle_clearing)
	_build_panel.building_selected.connect(_tools.place)
	_build_panel.road_selected.connect(_tools.lay_road)
	_build_panel.setup(game_state.stockpile, building_catalog, road_catalog, build_category_catalog)
	_build_panel.set_research(game_state.research)
	_build_panel.set_ranks(game_state.ranks, worker_system)
	_build_panel.watch_plans(game_state)
	_build_panel.planning_toggled.connect(_tools.set_planning)
	_build_panel.start_all_requested.connect(_tools.start_all_planned)
	_research_panel.setup(game_state)
	_jobs_panel.setup(game_state, worker_system, profession_catalog)
	_setup_hud()
	_world_map_panel.setup(game_state, func() -> int: return settlement_summary.settlers())
	_world_map_panel.merged.connect(_message_label.show_message)
	_add_letter_scroll()
	_add_settler_list()
	_add_stranger_scroll()
	_add_question_scroll()
	_add_summary_scroll()
	_add_market()
	_add_season_report()
	help = NewPlayerHelp.new()
	add_child(help)
	help.make_scrolls($UI, _pause_menu)
	help.message.connect(_message_label.show_message)
	_add_time_controls()
	var all_scrolls: Array = [time_scroll, _jobs_panel, _resources_panel, _research_panel, _world_map_panel, letter_scroll,
			_chronicle_panel, _village_panel, settler_list, stranger_scroll, market_panel,
			summary_scroll, season_report, question_scroll]
	all_scrolls.append_array(help.scrolls())
	_scrolls.setup(all_scrolls, letter_scroll)
	help.setup(game_state, worker_system, _needs_note)
	_add_hover_highlight()
	_placer.placement_problem.connect(_message_label.show_message)
	_placer.type_picked.connect(_tools.place)
	_road_placer.placement_problem.connect(_message_label.show_message)
	_add_tools()
	_add_stranger_view()
	_add_master_view()
	_add_worker_names()
	_add_building_panel()
	_add_undo_button()
	_add_map_overlay()
	_add_walk_map()
	_add_road_offer()
	_add_soil_view()
	_add_camera_extras()
	_pause_menu.resume_requested.connect(close_menu)
	_pause_menu.save_requested.connect(save_to_slot)
	_pause_menu.load_requested.connect(load_from_menu)
	_pause_menu.quit_requested.connect(save_and_quit)
	get_tree().set_auto_accept_quit(false)   # closing the window saves first (_notification)
	quit_game = get_tree().quit
	_pause_menu.new_game_requested.connect(start_new_game)
	_pause_menu.guide_requested.connect(show_guide)
	_pause_menu.report_requested.connect(report_problem)
	_pause_menu.set_map_seed(_map_view.settings.map_seed)
	autosave_enabled = get_tree().current_scene == self
	game_state.clock.hour_changed.connect(_on_hour_changed)
	var dice_seed := pending_dice_seed if pending_dice_seed >= 0 else randi()
	ActionRecorder.seed_dice(dice_seed, [population, illness, social, worker_system.life, worker_system.fire,
			worker_system.herds, game_state.letters, worker_system.routine, worker_system.names,
			worker_system.family, worker_system.legacy] + stories.dice())
	pending_dice_seed = -1
	if loaded != null:
		_message_label.show_message("Loaded")
		_summary_due = pending_summary
		pending_summary = false
	else:
		_place_start()
	stories.ambitions.assign_missing()
	_start_recording(loaded, dice_seed)
	if autosave_enabled and DisplayServer.get_name() != "headless":
		help.enable.call_deferred(not SaveSlots.list().is_empty())
		# Not in the editor: its Stop button would look like a crash.
		if not OS.has_feature("editor"):
			watch_for_crash.call_deferred()


## Offers the problem report if the last run left its marker behind.
func watch_for_crash(marker_path: String = CrashMarker.PATH) -> void:
	if crash_marker.start(marker_path):
		confirm_dialog.ask("The game did not close properly last time. Make a report file you can send?",
				_show_report_page, "The game closed unexpectedly")


func _show_report_page() -> void:
	open_menu()
	_pause_menu.show_report()


## Records the running game (and a test's game, if it asked), never a Main that a test adds.
func _start_recording(loaded: GameSession, dice_seed: int) -> void:
	var path := pending_recording
	pending_recording = ""
	if path.is_empty() and autosave_enabled:
		path = ActionRecorder.PATH
	if path.is_empty() or (loaded != null and loaded.source_text.is_empty()):
		return
	var start := {"save": loaded.source_text} if loaded != null else \
			{"map_seed": _map_view.settings.map_seed, "start": start_settings.resource_path}
	start["neutral_stats"] = WorkerProfiles.neutral_stats
	action_recorder.start(start, dice_seed, game_state, worker_system, path)


func _exit_tree() -> void:
	action_recorder.stop()
	crash_marker.stop()


## The helper objects a recorded command may need again (see CommandCodec).
func command_services() -> Dictionary:
	return {"pathfinding": pathfinding, "market": market, "fire": worker_system.fire,
			"stories": stories,
			"feast": FeastService.new(feast_def, hunger_def, resource_catalog, worker_system)}


## The parts of Main that live in their own scripts.
func _make_helpers() -> void:
	_scrolls = ScrollStack.new(game_state, $UI, _clock_panel, _camera_rig)
	_tools = MapTools.new(self, game_state, _map_view, _camera_rig, _message_label)
	_tools.setup(_placer, _road_placer, _demolish_tool, _debug_path)
	_scrolls.opening.connect(func() -> void:
		_followed_before_scroll = _camera_rig.is_following()
		_tools.stop_all()
		_build_panel.visible = false)
	_jumps = CameraJumps.new(_camera_rig, _map_view, _message_label, worker_system, _scrolls)


## The work area, field and clearing tools, then the two selectors. Added in this order, so a
## later one gets a click first.
func _add_tools() -> void:
	_tools.add_tools(worker_system)
	work_area_tool = _tools.work_area_tool
	field_tool = _tools.field_tool
	fields_view = _tools.fields_view
	clearing_tool = _tools.clearing_tool
	_tools.add_selectors(worker_system)
	building_selector = _tools.building_selector
	worker_selector = _tools.worker_selector
	_jumps.selector = worker_selector
	_jumps.building_selector = building_selector
	group_controls = _tools.group_controls
	group_controls.add_panel($UI, _building_panel)
	_settler_panel.setup(game_state, worker_system)
	_settler_panel.notice.connect(_message_label.show_message)
	_settler_panel.set_social(social)
	_settler_panel.set_stories(stories)
	_settler_panel.close_requested.connect(worker_selector.deselect)
	_settler_panel.settler_clicked.connect(jump_to_worker)
	_settler_panel.building_clicked.connect(open_building)
	_settler_panel.story_requested.connect(save_life_story)
	_settler_panel.step_requested.connect(_step_settler)
	worker_selector.selection_changed.connect(_on_worker_selection_changed)


func _on_worker_selection_changed(worker: Worker) -> void:
	_settler_panel.show_worker(worker)
	_jumps.on_selection_changed(worker)


## The building panel shows the selected building; its buttons start the same tools as the G, F
## and Shift+F keys.
## The pinned goods move left of the side panel while one is open, so it doesn't cover them.
func _place_pinned() -> void:
	var panel_open := _building_panel.visible or _settler_panel.visible
	var right := _building_panel.offset_left - PINNED_GAP if panel_open else -PINNED_GAP
	_pinned_resources.offset_right = right
	_pinned_resources.offset_left = right


func _add_building_panel() -> void:
	_building_panel.setup(game_state, worker_system)
	_building_panel.confirm_dialog = confirm_dialog
	_building_panel.notice.connect(_message_label.show_message)
	_building_panel.warmth = warmth_system
	building_selector.selection_changed.connect(_building_panel.show_building)
	_building_panel.close_requested.connect(building_selector.deselect)
	_building_panel.worker_clicked.connect(jump_to_worker)
	_building_panel.step_requested.connect(_step_building)
	_building_panel.cause_clicked.connect(focus_camera_on_building)
	_building_panel.work_area_requested.connect(_tools.start_work_area)
	_building_panel.move_requested.connect(_tools.start_move)
	_building_panel.add_field_requested.connect(_tools.start_fields.bind(FieldTool.Mode.ADD))
	_building_panel.remove_field_requested.connect(_tools.start_fields.bind(FieldTool.Mode.REMOVE))
	_building_panel.demolished.connect(_message_label.show_message)
	for panel: Control in [_building_panel, _settler_panel]:
		panel.visibility_changed.connect(_place_pinned)


func _add_undo_button() -> void:
	undo_button = UndoButton.new()
	$UI.add_child(undo_button)
	$UI.move_child(undo_button, _message_label.get_index())
	undo_button.setup(game_state)
	undo_button.message.connect(_message_label.show_message)


func _add_map_overlay() -> void:
	map_overlay = MapOverlayView.new()
	map_overlay.name = "MapOverlay"
	add_child(map_overlay)
	map_overlay.setup(_map_view)
	map_overlay.busy = func() -> bool:
		return _tools.is_active() or _scrolls.is_open() or _pause_menu.is_open()


## The walking map (F3 or the build menu button): walk lengths from the storehouses.
func _add_walk_map() -> void:
	walk_map = WalkMapView.new()
	walk_map.name = "WalkMapView"
	add_child(walk_map)
	walk_map.setup(game_state, map_overlay, pathfinding, start_settings.starting_worker_unit,
			game_clock_def.seconds_per_game_hour)
	walk_map.blocked = func() -> bool:
		return _scrolls.is_open() or _pause_menu.is_open()
	_build_panel.walk_map_requested.connect(walk_map.toggle)
	map_overlay.view_changed.connect(func(id: StringName) -> void:
		_build_panel.set_walk_map_pressed(id == WalkMapView.VIEW_ID))


func _add_road_offer() -> void:
	road_offer = RoadOfferView.new()
	road_offer.name = "RoadOffer"
	add_child(road_offer)
	road_offer.setup(game_state, _map_view)
	road_offer.message.connect(_message_label.show_message)
	road_offer.blocked = func() -> bool:
		return _scrolls.is_open() or _pause_menu.is_open()


func _add_soil_view() -> void:
	soil_view = SoilView.new()
	soil_view.name = "SoilView"
	add_child(soil_view)
	soil_view.setup(game_state, map_overlay)
	soil_view.busy = func() -> bool:
		return _scrolls.is_open() or _pause_menu.is_open()
	_build_panel.soil_view_requested.connect(soil_view.toggle)
	map_overlay.view_changed.connect(func(id: StringName) -> void:
		_build_panel.set_soil_view_pressed(id == SoilView.VIEW_ID))


## The market scroll, and the Trade banner that stays greyed out until there is a market.
func _add_market() -> void:
	market = Market.new(game_state.rules.market, hunger_def, resource_catalog, worker_system)
	market_panel = (load("res://ui/MarketPanel.tscn") as PackedScene).instantiate() as MarketPanel
	$UI.add_child(market_panel)
	$UI.move_child(market_panel, _pause_menu.get_index())
	market_panel.setup(game_state, market, resource_catalog)
	_follow_panel(&"trade", market_panel)
	game_state.building_removed.connect(func(_building: PlacedBuilding) -> void: _update_market_lock())
	game_state.building_placed.connect(func(_building: PlacedBuilding) -> void: _update_market_lock())
	game_state.construction_finished.connect(func(_building: PlacedBuilding, _site: ConstructionSite) -> void: _update_market_lock())
	game_state.ranks.changed.connect(_update_market_lock)
	hud_banners.banner(&"trade").mouse_entered.connect(_update_market_lock)   # counts as of now
	_update_market_lock()


func _update_market_lock() -> void:
	var reason := market.locked_reason(game_state)
	if reason == Market.NEEDS_RANK:
		for need in UnlockProgress.rank_lines(game_state.ranks, game_state.ranks.next(), worker_system):
			reason += "\n" + ("Done: " if need["met"] else "Missing: ") + str(need["text"])
	hud_banners.set_locked(&"trade", reason)


## The stranger's parchment sits under the pause menu, like the letter.
func _add_season_report() -> void:
	season_report = preload("res://ui/SeasonReportPanel.tscn").instantiate()
	$UI.add_child(season_report)
	$UI.move_child(season_report, _pause_menu.get_index())
	season_report.setup(game_state, resource_catalog)
	season_report.opened.connect(_report_button.mark_read)


## Opens the season report, over the Village scroll too.
func open_season_report() -> void:
	if _scrolls.can_replace() and not is_menu_open():
		season_report.open()


## "N more needs": the Village scroll lists them all.
func _on_more_needs() -> void:
	if _scrolls.can_replace() and not is_menu_open():
		_village_panel.open()


## A need clicked in the Village scroll: roll it up first, or the camera stays put.
func _on_listed_need_clicked(line: VillageNeeds.Line) -> void:
	_scrolls.close()
	_on_need_clicked(line)


func _add_stranger_scroll() -> void:
	stranger_scroll = (load("res://ui/StrangerScroll.tscn") as PackedScene).instantiate() as StrangerScroll
	$UI.add_child(stranger_scroll)
	$UI.move_child(stranger_scroll, _pause_menu.get_index())
	stranger_scroll.welcome_pressed.connect(_answer_stranger.bind(WelcomeStrangerCommand.new(worker_system)))
	stranger_scroll.turn_away_pressed.connect(_answer_stranger.bind(TurnAwayStrangerCommand.new()))
	stranger_scroll.welcome_rule_chosen.connect(func(rule: int) -> void:
		game_state.execute(SetAutoWelcomeCommand.new(rule)))
	# Also when the automatic welcome lets them in: the parchment is about nobody then.
	game_state.stranger_changed.connect(func() -> void:
		if game_state.stranger == null:
			stranger_scroll.close())


## The questions of fortune seekers and the wandering master, under the pause menu too.
func _add_question_scroll() -> void:
	question_scroll = (load("res://ui/QuestionScroll.tscn") as PackedScene).instantiate() as QuestionScroll
	$UI.add_child(question_scroll)
	$UI.move_child(question_scroll, _pause_menu.get_index())
	question_scroll.yes_pressed.connect(_answer_question.bind(true))
	question_scroll.no_pressed.connect(_answer_question.bind(false))
	question_scroll.stay_out_pressed.connect(func() -> void:
		if game_state.execute(JudgeQuarrelCommand.new(stories, 0)):
			question_scroll.close())


func _add_master_view() -> void:
	var view := MasterView.new()
	view.name = "MasterView"
	add_child(view)
	view.setup(stories, _map_view)


## Unrolls a waiting question (VillageNeeds.JOURNEY_KEY, MASTER_KEY or QUARREL_KEY), if it still waits.
func show_question(kind: String) -> void:
	if _scrolls.is_open() or is_menu_open():
		return
	_question_kind = kind
	if kind == VillageNeeds.JOURNEY_KEY and stories.journey.asker() != null:
		question_scroll.show_journey(stories.journey.asker(), stories.journey.ask_days_left)
	elif kind == VillageNeeds.MASTER_KEY and stories.master.phase == MasterSystem.Phase.ASKING:
		var master := stories.master
		question_scroll.show_master(master.skill, master.days_left, master.def.stay_days, master.can_accept())
	elif kind == VillageNeeds.QUARREL_KEY and not stories.quarrels.pair().is_empty():
		var two := stories.quarrels.pair()
		_quarrel_ids = Vector2i(two[0].settler_id, two[1].settler_id)
		question_scroll.show_quarrel(two[0], two[1], game_state.quarrel.days_left)


## A new question unrolls by itself once, like a letter.
func show_due_question() -> void:
	# A quarrel only unrolls when clicked, but must not stay open after it is over.
	if _question_kind == VillageNeeds.QUARREL_KEY and question_scroll.is_open():
		var two := stories.quarrels.pair()
		if two.is_empty() or Vector2i(two[0].settler_id, two[1].settler_id) != _quarrel_ids:
			question_scroll.close()
	var kind := ""
	var key := ""
	if stories.journey.asker() != null:
		kind = VillageNeeds.JOURNEY_KEY
		key = "journey %d" % stories.journey.asker_id
	elif stories.master.phase == MasterSystem.Phase.ASKING:
		kind = VillageNeeds.MASTER_KEY
		key = "master %d" % stories.master.last_year
	if key.is_empty():
		_question_shown = ""
	if key.is_empty() or key == _question_shown or _scrolls.is_open() or is_menu_open():
		return
	_question_shown = key
	show_question(kind)


func _answer_question(yes: bool) -> void:
	var command: Command
	if _question_kind == VillageNeeds.JOURNEY_KEY:
		command = BlessJourneyCommand.new(stories)
		if not yes:
			command = AskToStayCommand.new(stories)
	elif _question_kind == VillageNeeds.QUARREL_KEY:
		command = JudgeQuarrelCommand.new(stories, _quarrel_ids.x if yes else _quarrel_ids.y)
	else:
		command = AcceptMasterCommand.new(stories)
		if not yes:
			command = DeclineMasterCommand.new(stories)
	if game_state.execute(command):
		question_scroll.close()


## The stranger's figure. Added after the selectors, so a click on it reaches it first.
func _add_stranger_view() -> void:
	stranger_view = StrangerView.new()
	stranger_view.name = "StrangerView"
	add_child(stranger_view)
	stranger_view.setup(game_state, _map_view, _camera_rig, _is_mouse_tool_active)
	stranger_view.clicked.connect(show_stranger)


## Unrolls the parchment about the waiting stranger, if there is one.
func show_stranger() -> void:
	if game_state.stranger == null or _scrolls.is_open() or is_menu_open():
		return
	stranger_scroll.show_stranger(game_state.stranger, WelcomeStrangerCommand.new(worker_system).is_valid(game_state),
			game_state.village_orders.welcome, game_state.road_word.describe())


func _answer_stranger(command: Command) -> void:
	if game_state.execute(command):
		stranger_scroll.close()


## The letter parchment sits under the pause menu, so Esc can open the menu over a letter.
## The settler list scroll, opened by clicking the settlers tag on the pole.
func _add_settler_list() -> void:
	settler_list = (load("res://ui/SettlerListPanel.tscn") as PackedScene).instantiate() as SettlerListPanel
	$UI.add_child(settler_list)
	$UI.move_child(settler_list, _pause_menu.get_index())
	settler_list.setup(worker_system, game_state)
	settler_list.settler_clicked.connect(_on_listed_settler_clicked)
	hud_tags.tag_pressed.connect(_on_tag_pressed)


func _on_tag_pressed(tag_id: StringName) -> void:
	if tag_id == &"settlers" and _scrolls.can_replace():
		settler_list.toggle()


func _on_listed_settler_clicked(worker: Worker) -> void:
	settler_list.close()
	if jump_to_worker(worker) and _followed_before_scroll:
		toggle_follow()   # opening the list let go of the one followed before


func _add_letter_scroll() -> void:
	game_state.letters.catalog = letter_catalog
	letter_scroll = (load("res://ui/LetterScroll.tscn") as PackedScene).instantiate() as LetterScroll
	$UI.add_child(letter_scroll)
	$UI.move_child(letter_scroll, _pause_menu.get_index())
	letter_scroll.choice_pressed.connect(_on_letter_choice)


## Delivers a letter when one is due and unrolls it once no other scroll or menu is open.
func show_due_letter() -> void:
	game_state.letters.update(game_state.clock)
	var letter := game_state.letters.waiting()
	if letter == null or _scrolls.is_open() or is_menu_open():
		return
	var reasons: Array[String] = []
	for i in letter.choices.size():
		reasons.append(_answer_command(i).unavailable_reason(game_state, letter.choices[i]))
	letter_scroll.show_letter(letter, reasons)


func _answer_command(index: int) -> AnswerLetterCommand:
	return AnswerLetterCommand.new(index, worker_system, pathfinding, start_settings.starting_worker_unit)


func _on_letter_choice(index: int) -> void:
	var command := _answer_command(index)
	if not game_state.execute(command):
		return
	letter_scroll.close()


## A world cell was merged: the camera may now go as far as the bigger map.
func _on_world_cell_merged(_cell: Vector2i) -> void:
	_camera_rig.set_map_bounds(_map_view.get_world_bounds())


func _show_rank() -> void:
	hud_banners.set_rank(game_state.ranks.current().display_name)


## A fresh game: a new state on the generated map, with all the rule systems.
func _create_new_game() -> void:
	game_state = GameState.new(_map_view.map)
	game_state.rules = game_rules
	game_state.clock = GameClock.new(game_clock_def)
	if pending_start != null:
		start_settings = pending_start
		pending_start = null
	StartSetup.set_season(game_state.clock, start_settings)
	pathfinding = PathfindingService.new(game_state, terrain_catalog)
	worker_system = WorkerSystem.new(game_state, pathfinding)
	worker_system.set_hunger_def(hunger_def)
	worker_system.set_routine_def(daily_routine_def)
	path_wear = PathWearSystem.new(game_state, pathfinding, path_wear_def)
	worker_system.wear = path_wear
	hunger_system = HungerSystem.new(hunger_def, game_clock_def.seconds_per_game_hour)
	social = SocialSystem.new(social_def, game_state, worker_system)
	stories = LifeStories.new(game_state, worker_system, social, start_settings.starting_worker_unit)
	warmth_system = WarmthSystem.new(warmth_def, game_state, worker_system, resource_catalog)


## A loaded game: the logic objects were built by SaveLoadService, Main only picks them up.
func _use_session(session: GameSession) -> void:
	game_state = session.state
	pathfinding = session.pathfinding
	worker_system = session.worker_system
	path_wear = session.path_wear
	hunger_system = session.hunger_system
	social = session.social
	stories = session.stories
	warmth_system = session.warmth_system


func _make_save_context() -> SaveContext:
	var ctx := SaveContext.new()
	ctx.building_catalog = building_catalog
	ctx.resource_catalog = resource_catalog
	ctx.road_catalog = road_catalog
	ctx.unit_catalog = unit_catalog
	ctx.crop_catalog = crop_catalog
	ctx.research_catalog = research_catalog
	ctx.rank_catalog = rank_catalog
	ctx.terrain_catalog = terrain_catalog
	ctx.path_wear_def = path_wear_def
	ctx.game_rules = game_rules
	ctx.clock_def = game_clock_def
	ctx.hunger_def = hunger_def
	ctx.daily_routine_def = daily_routine_def
	ctx.letter_catalog = letter_catalog
	ctx.social_def = social_def
	ctx.warmth_def = warmth_def
	return ctx


func quick_save() -> void:
	save_to_slot(SaveSlots.QUICK_NAME, "Quick save")


## Saves the running game into a slot (a file in user://saves). Returns true if it worked.
func save_to_slot(slot_name: String, display_name: String) -> bool:
	var saved := _save_paused_free(func(session: GameSession) -> bool:
		return SaveLoadService.save_slot(session, _make_save_context(), slot_name, display_name))
	var text := "Saved" if saved else "Could not save"
	_message_label.show_message(text)
	_pause_menu.show_status("%s: %s" % [text, slot_name] if saved else text)
	return saved


## The morning save: keeps the last few (see Autosave).
func autosave() -> void:
	var saved := _save_paused_free(func(session: GameSession) -> bool:
		return Autosave.save(session, _make_save_context(), autosave_def))
	# A quiet "Autosaved" must not cover news the player can still click.
	if not saved or not _message_label.is_clickable():
		_message_label.show_message("Autosaved" if saved else "Could not autosave")


## Saves, then ends the program. If the save fails the player is told and asked first.
func save_and_quit() -> void:
	confirm_dialog.dismiss()   # an open question must not save the game as paused
	var saved := _save_paused_free(func(session: GameSession) -> bool:
		return Autosave.save(session, _make_save_context(), quit_save_def, QUIT_SAVE_NAME))
	if saved:
		quit_game.call()
		return
	if not _pause_menu.is_open():
		open_menu()
	_pause_menu.ask_quit_unsaved(quit_game)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		save_and_quit()
	elif what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_window_unfocused = true
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN:
		_window_unfocused = false


## Hands the running game to `write` for saving and returns its answer.
func _save_paused_free(write: Callable) -> bool:
	var session := GameSession.new()
	session.settings = _map_view.settings
	session.state = game_state
	session.pathfinding = pathfinding
	session.worker_system = worker_system
	session.path_wear = path_wear
	session.hunger_system = hunger_system
	# A letter holds the clock paused: save the player's own pause and speed, not the hold.
	var holding := _scrolls.clock_hold.is_holding()
	_scrolls.clock_hold.release(game_state)
	session.social = social
	session.stories = stories
	session.warmth_system = warmth_system
	session.picture = _menu_picture if is_menu_open() else SavePicture.capture(get_viewport())
	var saved: bool = write.call(session)
	if holding:
		_scrolls.clock_hold.hold(game_state)
	return saved


func _on_hour_changed(hour: int) -> void:
	if autosave_enabled and autosave_def.keep > 0 and hour == autosave_def.hour:
		_autosave_due = true
	if market != null and market.def != null and hour == market.def.arrive_hour and market.is_open(game_state):
		var orders := MarketOrders.run(market, game_state)
		game_state.messages.add(&"merchant",
				"A merchant has come to trade. %sOpen Trade before %d:00." % [orders, market.def.leave_hour])


## The sundial's coming days and its Time scroll (pause goal, pause boxes, faster nights).
func _add_time_controls() -> void:
	pause_settings.load_or_default()
	_clock_panel.set_calendar(worker_system, market,
			FeastService.new(feast_def, hunger_def, resource_catalog, worker_system))
	time_scroll = (load("res://ui/TimeScroll.tscn") as PackedScene).instantiate() as TimeScroll
	$UI.add_child(time_scroll)
	$UI.move_child(time_scroll, _resources_panel.get_index())
	time_scroll.setup(game_state, worker_system, resource_catalog, pause_settings)
	_clock_panel.time_pressed.connect(func() -> void:
		if _scrolls.can_replace() and not _pause_menu.is_open():
			time_scroll.toggle())


## Shows a new line of the message log at the bottom of the screen. News about someone or
## something can be clicked to go there.
func _show_news(entry: MessageEntry, who: Worker, where: PlacedBuilding) -> void:
	if who != null:
		_jumps.settler_news(entry.text, who)
	elif where != null:
		_jumps.building_news(entry.text, where)
	elif entry.kind == &"merchant":
		# Clickable, so the "Autosaved" of the same hour doesn't cover it.
		_message_label.show_message(entry.text, func() -> void: hud_banners.press(&"trade"))
	else:
		_message_label.show_message(entry.text)


## Throws the running village away and starts a new one on the map of `seed_value`.
func start_new_game(seed_value: int, start: StartSettings = null) -> void:
	pending_session = null
	pending_start = start
	MapView.pending_seed = seed_value
	get_tree().reload_current_scene()


## F4. Loading throws the running village away, so it asks first.
func quick_load() -> void:
	if not SaveSlots.exists(SaveSlots.QUICK_NAME):
		load_from_slot(SaveSlots.QUICK_NAME)   # only says there is none
		return
	confirm_dialog.ask("Load the quick save? Your current village is replaced, and anything not saved is lost.",
			load_from_slot.bind(SaveSlots.QUICK_NAME))


## A load picked on the Load screen: like load_from_slot, then the summary scroll (not after F4).
func load_from_menu(slot_name: String) -> void:
	var view_settings := ViewSettings.new()
	view_settings.load_or_default()
	pending_summary = view_settings.load_summary
	load_from_slot(slot_name)
	if pending_session == null:
		pending_summary = false


## Unrolls the summary once no other scroll or menu is open (after What is new, before a letter).
func show_due_summary() -> void:
	if not _summary_due or _scrolls.is_open() or is_menu_open():
		return
	_summary_due = false
	village_needs.tick(village_needs_def.recompute_seconds)
	var needs := PackedStringArray()
	for line in village_needs.lines():
		needs.append(line.text)
	summary_scroll.show_summary(LoadSummary.village(game_state, settlement_summary), needs,
			LoadSummary.lately(game_state.chronicle))


func _add_summary_scroll() -> void:
	summary_scroll = (load("res://ui/LoadSummaryScroll.tscn") as PackedScene).instantiate() as LoadSummaryScroll
	$UI.add_child(summary_scroll)
	$UI.move_child(summary_scroll, _pause_menu.get_index())
	var view_settings := ViewSettings.new()
	view_settings.load_or_default()
	_pause_menu.set_load_summary(view_settings.load_summary)
	_pause_menu.load_summary_toggled.connect(_set_load_summary)
	summary_scroll.turn_off_pressed.connect(func() -> void:
		_set_load_summary(false)
		_pause_menu.set_load_summary(false)
		summary_scroll.close())


func _set_load_summary(on: bool) -> void:
	var view_settings := ViewSettings.new()
	view_settings.load_or_default()
	view_settings.set_load_summary(on)


## Writes a settler's life story into a file; the message opens its folder.
func save_life_story(settler_id: int, folder: String = LifeStoryFile.FOLDER) -> String:
	var path := LifeStoryFile.write(game_state, worker_system, settler_id, folder)
	if path.is_empty():
		_message_label.show_message("Could not save the life story")
		return ""
	var full := ProjectSettings.globalize_path(path)
	_message_label.show_message("Saved %s. Click to open the folder." % full.get_file(),
			func() -> void: _pause_menu.open_folder.call(full.get_base_dir()))
	return path


## Builds the saved game in logic, then reloads the scene so every view is made fresh for it.
func load_from_slot(slot_name: String) -> void:
	if not SaveSlots.exists(slot_name):
		_message_label.show_message("No saved game yet (F2 saves)" if slot_name == SaveSlots.QUICK_NAME else "No such save")
		return
	var session := SaveLoadService.load_slot(_make_save_context(), slot_name)
	if session == null:
		var reason := SaveLoadService.last_error if not SaveLoadService.last_error.is_empty() else "Could not load the save"
		_message_label.show_message(reason)
		_pause_menu.show_status(reason)
		return
	pending_session = session
	MapView.pending_map = session.state.map
	MapView.pending_settings = session.settings
	get_tree().reload_current_scene()


func is_menu_open() -> bool:
	return _pause_menu.is_open()


## Esc opens the menu only when nothing else wants the key: a tool (placing, roads, demolish,
## work area, debug path), a selected building or a selected settler is cancelled by Esc first,
## then an open Build menu closes.
func _esc_is_free() -> bool:
	return not _is_mouse_tool_active() and building_selector.selected() == null \
		and worker_selector.selected() == null and group_controls.group.is_empty() \
		and not _scrolls.is_open()


func open_menu() -> void:
	photo_mode.leave()
	_menu_picture = SavePicture.capture(get_viewport())   # before the menu is drawn
	if DisplayServer.get_name() != "headless":
		_menu_screenshot = get_viewport().get_texture().get_image()
	_pause_menu.open()
	_camera_rig.set_process(false)


func close_menu() -> void:
	_pause_menu.close()
	_camera_rig.set_process(not _scrolls.is_open())


## A button on the Esc menu's Help page: closes the menu and unrolls that scroll.
func show_guide(page: StringName) -> void:
	if not _scrolls.can_replace():
		_pause_menu.show_status("Answer the letter first.")
		return
	close_menu()
	match page:
		&"first_steps":
			help.show_first_steps()
		&"news":
			help.show_news_scroll()
		&"credits":
			help.show_credits()


## Makes the zip a player can send. The village goes in from a fresh save of its own, so no
## save slot is touched.
func report_problem(what_happened: String, folder: String = NewPlayerHelp.REPORT_DIR) -> String:
	var village := folder + "/village.tmp"
	_save_paused_free(func(session: GameSession) -> bool:
		return SaveLoadService.save_game(session, _make_save_context(), village, "Problem report"))
	var zip_path := help.write_report(what_happened, village, _menu_screenshot, folder)
	DirAccess.remove_absolute(village)
	if zip_path.is_empty():
		_pause_menu.show_status("Could not make the report file.")
		return ""
	var full := ProjectSettings.globalize_path(zip_path)
	_pause_menu.show_status("Saved %s. Send it to whoever gave you the game." % full.get_file())
	_pause_menu.open_folder.call(full.get_base_dir())
	return zip_path


## Puts the chosen start on the fresh map and writes the chronicle's first line.
func _place_start() -> void:
	StartSetup.place(game_state, worker_system, pathfinding, start_settings)
	warmth_system.apply()
	chronicle_recorder.record_founding(worker_system.workers, start_settings.founding_text)


## Runs before any tool sees the key: remember whether Esc was free, because a tool may
## cancel itself on the same press and then look idle.
func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.is_pressed() and not _pause_menu.is_open():
		_guard_key(event)
	if event.is_action_pressed("pause_menu") and not _pause_menu.is_open():
		_esc_was_free = _esc_is_free()


## A clicked button keeps the keyboard, so Space or Enter would press it again: it lets go
## first. Behind an open scroll the map keys do nothing, unless a name is being typed.
func _guard_key(event: InputEvent) -> void:
	var focused := get_viewport().gui_get_focus_owner()
	if focused is BaseButton and (event.is_action_pressed("game_pause") or event.is_action_pressed("ui_accept")):
		focused.release_focus()
	if _scrolls.is_open() and not focused is LineEdit and (event.is_action_pressed("build_pick")
			or event.is_action_pressed("name_place") or event.is_action_pressed("plan_mode", false, true)
			or DebugKeys.pressed(event, &"debug_path") or DebugKeys.pressed(event, &"debug_wear")
			or DebugKeys.pressed(event, &"debug_entrances")):
		get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if _pause_menu.is_open():
		return
	if _scrolls.is_open():
		_scroll_input(event)
		return
	if event.is_action_pressed("pause_menu"):
		if _esc_was_free and _build_panel.visible:
			_build_panel.visible = false
		elif _esc_was_free:
			open_menu()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("undo_placement", false, true):
		if not undo_button.undo():
			_message_label.show_message("Nothing to undo")
		get_viewport().set_input_as_handled()
	elif _press_banner_key(event):
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("toggle_world_map"):
		_world_map_panel.toggle()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("follow_settler"):
		toggle_follow()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("next_idle_settler"):
		jump_to_next_idle()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("move_building"):
		_tools.start_move()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("set_work_area"):
		_tools.start_work_area()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("remove_field", false, true):
		_tools.start_fields(FieldTool.Mode.REMOVE)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("add_field", false, true):
		_tools.start_fields(FieldTool.Mode.ADD)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("game_pause"):
		game_state.execute(TogglePauseCommand.new())
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("game_speed_up"):
		game_state.execute(SetGameSpeedCommand.new(game_state.clock.neighbour_step(1)))
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("game_speed_down"):
		game_state.execute(SetGameSpeedCommand.new(game_state.clock.neighbour_step(-1)))
		get_viewport().set_input_as_handled()
	elif _press_speed_key(event):
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("quick_save"):
		quick_save()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("quick_load"):
		quick_load()
		get_viewport().set_input_as_handled()
	elif DebugKeys.pressed(event, &"debug_reveal_deposits"):
		if game_state.execute(RevealDepositsCommand.new(&"coal")):
			_message_label.show_message("Debug: coal deposits revealed")
		else:
			_message_label.show_message("Debug: coal deposits already revealed")
		get_viewport().set_input_as_handled()
	elif DebugKeys.pressed(event, &"debug_start_fire"):
		_start_debug_fire()
		get_viewport().set_input_as_handled()
	elif DebugKeys.pressed(event, &"debug_add_resources"):
		var command := AddResourcesCommand.new(_each_resource(DEBUG_RESOURCE_AMOUNT))
		if game_state.execute(command):
			_message_label.show_message("Debug: added %s" % StockpileService.describe(command.stored))
		else:
			_message_label.show_message("Debug: no room in the warehouses")
		get_viewport().set_input_as_handled()


## Debug: sets a random building that can burn on fire.
func _start_debug_fire() -> void:
	var targets := game_state.buildings.filter(worker_system.fire.can_catch_fire)
	if targets.is_empty() or not game_state.execute(StartFireCommand.new(worker_system.fire, targets.pick_random())):
		_message_label.show_message("Debug: nothing that can burn")


## The top HUD: rope tag numbers, the banner menu and which panel each banner opens.
## The Build panel and the Resources panel start closed; pinned resources show bottom right.
func _setup_hud() -> void:
	settlement_summary = SettlementSummary.new()
	settlement_summary.setup(game_state, worker_system, resource_catalog, hunger_def,
			game_clock_def.hours_per_day)
	village_needs = VillageNeeds.new()
	village_needs.setup(game_state, worker_system, village_needs_def, hunger_def, resource_catalog)
	village_needs.set_warmth(warmth_system)
	village_needs.start_part_way(0.37)
	var weakest_link := WeakestLink.new(game_state, worker_system, building_catalog,
			village_needs_def.slow_after_hours)
	village_needs.set_weakest_link(weakest_link)
	_building_panel.links = weakest_link
	_needs_note.setup(village_needs)
	_build_panel.set_note_below(_needs_note)
	_needs_note.line_clicked.connect(_on_need_clicked)
	var feast_button := FeastButton.new()
	feast_button.held.connect(_message_label.show_message)
	_needs_note.add_footer(feast_button)
	feast_button.setup(game_state, FeastService.new(feast_def, hunger_def, resource_catalog, worker_system))
	var firewood_line := FirewoodLine.new()
	_needs_note.add_footer(firewood_line)
	firewood_line.setup(warmth_system, village_needs)
	_report_button = ReportButton.new()
	_needs_note.add_footer(_report_button)
	_report_button.setup(game_state, village_needs)
	_report_button.pressed.connect(open_season_report)
	hud_tags.position = HUD_TAGS_POSITION
	hud_tags.setup(settlement_summary)
	population = PopulationSystem.new(population_def, game_state, worker_system, start_settings.starting_worker_unit,
			func() -> float: return settlement_summary.food_meals())
	game_state.clock.day_changed.connect(func(_day: int) -> void: population.on_new_day())
	illness = IllnessSystem.new(illness_def, game_state, worker_system)
	game_state.clock.day_changed.connect(func(_day: int) -> void: illness.on_new_day())
	village_needs.set_illness(illness)
	village_needs.set_stories(stories)
	# After the population, so newcomers and newly grown adults are counted the same day.
	game_state.clock.day_changed.connect(func(_day: int) -> void: social.on_new_day())
	game_state.clock.day_changed.connect(func(_day: int) -> void: stories.on_new_day())
	chronicle_recorder = ChronicleRecorder.new(chronicle_def, game_state, worker_system, population)
	social.connect_routine(worker_system.routine)
	chronicle_recorder.connect_features(social, warmth_system, worker_system.routine)
	chronicle_recorder.connect_illness(illness)
	village_needs.set_population(population)
	message_recorder = MessageRecorder.new(game_state, worker_system, population, illness, chronicle_def)
	message_recorder.connect_needs(village_needs)
	pause_watch = PauseWatch.new(game_state, worker_system)
	game_state.messages.added.connect(_show_news)
	_chronicle_panel.setup(game_state.chronicle, func(settler_id: int) -> bool: return worker_system.worker_by_id(settler_id) != null)
	_chronicle_panel.settler_clicked.connect(jump_to_settler)
	_chronicle_panel.setup_archive(game_state.letters, game_state.messages)
	_chronicle_panel.cell_clicked.connect(_on_log_cell_clicked)
	_chronicle_panel.story_requested.connect(save_life_story)
	_chronicle_panel.setup_legacy(game_state)
	hud_banners.position = HUD_BANNERS_POSITION
	hud_banners.setup(hud_banner_catalog)
	hud_banners.banner_pressed.connect(_on_banner_pressed)
	_show_rank()
	game_state.ranks.changed.connect(_show_rank)
	_build_panel.visible = false
	resource_pins = ResourcePins.new(resource_catalog)
	resource_pins.load_or_default()
	_resources_panel.setup(game_state.stockpile, resource_catalog, resource_pins, game_state)
	_pinned_resources.setup(game_state.stockpile, resource_pins)
	_follow_panel(&"build", _build_panel)
	_follow_panel(&"jobs", _jobs_panel)
	_follow_panel(&"stores", _resources_panel)
	_follow_panel(&"chronicle", _chronicle_panel)
	_follow_panel(&"research", _research_panel)
	_village_panel.setup(game_state, worker_system)
	_village_panel.set_needs(village_needs)
	_village_panel.need_clicked.connect(_on_listed_need_clicked)
	_village_panel.settler_clicked.connect(jump_to_worker)
	_village_panel.report_requested.connect(open_season_report)
	_needs_note.more_requested.connect(_on_more_needs)
	_follow_panel(&"happiness", _village_panel)


## A message about a building: rolls up the scroll and goes there.
func _on_log_cell_clicked(cell: Vector2i) -> void:
	if not _scrolls.can_replace():
		return
	_scrolls.close()
	focus_camera_on_cell(cell)


## Keeps a banner hanging low while its panel is open, however the panel was opened.
func _follow_panel(banner_id: StringName, panel: Control) -> void:
	hud_banners.set_open(banner_id, panel.visible)
	panel.visibility_changed.connect(func() -> void: hud_banners.set_open(banner_id, panel.visible))


## What each enabled banner opens. Disabled banners never send banner_pressed.
func _on_banner_pressed(banner_id: StringName) -> void:
	if not _scrolls.can_replace():
		return
	match banner_id:
		&"build":
			_scrolls.close()
			_build_panel.visible = not _build_panel.visible
		&"jobs":
			_jobs_panel.toggle()
		&"stores":
			_resources_panel.toggle()
		&"chronicle":
			_chronicle_panel.toggle()
		&"research":
			_research_panel.toggle()
		&"happiness":
			_village_panel.toggle()
		&"trade":
			market_panel.toggle()


## Keys 1 to 5 (`game_speed_1` ... `game_speed_5`) jump straight to that speed step.
## Returns true if one of them was pressed.
func _press_speed_key(event: InputEvent) -> bool:
	for step in game_state.clock.def.speed_steps:
		var action := StringName("game_speed_%d" % step)
		if InputMap.has_action(action) and event.is_action_pressed(action):
			game_state.execute(SetGameSpeedCommand.new(step))
			return true
	return false


## While a scroll is open only Esc (closes it) and the banner keys (J, I, ...) do anything.
func _scroll_input(event: InputEvent) -> void:
	if not _scrolls.current.dismissable:
		if event.is_action_pressed("pause_menu"):
			open_menu()
			get_viewport().set_input_as_handled()
	elif event.is_action_pressed("scroll_close") or event.is_action_pressed("pause_menu"):
		_scrolls.close()
		get_viewport().set_input_as_handled()
	elif _press_banner_key(event):
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("toggle_world_map"):
		_world_map_panel.toggle()
		get_viewport().set_input_as_handled()


## A banner's key (J, H, I, ...) works like clicking the banner. True if the key belonged
## to a banner, even a disabled one (then nothing happens).
func _press_banner_key(event: InputEvent) -> bool:
	for banner in hud_banner_catalog.banners:
		if banner.input_action == &"" or not InputMap.has_action(banner.input_action):
			continue
		if event.is_action_pressed(banner.input_action):
			if banner.id == &"trade":
				_update_market_lock()
			var button := hud_banners.banner(banner.id)
			if not hud_banners.press(banner.id) and button != null:
				_message_label.show_message(button.tooltip_text)
			return true
	return false


func _each_resource(amount: int) -> Dictionary[ResourceDef, int]:
	var amounts: Dictionary[ResourceDef, int] = {}
	for resource in resource_catalog.resources:
		amounts[resource] = amount
	return amounts


## The simulation runs on game time: the clock turns real time into game time (0 while paused,
## more at higher speeds), and that is cut into slices of at most max_step_seconds, so every
## speed gives the same result, only faster. The camera, input and view smoothing stay on real time.
func _process(delta: float) -> void:
	if _pause_menu.is_open() or _window_unfocused:
		return   # the game stands still while the menu is open or the player is elsewhere
	var night := NightSpeed.factor(game_state, worker_system, pause_settings.faster_nights)
	_clock_panel.set_night_factor(night)
	step_frame(roundi(delta * 1000000.0) * night)
	worker_system.set_render_blend(game_state.clock.slice_fraction())
	if _autosave_due:
		_autosave_due = false
		autosave()
	show_due_summary()
	show_due_letter()
	show_due_question()


## One frame's worth of game time. Takes whole millionths of a second, so a replay can feed the
## game exactly the same numbers.
func step_frame(microseconds: int) -> void:
	pause_watch.begin_frame()
	game_state.set_simulating(true)
	if not game_state.clock.paused and microseconds > 0:
		action_recorder.frame(microseconds)
	for step in game_state.clock.frame_steps(microseconds / 1000000.0):
		game_state.clock.pass_time(step)
		simulate(step)
		pause_watch.check_goal()
	game_state.set_simulating(false)
	# Outside the simulation, so the recording has the pause in it.
	if auto_pause_enabled and pause_watch.wants_pause(pause_settings.events):
		game_state.execute(PauseGameCommand.new())


## One slice of game time for everything that moves or counts down (tests can call it too).
func simulate(step: float) -> void:
	worker_system.tick(step)
	worker_system.move_workers(step)
	path_wear.tick(step)
	hunger_system.multiplier = worker_system.life.hunger_multiplier()
	hunger_system.tick(worker_system.workers, step)
	village_needs.tick(step)
	_note_history()


## Food, wood and people for the season report's year chart, a few times a game day.
func _note_history() -> void:
	var def := village_needs_def
	if not game_state.season_log.wants_sample(def.chart_samples_per_day):
		return
	game_state.season_log.sample(def.chart_samples_per_day, def.chart_days,
			int(settlement_summary.food_meals()), game_state.stockpile.total(def.chart_wood),
			settlement_summary.settlers())


## Hovering a name in the Jobs tab highlights that building or worker in the world; clicking
## the name glides the camera to it.
func _add_hover_highlight() -> void:
	hover_highlight = HoverHighlight.new()
	hover_highlight.name = "HoverHighlight"
	add_child(hover_highlight)
	hover_highlight.setup(game_state, _map_view)
	_jobs_panel.building_hovered.connect(hover_highlight.show_building)
	_jobs_panel.worker_hovered.connect(hover_highlight.show_worker)
	_jobs_panel.building_clicked.connect(_on_jobs_building_clicked)
	_jobs_panel.worker_clicked.connect(_on_jobs_worker_clicked)


## Clicking a name in the Jobs scroll rolls the scroll up (the game carries on) and opens it.
func _on_jobs_building_clicked(building: PlacedBuilding) -> void:
	open_building(building)


func _on_jobs_worker_clicked(worker: Worker) -> void:
	jump_to_worker(worker)


## Names over settlers: on hover and on the selected one, or all of them (Esc menu setting).
## The screen areas of the banners, the tags and the clock.
func _hud_top_rects() -> Array[Rect2]:
	var parts: Array[Node] = hud_banners.get_children()
	parts.append_array($UI/HudTags.get_children())
	parts.append($UI/ClockPanel)
	var result: Array[Rect2] = []
	for part in parts:
		var control := part as Control
		if control != null and control.is_visible_in_tree():
			result.append(control.get_global_rect())
	return result


func _add_worker_names() -> void:
	var hover := WorkerHover.new()
	hover.name = "WorkerHover"
	add_child(hover)
	hover.setup(_workers_view, worker_selector, _camera_rig)
	var view_settings := ViewSettings.new()
	view_settings.load_or_default()
	_workers_view.hud_cover = _hud_top_rects
	_workers_view.set_show_all_names(view_settings.show_all_names)
	_pause_menu.set_show_all_names(view_settings.show_all_names)
	_pause_menu.show_all_names_toggled.connect(func(on: bool) -> void:
		view_settings.load_or_default()   # keep what was changed elsewhere since
		view_settings.set_show_all_names(on)
		_workers_view.set_show_all_names(on))


## Camera spots, photo mode and the screen-edge setting.
func _add_camera_extras() -> void:
	var spot_keys := CameraSpotKeys.new()
	spot_keys.name = "CameraSpotKeys"
	add_child(spot_keys)
	spot_keys.setup(game_state, _camera_rig, _message_label)
	photo_mode = PhotoMode.new()
	photo_mode.name = "PhotoMode"
	add_child(photo_mode)
	photo_mode.setup(self, _camera_rig.get_node("Camera3D"), _tools.stop_all,
			func() -> bool: return is_menu_open() or _scrolls.is_open())
	_scrolls.opening.connect(photo_mode.leave)
	population.stranger_arrived.connect(func(_who: Worker) -> void: photo_mode.leave())
	var view_settings := ViewSettings.new()
	view_settings.load_or_default()
	_camera_rig.edge_scroll_enabled = view_settings.edge_scroll
	_pause_menu.set_edge_scroll(view_settings.edge_scroll)
	_pause_menu.edge_scroll_toggled.connect(func(on: bool) -> void:
		view_settings.load_or_default()   # keep what was changed elsewhere since
		view_settings.set_edge_scroll(on)
		_camera_rig.edge_scroll_enabled = on)


## A click on a Village needs line moves the camera to what it is about.
func _on_need_clicked(line: VillageNeeds.Line) -> void:
	if line.key == VillageNeeds.IDLE_KEY:
		jump_to_next_idle()
	elif line.key == VillageNeeds.STRANGER_KEY:
		focus_camera_on_building(line.building)
		show_stranger()
	elif line.key == VillageNeeds.WISH_KEY:
		_on_more_needs()   # the Village scroll, where wishes are given
	elif line.key in [VillageNeeds.JOURNEY_KEY, VillageNeeds.MASTER_KEY, VillageNeeds.QUARREL_KEY]:
		show_question(line.key)
	elif line.building != null:
		focus_camera_on_building(line.building)
	elif line.has_cell:
		focus_camera_on_cell(line.cell)


func is_scroll_open() -> bool:
	return _scrolls.is_open()


## The scroll that is open now, or null.
func open_scroll() -> ParchmentScroll:
	return _scrolls.current


## Glides the camera to the middle of a building.
func focus_camera_on_building(building: PlacedBuilding) -> void:
	_jumps.to_building(building)


## Glides the camera to the middle of one tile.
func focus_camera_on_cell(cell: Vector2i) -> void:
	_jumps.to_cell(cell)


## The one "jump to this settler" call (see CameraJumps.jump_to).
func jump_to_worker(worker: Worker) -> bool:
	return _jumps.jump_to(worker)


## jump_to_worker by settler id (chronicle lines, saved references).
func jump_to_settler(settler_id: int) -> bool:
	return jump_to_worker(worker_system.worker_by_id(settler_id))


## The one "open this building" call (see CameraJumps.open_building).
func open_building(building: PlacedBuilding) -> bool:
	return _jumps.open_building(building, game_state.buildings)


## The settler panel's arrows.
func _step_settler(step: int) -> void:
	jump_to_worker(BrowseOrder.next_worker(worker_system.workers, worker_selector.selected(), step))


## The building panel's arrows.
func _step_building(step: int) -> void:
	open_building(BrowseOrder.next_building(game_state.buildings, building_selector.selected(), step))


## The / key and the Village needs "idle" line.
func jump_to_next_idle() -> void:
	var idle := BrowseOrder.next_idle(worker_system.workers, worker_selector.selected())
	if idle == null:
		_message_label.show_message("Nobody is idle")
	else:
		jump_to_worker(idle)


## The ` key: stay on the selected settler, or let go.
func toggle_follow() -> void:
	_jumps.toggle_follow()


## Glides the camera to a worker, or to its workplace while it is inside (it can't be seen then).
func focus_camera_on_worker(worker: Worker) -> void:
	_jumps.to_worker(worker)


## True while placing a building or road, demolishing, or using another mouse tool.
func _is_mouse_tool_active() -> bool:
	return _tools.is_active()


func _on_field_tool_selected(mode: FieldTool.Mode) -> void:
	_tools.start_fields(mode)

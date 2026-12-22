extends Node3D
## Main scene: creates the game state and connects the map, camera,
## UI, building placer and building visuals.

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

## A loaded game waiting for the next Main (set just before the scene reloads, used once).
static var pending_session: GameSession

## How much of each resource the B debug key adds.
const DEBUG_RESOURCE_AMOUNT := 100
## How many tiles apart the starting workers stand at least.
const STARTING_WORKER_SPACING := 2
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
@export var social_def: SocialDef = load("res://data/social.tres")
var warmth_system: WarmthSystem
## Click-to-select for placed buildings (shows a woodcutter's work radius).
var building_selector: BuildingSelector
## Click a settler in the world to select them and open the settler panel (made in code).
var worker_selector: WorkerSelector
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
@export var population_def: PopulationDef = load("res://data/population.tres")
## Illness and healing numbers.
@export var illness_def: IllnessDef = load("res://data/illness.tres")
## The harvest feast's season, cost and bonus.
@export var feast_def: FeastDef = load("res://data/feast.tres")
## The problems and news shown on the Village needs note (rebuilt each game, never saved).
var village_needs: VillageNeeds
## Which resources are pinned to the bottom-right stack (remembered in user://ui_settings.cfg).
var resource_pins: ResourcePins
## Pauses the game while a parchment scroll is open and gives the player's pause and speed back.
var clock_hold := ClockHold.new()
## Dims the world (and blocks clicks on it) while a scroll is open; the HUD stays on top.
var world_dim: ColorRect
## The parchment that shows a waiting letter (made in code).
var letter_scroll: LetterScroll
## Opened by the settlers tag.
var settler_list: SettlerListPanel
## The parchment about the stranger at the gate (made in code).
var stranger_scroll: StrangerScroll
## The stranger standing at a door (made in code).
var stranger_view: StrangerView

## Market day's rules, and the scroll the Trade banner opens (made in code).
var market: Market
var market_panel: MarketPanel

## The parchment scroll that is open now (Jobs or Resources), or null. Only one at a time.
var _open_scroll: ParchmentScroll = null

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
	game_state.research.completed.connect(_on_research_completed)
	if game_state.ranks.catalog == null:
		game_state.ranks.catalog = rank_catalog
	if loaded == null:
		game_state.generate_underground()
	game_state.world_cell_merged.connect(_on_world_cell_merged)
	_clock_panel.setup(game_state)
	var map_actions := MapActions.new()
	add_child(map_actions)
	map_actions.setup(game_state, _map_view, _camera_rig)
	map_actions.message.connect(_message_label.show_message)
	var life_view := LifeView.new()
	add_child(life_view)
	life_view.setup(game_state, _map_view)
	worker_system.life.news.connect(_show_settler_news)
	var fire_view := FireView.new()
	add_child(fire_view)
	fire_view.setup(worker_system, _map_view)
	worker_system.fire.fire_started.connect(func(where: PlacedBuilding, spread: bool) -> void:
		_show_building_news("The fire spreads to %s!" % where.display_name if spread else "Fire at %s!" % where.display_name, where))
	worker_system.fire.fire_put_out.connect(func(where: PlacedBuilding) -> void:
		_show_building_news("The fire at %s is out" % where.display_name, where))
	worker_system.fire.building_burned.connect(func(where: PlacedBuilding) -> void:
		_show_building_news("%s burned down" % where.display_name, where))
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
	_build_panel.demolish_selected.connect(_on_demolish_selected)
	_build_panel.clear_selected.connect(_on_clear_selected)
	_build_panel.building_selected.connect(_on_building_selected)
	_build_panel.road_selected.connect(_on_road_selected)
	_build_panel.setup(game_state.stockpile, building_catalog, road_catalog, build_category_catalog)
	_build_panel.set_research(game_state.research)
	_build_panel.set_ranks(game_state.ranks)
	_build_panel.watch_plans(game_state)
	_build_panel.planning_toggled.connect(_on_planning_toggled)
	_build_panel.start_all_requested.connect(_on_start_all_requested)
	_research_panel.setup(game_state)
	_jobs_panel.setup(game_state, worker_system, profession_catalog)
	worker_system.worker_levelled_up.connect(_on_worker_levelled_up)
	_setup_hud()
	_world_map_panel.setup(game_state, func() -> int: return settlement_summary.settlers())
	_world_map_panel.merged.connect(_message_label.show_message)
	_add_letter_scroll()
	_add_settler_list()
	_add_stranger_scroll()
	_add_market()
	_setup_scrolls()
	_add_hover_highlight()
	_placer.placement_problem.connect(_message_label.show_message)
	_placer.type_picked.connect(_on_building_selected)
	_road_placer.placement_problem.connect(_message_label.show_message)
	_add_work_area_tool()
	_add_field_tool()
	_add_clearing_tool()
	_add_building_selector()
	_add_worker_selector()
	_add_stranger_view()
	_add_worker_names()
	_add_building_panel()
	building_selector.selection_changed.connect(_on_selection_changed)
	_pause_menu.resume_requested.connect(close_menu)
	_pause_menu.save_requested.connect(save_to_slot)
	_pause_menu.load_requested.connect(load_from_slot)
	_pause_menu.quit_requested.connect(get_tree().quit)
	_pause_menu.new_game_requested.connect(start_new_game)
	_pause_menu.set_map_seed(_map_view.settings.map_seed)
	autosave_enabled = get_tree().current_scene == self
	game_state.clock.hour_changed.connect(_on_hour_changed)
	if loaded != null:
		_message_label.show_message("Loaded")
	else:
		_place_starting_pile()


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
	_update_market_lock()


func _update_market_lock() -> void:
	hud_banners.set_locked(&"trade", market.locked_reason(game_state))


## The stranger's parchment sits under the pause menu, like the letter.
func _add_stranger_scroll() -> void:
	stranger_scroll = (load("res://ui/StrangerScroll.tscn") as PackedScene).instantiate() as StrangerScroll
	$UI.add_child(stranger_scroll)
	$UI.move_child(stranger_scroll, _pause_menu.get_index())
	stranger_scroll.welcome_pressed.connect(_answer_stranger.bind(WelcomeStrangerCommand.new(worker_system)))
	stranger_scroll.turn_away_pressed.connect(_answer_stranger.bind(TurnAwayStrangerCommand.new()))


## The stranger's figure. Added after the selectors, so a click on it reaches it first.
func _add_stranger_view() -> void:
	stranger_view = StrangerView.new()
	stranger_view.name = "StrangerView"
	add_child(stranger_view)
	stranger_view.setup(game_state, _map_view, _camera_rig, _is_mouse_tool_active)
	stranger_view.clicked.connect(show_stranger)


## Unrolls the parchment about the waiting stranger, if there is one.
func show_stranger() -> void:
	if game_state.stranger == null or _open_scroll != null or is_menu_open():
		return
	stranger_scroll.show_stranger(game_state.stranger, WelcomeStrangerCommand.new(worker_system).is_valid(game_state))


func _answer_stranger(command: Command) -> void:
	if game_state.execute(command):
		stranger_scroll.close()


## The letter parchment sits under the pause menu, so Esc can open the menu over a letter.
## The settler list scroll, opened by clicking the settlers tag on the pole.
func _add_settler_list() -> void:
	settler_list = (load("res://ui/SettlerListPanel.tscn") as PackedScene).instantiate() as SettlerListPanel
	$UI.add_child(settler_list)
	$UI.move_child(settler_list, _pause_menu.get_index())
	settler_list.setup(worker_system)
	settler_list.settler_clicked.connect(_on_listed_settler_clicked)
	hud_tags.tag_pressed.connect(_on_tag_pressed)


func _on_tag_pressed(tag_id: StringName) -> void:
	if tag_id == &"settlers" and (_open_scroll == null or _open_scroll.dismissable):
		settler_list.toggle()


func _on_listed_settler_clicked(worker: Worker) -> void:
	settler_list.close()
	focus_camera_on_worker(worker)
	worker_selector.select(worker)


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
	if letter == null or _open_scroll != null or is_menu_open():
		return
	var reasons: Array[String] = []
	for i in letter.choices.size():
		reasons.append(_answer_command(i).unavailable_reason(game_state, letter.choices[i]))
	letter_scroll.show_letter(letter, reasons)


func _answer_command(index: int) -> AnswerLetterCommand:
	return AnswerLetterCommand.new(index, worker_system, pathfinding, start_settings.starting_worker_unit)


func _on_letter_choice(index: int) -> void:
	var choice := game_state.letters.waiting().choices[index]
	var command := _answer_command(index)
	if not game_state.execute(command):
		return
	letter_scroll.close()
	_message_label.show_message(choice.story)


## A world cell was merged: the camera may now go as far as the bigger map.
func _on_world_cell_merged(_cell: Vector2i) -> void:
	_camera_rig.set_map_bounds(_map_view.get_world_bounds())


func _on_research_completed(research: ResearchDef) -> void:
	_message_label.show_message("Research done: %s" % research.display_name)


func _show_rank() -> void:
	hud_banners.set_rank(game_state.ranks.current().display_name)


func _on_promoted(rank: RankDef) -> void:
	_message_label.show_message("Thornvale is now a %s! See the Village scroll." % rank.display_name)


## A fresh game: a new state on the generated map, with all the rule systems.
## A worker got better at its work: say so in the message label.
func _on_worker_levelled_up(worker: Worker, skill: SkillDef, reached: int) -> void:
	_show_settler_news(worker.level_up_message(skill, reached), worker)


func _create_new_game() -> void:
	game_state = GameState.new(_map_view.map)
	game_state.rules = game_rules
	game_state.clock = GameClock.new(game_clock_def)
	pathfinding = PathfindingService.new(game_state, terrain_catalog)
	worker_system = WorkerSystem.new(game_state, pathfinding)
	worker_system.set_hunger_def(hunger_def)
	worker_system.set_routine_def(daily_routine_def)
	path_wear = PathWearSystem.new(game_state, pathfinding, path_wear_def)
	worker_system.wear = path_wear
	hunger_system = HungerSystem.new(hunger_def, game_clock_def.seconds_per_game_hour)
	social = SocialSystem.new(social_def, game_state, worker_system)
	warmth_system = WarmthSystem.new(warmth_def, game_state, worker_system, resource_catalog)


## A loaded game: the logic objects were built by SaveLoadService, Main only picks them up.
func _use_session(session: GameSession) -> void:
	game_state = session.state
	pathfinding = session.pathfinding
	worker_system = session.worker_system
	path_wear = session.path_wear
	hunger_system = session.hunger_system
	social = session.social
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
	var holding := clock_hold.is_holding()
	clock_hold.release(game_state)
	session.social = social
	session.warmth_system = warmth_system
	var saved: bool = write.call(session)
	if holding:
		clock_hold.hold(game_state)
	return saved


func _on_hour_changed(hour: int) -> void:
	if autosave_enabled and autosave_def.keep > 0 and hour == autosave_def.hour:
		_autosave_due = true
	if market != null and market.def != null and hour == market.def.arrive_hour and market.is_open(game_state):
		_message_label.show_message("A merchant has come to trade. Open Trade before %d:00." % market.def.leave_hour)


## Throws the running village away and starts a new one on the map of `seed_value`.
func start_new_game(seed_value: int) -> void:
	pending_session = null
	MapView.pending_seed = seed_value
	get_tree().reload_current_scene()


func quick_load() -> void:
	load_from_slot(SaveSlots.QUICK_NAME)


## Builds the saved game in logic, then reloads the scene so every view is made fresh for it.
func load_from_slot(slot_name: String) -> void:
	if not SaveSlots.exists(slot_name):
		_message_label.show_message("No saved game yet (K saves)" if slot_name == SaveSlots.QUICK_NAME else "No such save")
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
## work area, debug path), a selected building or a selected settler is cancelled by Esc first.
func _esc_is_free() -> bool:
	return not _is_mouse_tool_active() and building_selector.selected() == null \
		and worker_selector.selected() == null \
		and _open_scroll == null


func open_menu() -> void:
	_pause_menu.open()
	_camera_rig.set_process(false)


func close_menu() -> void:
	_pause_menu.close()
	_camera_rig.set_process(_open_scroll == null)


## The game starts with a free pile of goods near the middle of the map holding the starting
## amounts. Piles count as resources, so the player can build from it; workers carry its goods
## into the first warehouse that gets built.
func _place_starting_pile() -> void:
	var type := start_settings.starting_pile
	if type == null:
		return
	var middle := Vector2i(int(_map_view.map.width / 2.0), int(_map_view.map.height / 2.0))
	var spot: Variant = game_state.find_building_spot(type, middle)
	if spot == null:
		push_warning("No room for the starting pile.")
		return
	var pile := game_state.add_pile(type, spot as Vector2i, 0, start_settings.starting_amounts)
	_spawn_starting_workers(pile.entrance_cell())


## The starting workers (adults, no home, men and women alternating) stand at the starting pile, so the first buildings can be
## built. They are spread out near the pile's entrance (see STARTING_WORKER_SPACING), so
## they don't stand or walk on top of each other.
func _spawn_starting_workers(cell: Vector2i) -> void:
	if start_settings.starting_worker_unit == null:
		return
	var tiles := _spread_tiles_near(cell, start_settings.starting_workers, STARTING_WORKER_SPACING)
	for i in tiles.size():
		# Alternate man, woman, man, woman: every starting house can fill with a couple.
		var gender := Worker.Gender.MALE if i % 2 == 0 else Worker.Gender.FEMALE
		worker_system.spawn_worker_at(start_settings.starting_worker_unit, tiles[i], gender)
	chronicle_recorder.record_founding(worker_system.workers)


## Up to `count` walkable tiles that are each at least `spacing` tiles from one another
## (counting diagonal steps as 1), the given tile first, then outward ring by ring. Only
## tiles from which the given tile can be walked to are used.
func _spread_tiles_near(cell: Vector2i, count: int, spacing: int) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for radius in range(0, spacing * count + 3):
		for dy in range(-radius, radius + 1):
			for dx in range(-radius, radius + 1):
				if maxi(absi(dx), absi(dy)) != radius or result.size() >= count:
					continue
				var tile := cell + Vector2i(dx, dy)
				if _is_spread_spot(tile, cell, result, spacing):
					result.append(tile)
	return result


func _is_spread_spot(tile: Vector2i, cell: Vector2i, taken: Array[Vector2i], spacing: int) -> bool:
	if not pathfinding.is_walkable(tile):
		return false
	for other in taken:
		if maxi(absi(tile.x - other.x), absi(tile.y - other.y)) < spacing:
			return false
	return tile == cell or not pathfinding.find_path(tile, cell).is_empty()


## Runs before any tool sees the key: remember whether Esc was free, because a tool may
## cancel itself on the same press and then look idle.
func _input(event: InputEvent) -> void:
	if event.is_action_pressed("pause_menu") and not _pause_menu.is_open():
		_esc_was_free = _esc_is_free()


func _unhandled_input(event: InputEvent) -> void:
	if _pause_menu.is_open():
		return
	if _open_scroll != null:
		_scroll_input(event)
		return
	if event.is_action_pressed("pause_menu"):
		if _esc_was_free:
			open_menu()
		get_viewport().set_input_as_handled()
	elif _press_banner_key(event):
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("toggle_world_map"):
		_world_map_panel.toggle()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("follow_settler"):
		toggle_follow()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("move_building"):
		_on_move_selected()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("set_work_area"):
		_on_work_area_selected()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("remove_field", false, true):
		_on_field_tool_selected(FieldTool.Mode.REMOVE)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("add_field", false, true):
		_on_field_tool_selected(FieldTool.Mode.ADD)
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
	elif event.is_action_pressed("debug_reveal_deposits"):
		if game_state.execute(RevealDepositsCommand.new(&"coal")):
			_message_label.show_message("Debug: coal deposits revealed")
		else:
			_message_label.show_message("Debug: coal deposits already revealed")
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("debug_start_fire"):
		_start_debug_fire()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("debug_add_resources"):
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
	_needs_note.setup(village_needs)
	_build_panel.set_note_below(_needs_note)
	_needs_note.line_clicked.connect(_on_need_clicked)
	var feast_button := FeastButton.new()
	feast_button.held.connect(_message_label.show_message)
	_needs_note.add_footer(feast_button)
	feast_button.setup(game_state, FeastService.new(feast_def, hunger_def, resource_catalog, worker_system))
	hud_tags.position = HUD_TAGS_POSITION
	hud_tags.setup(settlement_summary)
	population = PopulationSystem.new(population_def, game_state, worker_system, start_settings.starting_worker_unit,
			func() -> float: return settlement_summary.food_meals())
	game_state.clock.day_changed.connect(func(_day: int) -> void: population.on_new_day())
	illness = IllnessSystem.new(illness_def, game_state, worker_system)
	game_state.clock.day_changed.connect(func(_day: int) -> void: illness.on_new_day())
	illness.fell_ill.connect(func(who: Worker, _first: bool) -> void: _show_settler_news(illness_def.fell_ill_text.format({"name": who.display_name}), who))
	illness.died.connect(func(who: Worker, line: String) -> void: _show_settler_news(line, who))
	village_needs.set_illness(illness)
	# After the population, so newcomers and newly grown adults are counted the same day.
	game_state.clock.day_changed.connect(func(_day: int) -> void: social.on_new_day())
	population.stranger_arrived.connect(func(who: Worker) -> void: _message_label.show_message("%s waits at the gate" % who.display_name))
	population.newcomer_arrived.connect(func(who: Worker) -> void: _show_settler_news("%s has arrived" % who.display_name, who))
	population.child_born.connect(func(who: Worker, _mother: Worker, _father: Worker) -> void: _show_settler_news("%s was born" % who.display_name, who))
	chronicle_recorder = ChronicleRecorder.new(chronicle_def, game_state, worker_system, population)
	worker_system.earned.name_earned.connect(func(who: Worker, old_name: String) -> void:
		_message_label.show_message(chronicle_def.earned_name_text.format({"old": old_name, "name": who.display_name})))
	social.connect_routine(worker_system.routine)
	chronicle_recorder.connect_features(social, warmth_system, worker_system.routine)
	chronicle_recorder.connect_illness(illness)
	_chronicle_panel.setup(game_state.chronicle, func(settler_id: int) -> bool: return worker_system.worker_by_id(settler_id) != null)
	_chronicle_panel.settler_clicked.connect(jump_to_settler)
	hud_banners.position = HUD_BANNERS_POSITION
	hud_banners.setup(hud_banner_catalog)
	hud_banners.banner_pressed.connect(_on_banner_pressed)
	_show_rank()
	game_state.ranks.changed.connect(_show_rank)
	game_state.ranks.promoted.connect(_on_promoted)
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
	_follow_panel(&"happiness", _village_panel)


## Keeps a banner hanging low while its panel is open, however the panel was opened.
func _follow_panel(banner_id: StringName, panel: Control) -> void:
	hud_banners.set_open(banner_id, panel.visible)
	panel.visibility_changed.connect(func() -> void: hud_banners.set_open(banner_id, panel.visible))


## What each enabled banner opens. Disabled banners never send banner_pressed.
func _on_banner_pressed(banner_id: StringName) -> void:
	if _open_scroll != null and not _open_scroll.dismissable:
		return
	match banner_id:
		&"build":
			if _open_scroll != null:
				_open_scroll.close()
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


## The parchment scrolls (Jobs, Resources): opening one pauses the game, dims the world and
## locks the sundial; closing it gives back the player's own pause and speed.
func _setup_scrolls() -> void:
	world_dim = ColorRect.new()
	world_dim.name = "WorldDim"
	world_dim.color = UiPalette.WORLD_DIM
	world_dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	world_dim.mouse_filter = Control.MOUSE_FILTER_STOP
	world_dim.visible = false
	world_dim.gui_input.connect(_on_world_dim_input)
	$UI.add_child(world_dim)
	$UI.move_child(world_dim, 0)
	for scroll: ParchmentScroll in [_jobs_panel, _resources_panel, _research_panel, _world_map_panel, letter_scroll, _chronicle_panel, _village_panel, settler_list, stranger_scroll, market_panel]:
		scroll.opened.connect(_on_scroll_opened.bind(scroll))
		scroll.closed.connect(_on_scroll_closed.bind(scroll))


func is_scroll_open() -> bool:
	return _open_scroll != null


## The scroll that is open now, or null.
func open_scroll() -> ParchmentScroll:
	return _open_scroll


func _on_scroll_opened(scroll: ParchmentScroll) -> void:
	# Nothing may replace an unanswered letter.
	if _open_scroll == letter_scroll and scroll != letter_scroll:
		scroll.close()
		return
	var previous := _open_scroll
	_open_scroll = scroll
	if previous != null and previous != scroll:
		previous.close()
	_stop_tools()
	_build_panel.visible = false
	clock_hold.hold(game_state)
	world_dim.visible = true
	_camera_rig.set_process(false)
	_clock_panel.set_locked(true)


func _on_scroll_closed(scroll: ParchmentScroll) -> void:
	if scroll != _open_scroll:
		return
	_open_scroll = null
	world_dim.visible = false
	_clock_panel.set_locked(false)
	_camera_rig.set_process(true)
	clock_hold.release(game_state)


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
	if not _open_scroll.dismissable:
		if event.is_action_pressed("pause_menu"):
			open_menu()
			get_viewport().set_input_as_handled()
	elif event.is_action_pressed("scroll_close") or event.is_action_pressed("pause_menu"):
		_open_scroll.close()
		get_viewport().set_input_as_handled()
	elif _press_banner_key(event):
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("toggle_world_map"):
		_world_map_panel.toggle()
		get_viewport().set_input_as_handled()


## The mouse wheel over the dimmed world still moves the open scroll.
func _on_world_dim_input(event: InputEvent) -> void:
	if _open_scroll == null:
		return
	if event.is_action_pressed("scroll_sheet_down"):
		_open_scroll.scroll_by(ParchmentScroll.WHEEL_STEP)
	elif event.is_action_pressed("scroll_sheet_up"):
		_open_scroll.scroll_by(-ParchmentScroll.WHEEL_STEP)


## Ends every mouse tool and the selection (used when a scroll opens).
func _stop_tools() -> void:
	_placer.cancel()
	_road_placer.cancel()
	_demolish_tool.cancel()
	work_area_tool.cancel()
	clearing_tool.cancel()
	field_tool.cancel()
	building_selector.deselect()
	worker_selector.deselect()


## A banner's key (J, H, I, ...) works like clicking the banner. True if the key belonged
## to a banner, even a disabled one (then nothing happens).
func _press_banner_key(event: InputEvent) -> bool:
	for banner in hud_banner_catalog.banners:
		if banner.input_action == &"" or not InputMap.has_action(banner.input_action):
			continue
		if event.is_action_pressed(banner.input_action):
			hud_banners.press(banner.id)
			return true
	return false


func _each_resource(amount: int) -> Dictionary[ResourceDef, int]:
	var amounts: Dictionary[ResourceDef, int] = {}
	for resource in resource_catalog.resources:
		amounts[resource] = amount
	return amounts


## Only one mode at a time: choosing a building stops road laying and demolishing, and so on.
func _on_building_selected(type: BuildingDef) -> void:
	_road_placer.cancel()
	_demolish_tool.cancel()
	work_area_tool.cancel()
	clearing_tool.cancel()
	field_tool.cancel()
	building_selector.deselect()
	worker_selector.deselect()
	_placer.start_placing(type)


func _on_road_selected(road: RoadDef) -> void:
	_placer.cancel()
	_demolish_tool.cancel()
	work_area_tool.cancel()
	clearing_tool.cancel()
	field_tool.cancel()
	building_selector.deselect()
	worker_selector.deselect()
	_road_placer.start_placing(road)


## The Demolish tab or card toggles demolish mode.
func _on_demolish_selected() -> void:
	if _demolish_tool.is_active():
		_demolish_tool.cancel()
		return
	_placer.cancel()
	_road_placer.cancel()
	work_area_tool.cancel()
	clearing_tool.cancel()
	field_tool.cancel()
	building_selector.deselect()
	worker_selector.deselect()
	_demolish_tool.start()


func _on_planning_toggled(on: bool) -> void:
	_placer.planning = on
	_message_label.show_message("Planning mode on: buildings wait until you start them" if on else "Planning mode off")


func _on_start_all_requested() -> void:
	var command := StartAllPlannedCommand.new()
	game_state.execute(command)
	_message_label.show_message(command.summary(game_state))


## "Move" (button or X): picks a new spot for the selected building.
func _on_move_selected() -> void:
	var building := building_selector.selected()
	if building == null or building.type.is_pile:
		return
	var problem := game_state.move_problem(building)
	if problem != "":
		_message_label.show_message("Can't move %s: %s" % [building.display_name, problem.to_lower()])
		return
	_stop_tools()
	building_selector.deselect()
	worker_selector.deselect()
	_placer.start_moving(building)
	_message_label.show_message("Click the new spot for %s. Right-click or Esc to cancel" % building.display_name)


## The Clear land tab or card toggles clearing mode.
func _on_clear_selected() -> void:
	if clearing_tool.is_active():
		clearing_tool.cancel()
		return
	_stop_tools()
	clearing_tool.start()
	_message_label.show_message("Drag over trees and stumps. Right-click or Esc to cancel")


## "Set work area" (button or G): works on the selected building, if it has a work radius.
func _on_work_area_selected() -> void:
	var building := building_selector.selected()
	if building == null or building.type.work_radius <= 0:
		return
	_placer.cancel()
	_road_placer.cancel()
	_demolish_tool.cancel()
	clearing_tool.cancel()
	field_tool.cancel()
	if work_area_tool.start(building):
		_message_label.show_message("Drag a rectangle on the map. Right-click or Esc to cancel")


## "Add field" (F) or "Remove field" (Shift+F): works on the selected farmhouse.
func _on_field_tool_selected(mode: FieldTool.Mode) -> void:
	var building := building_selector.selected()
	if building == null or building.type.max_field_distance <= 0:
		return
	_placer.cancel()
	_road_placer.cancel()
	_demolish_tool.cancel()
	clearing_tool.cancel()
	work_area_tool.cancel()
	if field_tool.start(building, mode):
		_message_label.show_message("Drag a rectangle on the map. Right-click or Esc to cancel")


## A different selection ends the work area and field tools.
func _on_selection_changed(_building: PlacedBuilding) -> void:
	if work_area_tool.is_active():
		work_area_tool.cancel()
	if field_tool.is_active():
		field_tool.cancel()


func _add_work_area_tool() -> void:
	work_area_tool = WorkAreaTool.new()
	work_area_tool.name = "WorkAreaTool"
	add_child(work_area_tool)
	work_area_tool.setup(game_state, _map_view, _camera_rig)
	work_area_tool.workplaces = worker_system.workplaces
	_placer.workplaces = worker_system.workplaces
	work_area_tool.message.connect(_message_label.show_message)


func _add_clearing_tool() -> void:
	var marks_view := ClearingMarksView.new()
	marks_view.name = "ClearingMarksView"
	add_child(marks_view)
	marks_view.setup(game_state, _map_view)
	clearing_tool = ClearingTool.new()
	clearing_tool.name = "ClearingTool"
	add_child(clearing_tool)
	clearing_tool.setup(game_state, _map_view, _camera_rig)
	clearing_tool.message.connect(_message_label.show_message)


func _add_field_tool() -> void:
	fields_view = FieldsView.new()
	fields_view.name = "FieldsView"
	add_child(fields_view)
	fields_view.setup(game_state, _map_view)
	field_tool = FieldTool.new()
	field_tool.name = "FieldTool"
	add_child(field_tool)
	field_tool.setup(game_state, _map_view, _camera_rig)
	field_tool.message.connect(_message_label.show_message)


## The simulation runs on game time: the clock turns real time into game time (0 while paused,
## more at higher speeds), and that is cut into slices of at most max_step_seconds, so every
## speed gives the same result, only faster. The camera, input and view smoothing stay on real time.
func _process(delta: float) -> void:
	if _pause_menu.is_open():
		return   # the game stands still while the menu is open
	var game_delta := game_state.clock.advance(delta)
	for step in game_state.clock.sim_steps(game_delta):
		simulate(step)
	worker_system.set_render_blend(game_state.clock.slice_fraction())
	if _autosave_due:
		_autosave_due = false
		autosave()
	show_due_letter()


## One slice of game time for everything that moves or counts down (tests can call it too).
func simulate(step: float) -> void:
	worker_system.tick(step)
	worker_system.move_workers(step)
	path_wear.tick(step)
	hunger_system.multiplier = worker_system.life.hunger_multiplier()
	hunger_system.tick(worker_system.workers, step)
	village_needs.tick(step)


## Made here rather than in the scene: added last, it gets clicks first, so it steps aside
## while another tool uses the mouse (see _is_mouse_tool_active).
func _add_building_selector() -> void:
	building_selector = BuildingSelector.new()
	building_selector.name = "BuildingSelector"
	add_child(building_selector)
	building_selector.setup(game_state, _map_view, _camera_rig, _is_mouse_tool_active)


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


## Clicking a name in the Jobs scroll rolls the scroll up (the game carries on) and glides there.
func _on_jobs_building_clicked(building: PlacedBuilding) -> void:
	_jobs_panel.close()
	focus_camera_on_building(building)


func _on_jobs_worker_clicked(worker: Worker) -> void:
	jump_to_worker(worker)


## Made here rather than in the scene, after the BuildingSelector: added later, it gets clicks
## first, so a settler standing in front of a building is picked before the building.
## Selecting a settler drops the selected building and the other way round; the settler panel
## shows the selected settler.
func _add_worker_selector() -> void:
	worker_selector = WorkerSelector.new()
	worker_selector.name = "WorkerSelector"
	add_child(worker_selector)
	worker_selector.setup(game_state, worker_system, _map_view, _camera_rig, _is_mouse_tool_active)
	_settler_panel.setup(game_state, worker_system)
	_settler_panel.notice.connect(_message_label.show_message)
	_settler_panel.set_social(social)
	_settler_panel.close_requested.connect(worker_selector.deselect)
	_settler_panel.settler_clicked.connect(jump_to_worker)
	worker_selector.selection_changed.connect(_on_worker_selection_changed)
	building_selector.selection_changed.connect(func(building: PlacedBuilding) -> void:
		if building != null:
			worker_selector.deselect())


func _on_worker_selection_changed(worker: Worker) -> void:
	_settler_panel.show_worker(worker)
	# Following moves over to the newly picked settler, and ends with no selection.
	if worker == null:
		if _camera_rig.is_following():
			_camera_rig.cancel_focus()
		return
	building_selector.deselect()
	if _camera_rig.is_following():
		_follow_worker(worker)


## The building panel shows the selected building; its buttons start the tools through the
## same handlers as the G, F and Shift+F keys. Only one of the settler and building panels
## is open at a time (the two selectors drop each other, see _add_worker_selector).
func _add_building_panel() -> void:
	_building_panel.setup(game_state, worker_system)
	_building_panel.notice.connect(_message_label.show_message)
	_building_panel.warmth = warmth_system
	building_selector.selection_changed.connect(_building_panel.show_building)
	_building_panel.close_requested.connect(building_selector.deselect)
	_building_panel.work_area_requested.connect(_on_work_area_selected)
	_building_panel.move_requested.connect(_on_move_selected)
	_building_panel.add_field_requested.connect(_on_field_tool_selected.bind(FieldTool.Mode.ADD))
	_building_panel.remove_field_requested.connect(_on_field_tool_selected.bind(FieldTool.Mode.REMOVE))
	_building_panel.demolished.connect(_message_label.show_message)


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
		view_settings.set_show_all_names(on)
		_workers_view.set_show_all_names(on))


## A click on a Village needs line moves the camera to what it is about.
func _on_need_clicked(line: VillageNeeds.Line) -> void:
	if line.key == VillageNeeds.STRANGER_KEY:
		focus_camera_on_building(line.building)
		show_stranger()
	elif line.building != null:
		focus_camera_on_building(line.building)
	elif line.has_cell:
		focus_camera_on_cell(line.cell)


## Glides the camera to the middle of a building.
func focus_camera_on_building(building: PlacedBuilding) -> void:
	_camera_rig.focus_on(_map_view.footprint_center(building.grid_position, building.size()))


## Glides the camera to the middle of one tile.
func focus_camera_on_cell(cell: Vector2i) -> void:
	_camera_rig.focus_on(_map_view.footprint_center(cell, Vector2i(1, 1)))


## The one "jump to this settler" call: rolls up an open scroll, selects them (their panel
## opens) and glides there. False if they are no longer in the village, or a letter is waiting.
func jump_to_worker(worker: Worker) -> bool:
	if worker == null or not worker_system.workers.has(worker):
		return false
	if _open_scroll != null:
		if not _open_scroll.dismissable:
			return false
		_open_scroll.close()
	worker_selector.select(worker)
	if not _camera_rig.is_following():
		focus_camera_on_worker(worker)
	return true


## jump_to_worker by settler id (chronicle lines, saved references).
func jump_to_settler(settler_id: int) -> bool:
	return jump_to_worker(worker_system.worker_by_id(settler_id))


## The ` key: stay on the selected settler, or let go.
func toggle_follow() -> void:
	if _camera_rig.is_following():
		_camera_rig.cancel_focus()
		_message_label.show_message("Stopped following")
	elif worker_selector.selected() == null:
		_message_label.show_message("Click a settler first, then press ` to follow them")
	else:
		_follow_worker(worker_selector.selected())
		_message_label.show_message("Following %s" % worker_selector.selected().display_name)


func _follow_worker(worker: Worker) -> void:
	_camera_rig.follow(_worker_world_position.bind(worker))


## Where the camera looks for a settler: their feet, or the building they are inside.
func _worker_world_position(worker: Worker) -> Vector3:
	var inside := worker.indoor_building()
	if inside != null:
		return _map_view.footprint_center(inside.grid_position, inside.size())
	return _map_view.tile_units_to_world(worker.walker.position)


## News about a settler: clicking it jumps to them, or to the spot if they are gone.
## With no settler it is a plain message.
func _show_settler_news(text: String, who: Worker = null) -> void:
	if who == null:
		_message_label.show_message(text)
		return
	_message_label.show_message(text, func() -> void:
		if not jump_to_worker(who):
			focus_camera_on_worker(who))


## News about a building: clicking it glides there.
func _show_building_news(text: String, where: PlacedBuilding) -> void:
	_message_label.show_message(text, focus_camera_on_building.bind(where))


## Glides the camera to a worker, or to its workplace while it is inside (it can't be seen then).
func focus_camera_on_worker(worker: Worker) -> void:
	_camera_rig.focus_on(_worker_world_position(worker))


## True while placing a building or road, demolishing, or using the debug path tool.
func _is_mouse_tool_active() -> bool:
	return _placer.is_placing() or _road_placer.is_placing() or _demolish_tool.is_active() \
		or _debug_path.is_active() or work_area_tool.is_active() \
		or field_tool.is_active() or clearing_tool.is_active()

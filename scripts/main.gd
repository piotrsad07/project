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

## How much of each resource the B debug key adds.
const DEBUG_RESOURCE_AMOUNT := 100
## How many tiles apart the starting workers stand at least.
const STARTING_WORKER_SPACING := 2

var game_state: GameState
var pathfinding: PathfindingService
var worker_system: WorkerSystem
var path_wear: PathWearSystem
## Click-to-select for placed buildings (shows a woodcutter's work radius).
var building_selector: BuildingSelector
## Drag a rectangle to choose the selected building's work area (made in code like the selector).
var work_area_tool: WorkAreaTool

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
@onready var _resource_bar: ResourceBar = $UI/ResourceBar
@onready var _message_label: MessageLabel = $UI/MessageLabel
@onready var _jobs_panel: JobsPanel = $UI/JobsPanel
@onready var _clock_panel: ClockPanel = $UI/ClockPanel


func _ready() -> void:
	_camera_rig.set_map_bounds(_map_view.get_world_bounds())
	game_state = GameState.new(_map_view.map)
	game_state.rules = game_rules
	game_state.clock = GameClock.new(game_clock_def)
	_clock_panel.setup(game_state)
	_map_view.watch(game_state)
	_buildings_view.setup(game_state, _map_view)
	_placer.setup(game_state, _map_view, _camera_rig)
	_resource_bar.setup(game_state.stockpile, resource_catalog)
	pathfinding = PathfindingService.new(game_state, terrain_catalog)
	_debug_path.setup(game_state, pathfinding, _map_view, _camera_rig, debug_unit)
	_debug_path.status.connect(_message_label.show_message)
	worker_system = WorkerSystem.new(game_state, pathfinding)
	path_wear = PathWearSystem.new(game_state, pathfinding, path_wear_def)
	worker_system.wear = path_wear
	_path_wear_view.setup(path_wear, _map_view)
	_entrance_markers.setup(game_state, _map_view)
	_workers_view.setup(worker_system, pathfinding, _map_view)
	_roads_view.setup(game_state, _map_view)
	_road_placer.setup(game_state, _map_view, _camera_rig)
	_demolish_tool.setup(game_state, _map_view, _camera_rig)
	_demolish_tool.demolished.connect(_message_label.show_message)
	_build_panel.demolish_selected.connect(_on_demolish_selected)
	_build_panel.building_selected.connect(_on_building_selected)
	_build_panel.road_selected.connect(_on_road_selected)
	_build_panel.jobs_selected.connect(_jobs_panel.toggle)
	_jobs_panel.setup(game_state, worker_system, profession_catalog)
	_placer.placement_problem.connect(_message_label.show_message)
	_road_placer.placement_problem.connect(_message_label.show_message)
	_add_work_area_tool()
	_add_building_selector()
	_build_panel.work_area_selected.connect(_on_work_area_selected)
	building_selector.selection_changed.connect(_on_selection_changed)
	_place_starting_pile()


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


## The starting workers (no home) stand at the starting pile, so the first buildings can be
## built. They are spread out near the pile's entrance (see STARTING_WORKER_SPACING), so
## they don't stand or walk on top of each other.
func _spawn_starting_workers(cell: Vector2i) -> void:
	if start_settings.starting_worker_unit == null:
		return
	var tiles := _spread_tiles_near(cell, start_settings.starting_workers, STARTING_WORKER_SPACING)
	for tile in tiles:
		worker_system.spawn_worker_at(start_settings.starting_worker_unit, tile)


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


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_jobs"):
		_jobs_panel.toggle()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("set_work_area"):
		_on_work_area_selected()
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
	elif event.is_action_pressed("debug_add_resources"):
		var command := AddResourcesCommand.new(_each_resource(DEBUG_RESOURCE_AMOUNT))
		if game_state.execute(command):
			_message_label.show_message("Debug: added %s" % StockpileService.describe(command.stored))
		else:
			_message_label.show_message("Debug: no room in the warehouses")
		get_viewport().set_input_as_handled()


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
	building_selector.deselect()
	_placer.start_placing(type)


func _on_road_selected(road: RoadDef) -> void:
	_placer.cancel()
	_demolish_tool.cancel()
	work_area_tool.cancel()
	building_selector.deselect()
	_road_placer.start_placing(road)


func _on_demolish_selected() -> void:
	_placer.cancel()
	_road_placer.cancel()
	work_area_tool.cancel()
	building_selector.deselect()
	_demolish_tool.start()


## "Set work area" (button or G): works on the selected building, if it has a work radius.
func _on_work_area_selected() -> void:
	var building := building_selector.selected()
	if building == null or building.type.work_radius <= 0:
		return
	_placer.cancel()
	_road_placer.cancel()
	_demolish_tool.cancel()
	if work_area_tool.start(building):
		_message_label.show_message("Drag a rectangle on the map. Right-click or Esc to cancel")


## The "Set work area" button is only there for a selected building with a work radius. A
## different selection ends the tool.
func _on_selection_changed(building: PlacedBuilding) -> void:
	_build_panel.show_work_area_button(building != null and building.type.work_radius > 0)
	if work_area_tool.is_active():
		work_area_tool.cancel()


func _add_work_area_tool() -> void:
	work_area_tool = WorkAreaTool.new()
	work_area_tool.name = "WorkAreaTool"
	add_child(work_area_tool)
	work_area_tool.setup(game_state, _map_view, _camera_rig)
	work_area_tool.message.connect(_message_label.show_message)


## The simulation runs on game time: the clock turns real time into game time (0 while paused,
## more at higher speeds), and that is cut into slices of at most max_step_seconds, so every
## speed gives the same result, only faster. The camera, input and view smoothing stay on real time.
func _process(delta: float) -> void:
	var game_delta := game_state.clock.advance(delta)
	for step in game_state.clock.sim_steps(game_delta):
		simulate(step)
	worker_system.set_render_blend(game_state.clock.slice_fraction())


## One slice of game time for everything that moves or counts down (tests can call it too).
func simulate(step: float) -> void:
	worker_system.tick(step)
	worker_system.move_workers(step)
	path_wear.tick(step)


## Made here rather than in the scene: added last, it gets clicks first, so it steps aside
## while another tool uses the mouse (see _is_mouse_tool_active).
func _add_building_selector() -> void:
	building_selector = BuildingSelector.new()
	building_selector.name = "BuildingSelector"
	add_child(building_selector)
	building_selector.setup(game_state, _map_view, _camera_rig, _is_mouse_tool_active)


## True while placing a building or road, demolishing, or using the debug path tool.
func _is_mouse_tool_active() -> bool:
	return _placer.is_placing() or _road_placer.is_placing() or _demolish_tool.is_active() \
		or _debug_path.is_active() or work_area_tool.is_active()

extends Node3D
## Main scene: creates the game state and connects the map, camera,
## UI, building placer and building visuals.

## Every resource in the game. Add new resources to this list (a data file).
@export var resource_catalog: ResourceCatalog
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

## How much of each resource the B debug key adds.
const DEBUG_RESOURCE_AMOUNT := 100

var game_state: GameState
var pathfinding: PathfindingService
var worker_system: WorkerSystem
var path_wear: PathWearSystem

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


func _ready() -> void:
	_camera_rig.set_map_bounds(_map_view.get_world_bounds())
	game_state = GameState.new(_map_view.map)
	game_state.rules = game_rules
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
	_placer.placement_problem.connect(_message_label.show_message)
	_road_placer.placement_problem.connect(_message_label.show_message)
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
	game_state.add_pile(type, spot as Vector2i, 0, start_settings.starting_amounts)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("debug_add_resources"):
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
	_placer.start_placing(type)


func _on_road_selected(road: RoadDef) -> void:
	_placer.cancel()
	_demolish_tool.cancel()
	_road_placer.start_placing(road)


func _on_demolish_selected() -> void:
	_placer.cancel()
	_road_placer.cancel()
	_demolish_tool.start()


func _process(delta: float) -> void:
	worker_system.tick(delta)
	path_wear.tick(delta)

extends Node3D
## Main scene: creates the game state and connects the map, camera,
## UI, building placer and building visuals.

## Starting wood, stone and food.
@export var start_settings: StartSettings

## How much of each resource the B debug key adds.
const DEBUG_RESOURCE_AMOUNT := 100

var game_state: GameState

@onready var _map_view: MapView = $MapView
@onready var _camera_rig: CameraController = $CameraRig
@onready var _buildings_view: BuildingsView = $BuildingsView
@onready var _placer: BuildingPlacer = $BuildingPlacer
@onready var _build_panel: BuildPanel = $UI/BuildPanel
@onready var _resource_bar: ResourceBar = $UI/ResourceBar
@onready var _message_label: MessageLabel = $UI/MessageLabel


func _ready() -> void:
	_camera_rig.set_map_bounds(_map_view.get_world_bounds())
	game_state = GameState.new(_map_view.map, _starting_resources())
	_buildings_view.setup(game_state, _map_view)
	_placer.setup(game_state, _map_view, _camera_rig)
	_resource_bar.setup(game_state.stock)
	_build_panel.building_selected.connect(_placer.start_placing)
	_placer.placement_problem.connect(_message_label.show_message)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("debug_add_resources"):
		game_state.execute(AddResourcesCommand.new(_each_resource(DEBUG_RESOURCE_AMOUNT)))
		_message_label.show_message("Debug: +%d of each resource" % DEBUG_RESOURCE_AMOUNT)
		get_viewport().set_input_as_handled()


func _starting_resources() -> Dictionary[int, int]:
	return {
		ResourceStock.Kind.WOOD: start_settings.starting_wood,
		ResourceStock.Kind.STONE: start_settings.starting_stone,
		ResourceStock.Kind.FOOD: start_settings.starting_food,
	}


func _each_resource(amount: int) -> Dictionary[int, int]:
	return {ResourceStock.Kind.WOOD: amount, ResourceStock.Kind.STONE: amount, ResourceStock.Kind.FOOD: amount}

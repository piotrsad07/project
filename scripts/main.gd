extends Node3D
## Main scene: creates the game state and connects the map, camera,
## build panel, building placer and building visuals.

var game_state: GameState

@onready var _map_view: MapView = $MapView
@onready var _camera_rig: CameraController = $CameraRig
@onready var _buildings_view: BuildingsView = $BuildingsView
@onready var _placer: BuildingPlacer = $BuildingPlacer
@onready var _build_panel: BuildPanel = $UI/BuildPanel


func _ready() -> void:
	_camera_rig.set_map_bounds(_map_view.get_world_bounds())
	game_state = GameState.new(_map_view.map)
	_buildings_view.setup(game_state, _map_view)
	_placer.setup(game_state, _map_view, _camera_rig)
	_build_panel.building_selected.connect(_placer.start_placing)

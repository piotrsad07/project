extends Node3D
## Main scene: connects the map to the camera once both are ready.

@onready var _map_view: MapView = $MapView
@onready var _camera_rig: CameraController = $CameraRig


func _ready() -> void:
	_camera_rig.set_map_bounds(_map_view.get_world_bounds())

class_name CameraSpotKeys
extends Node
## Ctrl+6 to Ctrl+9 remember the current view; 6 to 9 glide back to it. camera_back returns
## to the view before the last jump.

var _state: GameState
var _camera_rig: CameraController
var _message_label: MessageLabel


func setup(state: GameState, camera_rig: CameraController, message_label: MessageLabel) -> void:
	_state = state
	_camera_rig = camera_rig
	_message_label = message_label


func _unhandled_input(event: InputEvent) -> void:
	if not _camera_rig.is_processing():
		return   # a menu or scroll is open
	if event.is_action_pressed("camera_back"):
		if not _camera_rig.go_back():
			_message_label.show_message("Nowhere to go back to")
		get_viewport().set_input_as_handled()
		return
	for slot in range(1, CameraSpots.COUNT + 1):
		if event.is_action_pressed("camera_spot_save_%d" % slot, false, true):
			save_spot(slot)
		elif event.is_action_pressed("camera_spot_%d" % slot, false, true):
			go_to_spot(slot)
		else:
			continue
		get_viewport().set_input_as_handled()
		return


func save_spot(slot: int) -> void:
	_state.camera_spots.store(slot, Vector2(_camera_rig.position.x, _camera_rig.position.z),
			_camera_rig.quarter_turns(), _camera_rig.zoom())
	_message_label.show_message("Camera spot %d saved" % slot)


func go_to_spot(slot: int) -> void:
	var spots := _state.camera_spots
	if not spots.has(slot):
		_message_label.show_message("No camera spot %d yet (%s saves one)" % [slot, KeyBindings.label("camera_spot_save_%d" % slot)])
		return
	var point := spots.point(slot)
	_camera_rig.show_view(Vector3(point.x, 0.0, point.y), spots.turns(slot), spots.distance(slot))

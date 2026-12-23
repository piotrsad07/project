class_name PhotoMode
extends Node
## 0 hides the interface for a clean look at the village; 0 or Esc brings it back. The camera
## still works, other clicks and keys do nothing and the game keeps running.
##
## Panels are CanvasLayers and are switched off. Marks drawn in the world (names, icons, bars,
## rings) call mark_overlay(), and the camera stops drawing their layer.

## The visual layer for marks in the world.
const OVERLAY_LAYER := 1 << 1
## Actions that still work while the interface is hidden.
const ALLOWED: Array[StringName] = [&"camera_drag", &"camera_zoom_in", &"camera_zoom_out",
		&"camera_turn_left", &"camera_turn_right", &"camera_pan_up", &"camera_pan_down",
		&"camera_pan_left", &"camera_pan_right", &"game_pause", &"game_speed_up",
		&"game_speed_down", &"game_speed_1", &"game_speed_2", &"game_speed_3",
		&"game_speed_4", &"game_speed_5"]

var _host: Node
var _camera: Camera3D
## Ends mouse tools and selections, so no preview or ring is left behind.
var _clear: Callable
## True while something (the Esc menu, a scroll) must stay on screen.
var _blocked: Callable
var _active := false
var _hidden: Array[CanvasLayer] = []


static func mark_overlay(mark: VisualInstance3D) -> void:
	mark.layers = OVERLAY_LAYER


func setup(host: Node, camera: Camera3D, clear: Callable, blocked: Callable) -> void:
	_host = host
	_camera = camera
	_clear = clear
	_blocked = blocked


func is_active() -> bool:
	return _active


func enter() -> void:
	if _active or _blocked.call():
		return
	_clear.call()
	_active = true
	get_viewport().gui_release_focus()
	for node in _host.find_children("*", "CanvasLayer", true, false):
		var layer := node as CanvasLayer
		if layer.visible:
			layer.visible = false
			_hidden.append(layer)
	_camera.cull_mask &= ~OVERLAY_LAYER


func leave() -> void:
	if not _active:
		return
	_active = false
	for layer in _hidden:
		if is_instance_valid(layer):
			layer.visible = true
	_hidden.clear()
	_camera.cull_mask |= OVERLAY_LAYER


## Before every other handler, so hidden buttons and tools get nothing.
func _input(event: InputEvent) -> void:
	if not _active or not event.is_pressed() \
			or not (event is InputEventKey or event is InputEventMouseButton):
		return
	if event.is_action_pressed("photo_mode") or event.is_action_pressed("pause_menu"):
		leave()
	else:
		for action in ALLOWED:
			if event.is_action(action):
				return
		for slot in range(1, CameraSpots.COUNT + 1):
			if event.is_action(&"camera_spot_%d" % slot, true):
				return
	get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("photo_mode") and not _active:
		enter()
		get_viewport().set_input_as_handled()
